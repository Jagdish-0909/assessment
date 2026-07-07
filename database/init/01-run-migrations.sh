#!/bin/bash
# Runs migrations and seeds in order on first container start.
set -euo pipefail

echo "==> Running database migrations..."
for f in /migrations/*.sql; do
  if [ -f "$f" ]; then
    echo "    Applying: $(basename "$f")"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$f"
  fi
done

echo "==> Loading seed data..."
for f in /seeds/*.sql; do
  if [ -f "$f" ]; then
    echo "    Seeding: $(basename "$f")"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$f"
  fi
done

echo "==> Database initialization complete."
