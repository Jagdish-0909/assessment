#!/usr/bin/env bash
# Restore PostgreSQL database from a backup file.
# Usage: ./scripts/restore.sh [path/to/backup.sql.gz]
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

BACKUP_FILE="${1:-}"

if [ -z "${BACKUP_FILE}" ]; then
  echo "Available backups:"
  ls -1t "${BACKUP_DIR}/${POSTGRES_DB}"_*.sql.gz 2>/dev/null || echo "  (none found)"
  echo ""
  echo "Usage: $0 <path/to/backup.sql.gz>"
  exit 1
fi

if [ ! -f "${BACKUP_FILE}" ]; then
  echo "Error: Backup file not found: ${BACKUP_FILE}"
  exit 1
fi

echo "==> Restoring database '${POSTGRES_DB}' from ${BACKUP_FILE}..."
echo "    WARNING: This will overwrite existing data in '${POSTGRES_DB}'."
read -r -p "    Continue? [y/N] " CONFIRM
if [[ ! "${CONFIRM}" =~ ^[Yy]$ ]]; then
  echo "Aborted."
  exit 0
fi

export PGPASSWORD="${POSTGRES_PASSWORD}"

# Terminate active connections
psql \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="postgres" \
  --command="SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${POSTGRES_DB}' AND pid <> pg_backend_pid();"

# Drop and recreate database
psql \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="postgres" \
  --command="DROP DATABASE IF EXISTS \"${POSTGRES_DB}\";"

psql \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="postgres" \
  --command="CREATE DATABASE \"${POSTGRES_DB}\";"

# Restore from backup
gunzip -c "${BACKUP_FILE}" | psql \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="${POSTGRES_DB}" \
  --quiet

unset PGPASSWORD

echo "==> Restore complete."
echo ""
echo "==> Verification:"
export PGPASSWORD="${POSTGRES_PASSWORD}"
psql \
  --host="${POSTGRES_HOST}" \
  --port="${POSTGRES_PORT}" \
  --username="${POSTGRES_USER}" \
  --dbname="${POSTGRES_DB}" \
  --command="SELECT 'hotel_bookings' AS table_name, COUNT(*) AS row_count FROM hotel_bookings
              UNION ALL
              SELECT 'booking_events', COUNT(*) FROM booking_events;"
unset PGPASSWORD
