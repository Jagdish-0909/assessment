# DevOps Assessment: Terraform + Database Reliability

Infrastructure-as-code for an AWS three-tier architecture (Internet → ALB → ECS/Fargate → RDS), with multi-environment Terraform modules and local PostgreSQL workflows for migrations, seeding, backup/restore, and query optimization.

## Architecture

```
Internet
   │
   ▼
┌─────────────────┐
│  Application    │  Public subnets (2 AZs)
│  Load Balancer  │
└────────┬────────┘
         │ HTTP :80
         ▼
┌─────────────────┐
│  ECS / Fargate  │  Private subnets (2 AZs)
│  (nginx:alpine) │
└────────┬────────┘
         │ PostgreSQL :5432
         ▼
┌─────────────────┐
│  RDS PostgreSQL │  Database subnets (2 AZs, private)
│  (not public)   │
└─────────────────┘
```

RDS is **not** publicly accessible and can only be reached from ECS tasks on port 5432.

## Repository Structure

```
.
├── infra/
│   ├── modules/
│   │   ├── network/          # VPC, subnets, NAT, ALB, security groups
│   │   ├── ecs/              # ECS cluster, task definition, service
│   │   └── rds/              # RDS PostgreSQL, SSM password parameter
│   └── envs/
│       ├── dev/              # Smaller sizing, short backup retention
│       └── prod/             # Larger sizing, deletion protection
├── database/
│   ├── migrations/           # Schema + optimization indexes
│   ├── seeds/                # 120 hotel bookings + events
│   ├── init/                 # Docker first-run init script
│   └── queries/              # EXPLAIN ANALYZE examples
├── scripts/
│   ├── backup.sh
│   ├── restore.sh
│   └── migrate.sh
├── docker-compose.yml
├── .github/workflows/terraform.yml
└── README.md
```

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [Docker](https://docs.docker.com/get-docker/) and Docker Compose
- PostgreSQL client tools (`psql`, `pg_dump`) for backup/restore scripts
- Git Bash or WSL on Windows for shell scripts

---

## Part 1: Terraform Infrastructure

> Actual AWS deployment is **not required**. Validate with `fmt`, `validate`, and `plan`.

### Validate (reviewers run this)

```bash
cd infra/envs/dev
terraform fmt -recursive ../../..
terraform init -backend=false
terraform validate
terraform plan -refresh=false -input=false
```

Repeat for `infra/envs/prod`.

### Environment differences

| Setting | dev | prod |
|---------|-----|------|
| VPC CIDR | `10.0.0.0/16` | `10.1.0.0/16` |
| ECS CPU / Memory | 256 / 512 | 512 / 1024 |
| ECS desired count | 1 | 2 |
| RDS instance | `db.t3.micro` | `db.t3.small` |
| RDS storage | 20 GB (max 50) | 50 GB (max 200) |
| Backup retention | 3 days | 30 days |
| Deletion protection | `false` | `true` |
| Multi-AZ | `false` | `true` |
| State backend key | `dev/terraform.tfstate` | `prod/terraform.tfstate` |

Each environment has its own `variables.tf`, `terraform.tfvars`, and `backend.tf` (separate S3 state keys).

### Optional deploy

```bash
cd infra/envs/dev
terraform init    # requires S3 bucket + DynamoDB table from backend.tf
terraform plan
terraform apply
```

---

## Part 2: Terraform Environment Handling

Modules live under `infra/modules/` and are composed per environment under `infra/envs/dev` and `infra/envs/prod`. Environment-specific sizing, backup retention, and deletion protection are set in each `terraform.tfvars`.

---

## Part 3: GitHub Actions (Terraform Plan)

Workflow: `.github/workflows/terraform.yml`

On pull requests (and pushes to `main`), for **dev** and **prod**:

1. `terraform fmt -check`
2. `terraform init -backend=false`
3. `terraform validate`
4. `terraform plan -refresh=false`

The plan is:

- Posted as a **PR comment** (one comment per environment, updated on each push)
- Uploaded as a **workflow artifact** (`terraform-plan-dev`, `terraform-plan-prod`)

---

## Part 4: Local Database (Docker Compose)

### Start PostgreSQL

```bash
cp .env.example .env
docker compose up -d
docker compose ps
```

### Verify tables

```bash
docker compose exec postgres psql -U appuser -d appdb -c "\dt"
docker compose exec postgres psql -U appuser -d appdb -c "\d hotel_bookings"
docker compose exec postgres psql -U appuser -d appdb -c "\d booking_events"
```

Expected tables:

- `hotel_bookings` — UUID primary key, org/hotel/city/dates/amount/status
- `booking_events` — BIGSERIAL primary key, FK to `hotel_bookings`, JSONB payload

---

## Part 5: Seed Data and Indexing

### Verify seed data

```bash
docker compose exec postgres psql -U appuser -d appdb -c "SELECT COUNT(*) FROM hotel_bookings;"
docker compose exec postgres psql -U appuser -d appdb -c "SELECT COUNT(DISTINCT city) AS cities, COUNT(DISTINCT org_id) AS orgs, COUNT(DISTINCT status) AS statuses FROM hotel_bookings;"
docker compose exec postgres psql -U appuser -d appdb -c "SELECT COUNT(*) FROM booking_events;"
```

Expected: **120** bookings, **8** cities, **5** organizations, **5** statuses, and multiple booking events.

### Target query

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

### Index choice

Migration `002_query_optimization_index.sql` adds:

```sql
CREATE INDEX idx_hotel_bookings_city_created_at_covering
ON hotel_bookings (city, created_at)
INCLUDE (org_id, status, amount);
```

**Why this index:**

1. **`city` first** — equality filter in the WHERE clause; narrows rows immediately.
2. **`created_at` second** — range filter (`>= NOW() - 30 days`); B-tree supports range scans on the second column after an equality match on the first.
3. **`INCLUDE (org_id, status, amount)`** — covering index columns let PostgreSQL satisfy the `GROUP BY` and `SUM(amount)` from the index alone (index-only scan), avoiding heap fetches.

### Verify optimization

```bash
docker compose exec postgres psql -U appuser -d appdb -f /queries/optimization_examples.sql
```

Look for `Index Only Scan` using `idx_hotel_bookings_city_created_at_covering` in the plan output.

---

## Part 6: Backup and Restore

### Backup

```bash
chmod +x scripts/backup.sh
./scripts/backup.sh
```

Creates `backups/appdb_YYYYMMDD_HHMMSS.sql.gz`. Retains the last 10 backups.

### Restore

```bash
chmod +x scripts/restore.sh
./scripts/restore.sh backups/appdb_YYYYMMDD_HHMMSS.sql.gz
```

Drops and recreates the database, then restores from the dump.

### Verify restore worked

```bash
# 1. Record counts before change
docker compose exec postgres psql -U appuser -d appdb -c \
  "SELECT COUNT(*) AS bookings FROM hotel_bookings; SELECT COUNT(*) AS events FROM booking_events;"

# 2. Delete all data
docker compose exec postgres psql -U appuser -d appdb -c "TRUNCATE booking_events, hotel_bookings CASCADE;"

# 3. Confirm data is gone
docker compose exec postgres psql -U appuser -d appdb -c "SELECT COUNT(*) FROM hotel_bookings;"

# 4. Restore from backup
./scripts/restore.sh backups/appdb_<timestamp>.sql.gz

# 5. Restore script prints row counts; also verify manually:
docker compose exec postgres psql -U appuser -d appdb -c \
  "SELECT COUNT(*) AS bookings FROM hotel_bookings; SELECT COUNT(*) AS events FROM booking_events;"
```

Counts should match step 1 after a successful restore.

---

## Submission Checklist

- [x] Terraform infrastructure code (ALB → ECS → RDS)
- [x] `infra/envs/dev` and `infra/envs/prod` with separate variables, tfvars, backends
- [x] Docker Compose PostgreSQL setup
- [x] SQL migration files (`hotel_bookings`, `booking_events`)
- [x] Seed data (120 bookings, multiple cities/orgs/statuses, events)
- [x] Query optimization index with README explanation
- [x] `scripts/backup.sh` and `scripts/restore.sh`
- [x] GitHub Actions Terraform plan workflow
- [x] README with setup and verification steps

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Migrations didn't run on first start | `docker compose down -v` then `docker compose up -d` |
| `pg_dump` not found | Install PostgreSQL client tools |
| Terraform backend errors locally | Use `terraform init -backend=false` for plan-only validation |
| Shell scripts on Windows | Run via Git Bash or WSL |

## License

MIT
