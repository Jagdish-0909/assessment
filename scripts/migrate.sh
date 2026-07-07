#!/usr/bin/env bash
# Run database migrations against a running PostgreSQL instance.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MIGRATIONS_DIR="${PROJECT_ROOT}/database/migrations"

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

export PGPASSWORD="${POSTGRES_PASSWORD}"

echo "==> Running migrations against ${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}..."

for f in "${MIGRATIONS_DIR}"/*.sql; do
  if [ -f "$f" ]; then
    echo "    Applying: $(basename "$f")"
    psql \
      --host="${POSTGRES_HOST}" \
      --port="${POSTGRES_PORT}" \
      --username="${POSTGRES_USER}" \
      --dbname="${POSTGRES_DB}" \
      --file="$f" \
      --set=ON_ERROR_STOP=1 \
      --quiet
  fi
done

unset PGPASSWORD
echo "==> Migrations complete."
