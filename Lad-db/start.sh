#!/bin/sh
set -eu
cd "$(dirname "$0")"
docker compose version >/dev/null
if [ ! -e .env ]; then
  umask 077
  password=$(openssl rand -hex 24)
  printf 'POSTGRES_PASSWORD=%s\nLAD_PORT=5433\n' "$password" > .env
fi
docker compose up -d --wait db
docker compose exec -T db psql -X -U postgres -d lad -v ON_ERROR_STOP=1 -f /checks/check.sql
