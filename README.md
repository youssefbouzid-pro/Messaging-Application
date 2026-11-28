# Highly Available AWS Messaging Application — Terraform

Complete, modular Terraform implementation of a two-AZ messaging application on AWS, tuned for **AWS Academy Learner Lab** while keeping a clear path to a production HA configuration.

> **Important note about the application source**
> The workspace was empty when this project was created — no existing application code was present to inspect.
> Rather than guessing at a proprietary runtime, the bootstrap is fully configurable and ships a small
> **reference messaging service** (`app/app.py`) that implements the behaviours the architecture requires:
> `/health`, HTTP messaging, WebSocket rooms, RDS persistence and EFS-backed attachments.
> Replace it by setting `app_start_command` / `app_install_commands` when the real application is available.
> The runtime and listening port are variables (`app_runtime`, `app_port`), not hard-coded assumptions.

---

## Contents

- [Architecture overview](#architecture-overview)
- [Architecture diagram](#architecture-diagram)
- [Network topology](#network-topology)
- [Security groups](#security-groups)
- [Application load balancer](#application-load-balancer)
- [EC2 and Auto Scaling](#ec2-and-auto-scaling)
- [RDS](#rds)
- [EFS](#efs)
- [Secrets and IAM](#secrets-and-iam)
- [Lab vs production HA](#lab-vs-production-ha)
- [AWS Academy Learner Lab restrictions](#aws-academy-learner-lab-restrictions)
- [Prerequisites](#prerequisites)
- [Deployment](#deployment)
- [Application configuration and testing](#application-configuration-and-testing)
- [Validation](#validation)
- [Troubleshooting](#troubleshooting)
- [Cleanup](#cleanup)
- [Project structure](#project-structure)

---

## Architecture overview

| Layer | Implementation |
|---|---|
| Entry point | Internet-facing Application Load Balancer in two public subnets |
| Compute | Launch Template + Auto Scaling Group (2–4 EC2 instances, Amazon Linux 2023) |
| Scaling | Target tracking on average CPU at 60% |
| Health | ALB `/health` health check + EC2 and ELB ASG health checks |
| Database | Amazon RDS (PostgreSQL or MySQL), encrypted, private isolated subnets, optional Multi-AZ |
| Shared storage | Amazon EFS, encrypted, mount targets in two AZs, NFS only from EC2 security group |
| Secrets | Sensitive Terraform variable → SSM Parameter Store `SecureString` → fetched by instance at boot |
| IAM | Existing `LabInstanceProfile` is reused; no IAM roles, policies or instance profiles are created |

Users reach the application only through the ALB DNS name. Instances are stateless: messages live in RDS and attachments live on EFS, so any instance can serve any request and replacements are safe.

## Architecture diagram

```mermaid
flowchart TB
    Internet[Internet users / WebSocket clients] -->|HTTP 80, optional HTTPS 443| ALB

    subgraph VPC["VPC 10.0.0.0/16 - us-east-1"]
      direction TB
      subgraph Pub["Public subnets (AZ1 / AZ2)"]
        ALB["Application Load Balancer\n/health, WebSocket, idle timeout"]
        EC2A["ASG EC2 #1\n:8080"]
        EC2B["ASG EC2 #2\n:8080"]
      end
      subgraph AppPriv["Private app subnets (AZ1 / AZ2)"]
        EFSMT["EFS mount targets :2049"]
      end
      subgraph DBPriv["Isolated DB subnets (AZ1 / AZ2)"]
        RDS[(RDS encrypted\nPostgreSQL/MySQL\nno internet route)]
      end
      EFS[("EFS encrypted\nshared attachments")]
    end

    ALB -->|app port only| EC2A
    ALB -->|app port only| EC2B
    EC2A -->|DB port| RDS
    EC2B -->|DB port| RDS
    EC2A -->|NFS 2049| EFSMT
    EC2B -->|NFS 2049| EFSMT
    EFSMT --- EFS
    EC2A -.->|SecureString read via instance profile| SSM[SSM Parameter Store]
    EC2B -.->|SecureString read via instance profile| SSM

    classDef private fill:#f3f3f3,stroke:#666;
    classDef data fill:#e8f0fe,stroke:#3367d6;
    class DBPriv,AppPriv private;
    class RDS,EFS data;
```

Lab topology note: with `nat_gateway_enabled = false`, EC2 instances are launched in the **public** subnets so they can reach package repositories and SSM through the Internet Gateway. Their security group still accepts application traffic **only from the ALB security group**. The database always remains in the isolated private DB subnets.

## Network topology

| Subnet | CIDR | AZ | Route table | Internet |
|---|---|---|---|---|
| Public 1 | `10.0.1.0/24` | us-east-1a | public-rt | IGW (default route) |
| Public 2 | `10.0.2.0/24` | us-east-1b | public-rt | IGW (default route) |
| Private App 1 | `10.0.11.0/24` | us-east-1a | private-app-rt-1 | NAT only when enabled |
| Private App 2 | `10.0.12.0/24` | us-east-1b | private-app-rt-2 | NAT only when enabled |
| Private DB 1 | `10.0.21.0/24` | us-east-1a | private-db-rt-isolated | **None** |
| Private DB 2 | `10.0.22.0/24` | us-east-1b | private-db-rt-isolated | **None** |

The DB route table intentionally has no `0.0.0.0/0` route. EFS mount targets live in the private app subnets; VPC-local routing lets instances in either public or private app subnets mount them.

## Security groups

All cross-service rules use security-group references, not CIDRs.

| Group | Inbound | Outbound |
|---|---|---|
| ALB | TCP 80 from `0.0.0.0/0`; TCP 443 from `0.0.0.0/0` only when `alb_certificate_arn` is set | App port to EC2 SG |
| EC2 | App port from ALB SG only; optional TCP 22 from `ssh_allowed_cidr` | DB port to RDS SG; TCP 2049 to EFS SG; all outbound to `0.0.0.0/0` for OS packages, AWS APIs and external dependencies |
| RDS | DB port from EC2 SG only | None explicitly configured |
| EFS | TCP 2049 from EC2 SG only | None explicitly configured |

SSH is disabled by default. `ssh_allowed_cidr = "0.0.0.0/0"` is rejected by a Terraform `check` block.

## Application load balancer

- Internet-facing, attached to both public subnets.
- HTTP listener on port 80; HTTPS listener and optional HTTP→HTTPS redirect when `alb_certificate_arn` is provided.
- Target group: `instance` target type, port `app_port` (default `8080`), `deregistration_delay` configurable (default 30s).
- Health checks: `GET /health`, HTTP 200, 30s interval, 2 healthy / 3 unhealthy thresholds.
- WebSocket connections are supported natively by ALB HTTP/HTTPS listeners; `alb_idle_timeout` defaults to 120s and is configurable up to 4000s.
- Target group is attached to the ASG; no sticky sessions — instances remain stateless.

## EC2 and Auto Scaling

- Amazon Linux 2023 x86_64 discovered with an `aws_ami` data source (or pinned via `ami_id`).
- `t3.micro` by default, configurable via `instance_type`.
- Min / desired / max = 2 / 2 / 4, spread across both AZs.
- Target tracking policy: average CPU utilisation 60% (`cpu_target_value`).
- ASG health checks use both EC2 and ELB signals; unhealthy instances are replaced automatically (`health_check_grace_period = 300`).
- Launch Template uses IMDSv2, encrypted root EBS, and reuses `LabInstanceProfile`.
- Bootstrap (`templates/user_data.tftpl`) installs dependencies, mounts EFS with `amazon-efs-utils` (NFS fallback), writes a protected `.env`, installs the app, installs a systemd unit, starts the service and waits for `/health`.

## RDS

- Engine configurable: `postgres` (port 5432) or `mysql` (port 3306); version via `db_engine_version`.
- DB subnet group spans both isolated private DB subnets; `publicly_accessible = false`.
- `storage_encrypted = true` (AWS managed key), automated backups via `db_backup_retention_period` (default 7 days), storage autoscaling via `db_max_allocated_storage`, `deletion_protection` configurable.
- Credentials come from sensitive Terraform variables; the password is stored as an SSM `SecureString` and is never placed in User Data.
- Application uses `rds_address` / `rds_port` / `db_name` / `db_username` from Terraform outputs.
- `db_multi_az = true` creates a synchronous standby in the second AZ. **The default `false` is single-AZ and does not provide database high availability** — it is a cost/lab concession only.

## EFS

- Encrypted filesystem (`encrypted = true`), regional (not One Zone), `generalPurpose` + `bursting` by default.
- Mount targets in both private app subnets; security group allows NFS 2049 from EC2 SG only.
- Optional lifecycle policy via `efs_transition_to_ia` (e.g. `AFTER_30_DAYS`); disabled by default to avoid lab surprises.
- Mounted at `efs_mount_point` (default `/mnt/efs`) on every instance via `amazon-efs-utils` with TLS, with an NFSv4.1 fallback.
- The reference app stores uploaded attachments under `${efs_mount_point}/attachments`, shared by all instances.

## Secrets and IAM

- `db_password` is a `sensitive` variable. It is written to `/{project_name}/{environment}/db/password` as an SSM `SecureString` (AWS managed key — no KMS resource or IAM change).
- EC2 retrieves it at boot using the **existing** instance profile. No credentials are embedded in User Data, no IAM roles/policies/instance profiles are created or modified.
- Alternative for labs where the instance profile cannot read SSM: set `db_credentials_source = "preprovisioned"` and place a file at `${efs_mount_point}/config/db.env` containing `DB_PASSWORD=...` before instances boot. Database network isolation is unchanged in either mode.

## Lab vs production HA

| Setting | Learner Lab (`lab`) | Production HA (`ha`) |
|---|---|---|
| `deployment_mode` | `lab` | `ha` |
| `nat_gateway_enabled` | `false` | `true` (paid) |
| EC2 placement | Public subnets, public IP, SG restricted to ALB | Private app subnets, no public IP |
| `db_multi_az` | `false` (single AZ, **no DB HA**) | `true` (synchronous standby) |
| `db_instance_class` | `db.t3.micro` | Larger class as required |
| `db_deletion_protection` | `false` | `true` |
| `db_skip_final_snapshot` | `true` | `false` |
| `alb_certificate_arn` | `null` (HTTP only) | ACM certificate ARN |
| `alb_idle_timeout` | 120 | 120–400 for long-lived WebSockets |
| SSH | disabled | disabled except from a bastion/VPN CIDR |

A Terraform `check` block warns if `deployment_mode = "ha"` is selected without NAT.

## AWS Academy Learner Lab restrictions

What is deliberately avoided:

- **No WAF, Shield Advanced, DAX, Redis, SQS, Secrets Manager, CloudFront, Route 53 or other non-essential services.**
- **No NAT Gateway by default** (paid, and frequently restricted in labs).
- **No IAM changes**: `LabInstanceProfile` is reused via `instance_profile_name`; no roles, policies or instance profiles are created, and no credentials are hardcoded.
- **No Multi-AZ RDS by default** (quota/budget). Set `db_multi_az = true` only if the lab allows it; otherwise accept that the database is single-AZ.
- **No SSH exposure** by default.

Known lab limitations and alternatives:

| Limitation | Alternative implemented |
|---|---|
| NAT Gateway unavailable/not authorised | `nat_gateway_enabled = false`; EC2 runs in public subnets with public IPs but SG ingress only from the ALB SG. DB stays isolated. |
| `db.t3.micro` or encrypted RDS not available | Change `db_instance_class`. Storage encryption is mandatory; if the lab blocks the default AWS managed RDS key, the deployment must move to an account where encryption is authorised — do not disable it silently. |
| Multi-AZ RDS rejected by quota | Keep `db_multi_az = false` and document the absence of database HA. |
| `LabInstanceProfile` cannot call `ssm:GetParameter` | Use `db_credentials_source = "preprovisioned"` with a protected `db.env` file on EFS, or ask the lab administrator for permission. |
| `amazon-efs-utils` package unavailable | Bootstrap falls back to native NFSv4.1 mount options. |

Before deploying, confirm the lab's authorized operations with:

```bash
aws sts get-caller-identity
```

Expired lab credentials are the most common cause of failures; restart the lab session and re-import the credentials when this happens.

## Prerequisites

1. AWS Academy Learner Lab started, credentials exported in the shell (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`).
2. Terraform >= 1.5.0 and AWS CLI v2 installed locally.
3. Verify authorization: `aws sts get-caller-identity`.
4. Confirm `LabInstanceProfile` exists in the lab account.
5. Copy `terraform.tfvars.example` to `terraform.tfvars` and change `db_password`.

## Deployment

All commands run from the `terraform/` directory:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars, set a strong db_password

terraform init
terraform fmt -recursive
terraform validate
terraform plan

# ONLY after reviewing the plan and with explicit authorization:
terraform apply
```

After apply:

```bash
terraform output alb_dns_name
terraform output alb_url
terraform output rds_endpoint
terraform output efs_id
terraform output vpc_id
```

Open `http://<alb_dns_name>/health` in a browser. The ALB DNS name is the only supported application entry point.

## Application configuration and testing

Environment file written on each instance: `/opt/messaging/app/.env` (mode `0600`). Variables: `DB_ENGINE`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `APP_PORT`, `APP_HEALTH_PATH`, `EFS_MOUNT`, `LOG_DIR`, `LOG_LEVEL`.

Reference service endpoints:

```bash
ALB=$(terraform output -raw alb_dns_name)

curl "http://$ALB/health"
curl -X POST "http://$ALB/messages" -H 'Content-Type: application/json' \
  -d '{"room":"general","sender":"alice","body":"hello"}'
curl "http://$ALB/messages?room=general"

# WebSocket (requires a client such as websocat or a browser console)
# ws://$ALB/ws?room=general

# attachment upload (stored on EFS)
curl -F "file=@./notes.txt" "http://$ALB/upload"
```

To use a different application:

```hcl
app_runtime           = "node"        # documentation label only
install_python_deps   = false
app_install_commands  = ["cd /opt/messaging && git clone <your-repo> ."]
app_start_command     = "/usr/bin/node /opt/messaging/server.js"
app_port              = 3000
app_health_path       = "/health"
```

Messages and sessions must remain in RDS/EFS; do not rely on local EC2 state.

## Validation

The following were executed locally:

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan
```

`terraform validate` passes and `terraform plan` produced 42 resources for the lab configuration and 47 for the HA configuration with NAT, Multi-AZ, HTTPS and SSH enabled. Live AWS plans were not executed because the available AWS credentials in this environment were expired; no `terraform apply` was run.

Useful checks after deployment:

```bash
aws elbv2 describe-target-health --target-group-arn "$(terraform output -raw alb_target_group_arn)"
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$(terraform output -raw asg_name)"
aws rds describe-db-instances --db-instance-identifier messaging-lab-db
aws efs describe-mount-targets --file-system-id "$(terraform output -raw efs_id)"
```

## Troubleshooting

| Symptom | Likely cause / fix |
|---|---|
| `ExpiredToken` from AWS CLI | Restart the Learner Lab and re-export credentials. |
| `terraform plan` fails on AMI or AZ data source | Set `ami_id` and `az_names` explicitly (see comment in `terraform.tfvars.example`). |
| Instances unhealthy in ALB | Check `/var/log/messaging/app.log`, `/var/log/user-data.log`, DB security group and `/health` from the instance. |
| App cannot connect to RDS | Confirm `rds_address`, `db_port`, SG reference from EC2 SG, and that RDS finished provisioning. |
| EFS mount fails | Verify mount targets are `available`, SG allows 2049 from EC2 SG, and `amazon-efs-utils` installed; check NFS fallback in User Data. |
| Password fetch fails | Confirm `LabInstanceProfile` can read the SSM parameter, or switch to `db_credentials_source = "preprovisioned"`. |
| `InvalidParameterCombination` on RDS | Lab quota/version/class restriction; change `db_instance_class` or `db_engine_version`. |
| NAT / Multi-AZ error | Lab does not authorize the paid option; keep defaults. |
| WebSocket disconnects | Increase `alb_idle_timeout`; keep client heartbeat below that value. |

## Cleanup

```bash
cd terraform
terraform destroy
```

Expect the ALB, ASG/EC2, EFS, RDS and VPC to be removed. With `db_skip_final_snapshot = true` no final snapshot is retained. Set `db_deletion_protection = true` in production and update it to `false` before an intentional destroy.

To remove only the generated state cache while keeping configuration: delete `.terraform/` and `*.tfstate*` locally. Never commit them (see `.gitignore`).

## Project structure

```
terraform/
├── versions.tf, providers.tf, variables.tf, locals.tf, main.tf, outputs.tf
├── terraform.tfvars.example
├── .gitignore
├── README.md
├── app/
│   ├── app.py
│   └── requirements.txt
├── templates/
│   └── user_data.tftpl
└── modules/
    ├── vpc/
    ├── security-groups/
    ├── alb/
    ├── ec2-asg/
    ├── rds/
    └── efs/
```

Each module has `main.tf`, `variables.tf` and `outputs.tf`; root `locals.tf` wires module outputs together and renders the User Data template. No circular dependencies: security groups are created first, then separate security-group rule resources reference each other.
