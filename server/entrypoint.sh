#!/bin/bash
# Docker entrypoint script.

# Wait until Postgres is ready
echo "$(date) - running entrypoint.sh"

while ! pg_isready -q -h $PGHOST -p $PGPORT -U $PGUSER; do
  echo "$(date) - waiting for database to start"
  sleep 2
done

# Create, migrate, and seed database
mix ecto.create --quiet || true
mix ecto.migrate --quiet
mix run priv/repo/seeds.exs

exec mix phx.server
