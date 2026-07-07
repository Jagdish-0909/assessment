#!/usr/bin/env bash
# Backup PostgreSQL database to a timestamped SQL dump file.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
BACKUP_DIR="${PROJECT_ROOT}/backups"

# Load environment variables
if [ -f "${PROJECT_ROOT}/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  source "${PROJECT_ROOT}/.env"
  set +a
fi

POSTGRES_USER="${POSTGRES_USER:-appuser}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-apppassword}"
POSTGRES_DB="${POSTGRES_DB:-appdb}"
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/${POSTGRES_DB}_${TIMESTAMP}.sql.gz"

mkdir -p "${BACKUP_DIR}"

echo "==> Backing up database '${POSTGRES_DB}' from ${POSTGRES_HOST}:${POSTGRES_PORT}..."

export PGPASSWORD="${POSTGRES_PASSWORD}"

pg_dump \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="${POSTGRES_DB}" \
  --format=plain \
  --no-owner \
  --no-acl \
  --verbose \
  | gzip > "${BACKUP_FILE}"

unset PGPASSWORD

FILE_SIZE="$(du -h "${BACKUP_FILE}" | cut -f1)"
echo "==> Backup saved: ${BACKUP_FILE} (${FILE_SIZE})"

# Keep only the last 10 backups
ls -1t "${BACKUP_DIR}/${POSTGRES_DB}"_*.sql.gz 2>/dev/null | tail -n +11 | xargs -r rm -f
echo "==> Backup complete."
