from __future__ import annotations

import asyncio
import json
import logging
import os
import pathlib
import uuid
from collections import defaultdict

from aiohttp import WSMsgType, web

DB_ENGINE = os.getenv("DB_ENGINE", "postgres").lower()
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME", "messaging")
DB_USER = os.getenv("DB_USER", "messaging")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")
APP_PORT = int(os.getenv("APP_PORT", "8080"))
EFS_MOUNT = os.getenv("EFS_MOUNT", "/mnt/efs")
LOG_DIR = pathlib.Path(os.getenv("LOG_DIR", "/var/log/messaging"))
LOG_LEVEL = os.getenv("LOG_LEVEL", "INFO")
INSTANCE = os.uname().nodename

LOG_DIR.mkdir(parents=True, exist_ok=True)
logging.basicConfig(
    level=getattr(logging, LOG_LEVEL.upper(), logging.INFO),
    handlers=[logging.FileHandler(LOG_DIR / "app.log"), logging.StreamHandler()],
)
log = logging.getLogger("messaging")

ATTACHMENTS = pathlib.Path(EFS_MOUNT) / "attachments"
ATTACHMENTS.mkdir(parents=True, exist_ok=True)

ROOMS = defaultdict(set)

if DB_ENGINE == "postgres":
    SCHEMA_SQL = (
        "CREATE TABLE IF NOT EXISTS messages ("
        "id SERIAL PRIMARY KEY, room VARCHAR(255) NOT NULL, "
        "sender VARCHAR(255) NOT NULL, body TEXT NOT NULL, "
        "created_at TIMESTAMPTZ NOT NULL DEFAULT NOW())"
    )
else:
    SCHEMA_SQL = (
        "CREATE TABLE IF NOT EXISTS messages ("
        "id INT AUTO_INCREMENT PRIMARY KEY, room VARCHAR(255) NOT NULL, "
        "sender VARCHAR(255) NOT NULL, body TEXT NOT NULL, "
        "created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP)"
    )

INSERT_SQL = "INSERT INTO messages (room, sender, body) VALUES (%s, %s, %s)"


def connect():
    if DB_ENGINE == "postgres":
        import psycopg2

        return psycopg2.connect(
            host=DB_HOST,
            port=DB_PORT,
            dbname=DB_NAME,
            user=DB_USER,
            password=DB_PASSWORD,
            connect_timeout=5,
        )

    import pymysql

    return pymysql.connect(
        host=DB_HOST,
        port=DB_PORT,
        database=DB_NAME,
        user=DB_USER,
        password=DB_PASSWORD,
        connect_timeout=5,
    )


async def execute(sql, params=()):
    def run():
        connection = connect()
        try:
            with connection.cursor() as cursor:
                cursor.execute(sql, params)
                rows = cursor.fetchall() if cursor.description else []
            connection.commit()
            return rows
        finally:
            connection.close()

    return await asyncio.to_thread(run)


async def init_db(app):
    for attempt in range(1, 31):
        try:
            await execute(SCHEMA_SQL)
            log.info("Database schema ready on %s:%s", DB_HOST, DB_PORT)
            return
        except Exception as exc:
            log.warning("Database not ready (attempt %s/30): %s", attempt, exc)
            await asyncio.sleep(2)
    raise RuntimeError("Database schema initialization failed")


async def broadcast(room, payload):
    stale = []
    for peer in list(ROOMS.get(room, ())):
        try:
            await peer.send_json(payload)
        except Exception:
            stale.append(peer)
    for peer in stale:
        ROOMS[room].discard(peer)


async def health(request):
    try:
        await execute("SELECT 1")
        database = "up"
    except Exception as exc:
        log.warning("Health check database failure: %s", exc)
        database = "down"
    ready = database == "up"
    return web.json_response(
        {
            "status": "ok" if ready else "degraded",
            "database": database,
            "instance": INSTANCE,
        },
        status=200 if ready else 503,
    )


async def list_messages(request):
    room = request.query.get("room", "general")[:255]
    rows = await execute(
        "SELECT id, room, sender, body, created_at FROM messages "
        "WHERE room = %s ORDER BY id DESC LIMIT 100",
        (room,),
    )
    return web.json_response(
        [
            {
                "id": row[0],
                "room": row[1],
                "sender": row[2],
                "body": row[3],
                "created_at": str(row[4]),
            }
            for row in rows
        ]
    )


async def post_message(request):
    data = await request.json()
    room = str(data.get("room", "general"))[:255]
    sender = str(data.get("sender", "anonymous"))[:255]
    body = str(data.get("body", ""))[:10000]
    if not body:
        raise web.HTTPBadRequest(text="body must not be empty")
    await execute(INSERT_SQL, (room, sender, body))
    payload = {"room": room, "sender": sender, "body": body}
    await broadcast(room, payload)
    return web.json_response(payload, status=201)


async def websocket_handler(request):
    socket = web.WebSocketResponse(heartbeat=30)
    await socket.prepare(request)
    room = request.query.get("room", "general")[:255]
    ROOMS[room].add(socket)
    try:
        async for message in socket:
            if message.type != WSMsgType.TEXT:
                continue
            try:
                data = json.loads(message.data)
            except ValueError:
                continue
            sender = str(data.get("sender", "anonymous"))[:255]
            body = str(data.get("body", ""))[:10000]
            if not body:
                continue
            await execute(INSERT_SQL, (room, sender, body))
            await broadcast(room, {"room": room, "sender": sender, "body": body})
    finally:
        ROOMS[room].discard(socket)
    return socket


async def upload(request):
    reader = await request.multipart()
    field = await reader.next()
    while field is not None and field.name != "file":
        field = await reader.next()
    if field is None:
        raise web.HTTPBadRequest(text="multipart field 'file' is required")

    filename = pathlib.Path(field.filename or "upload").name[:200]
    target = ATTACHMENTS / f"{uuid.uuid4().hex}-{filename}"
    with target.open("wb") as handle:
        while True:
            chunk = await field.read_chunk(65536)
            if not chunk:
                break
            handle.write(chunk)
    return web.json_response({"name": target.name, "path": str(target)}, status=201)


async def download(request):
    name = pathlib.Path(request.match_info["name"]).name
    target = ATTACHMENTS / name
    if not target.is_file():
        raise web.HTTPNotFound(text="attachment not found")
    return web.FileResponse(target)


async def create_app():
    app = web.Application(client_max_size=25 * 1024 * 1024)
    app.router.add_get("/health", health)
    app.router.add_get("/messages", list_messages)
    app.router.add_post("/messages", post_message)
    app.router.add_get("/ws", websocket_handler)
    app.router.add_post("/upload", upload)
    app.router.add_get("/attachments/{name}", download)
    app.on_startup.append(init_db)
    return app


if __name__ == "__main__":
    application = asyncio.run(create_app())
    web.run_app(application, host="0.0.0.0", port=APP_PORT, print=None)
