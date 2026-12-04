#!/usr/bin/env bash

PG_SERVICE="$PREFIX-db"
PG_DATABASE="$PREFIX-v$VARIANT"
PG_APP=devops-lab-reader
PG_APP_PASSWORD="$TOKEN-reader"
PG_ADMIN_PASSWORD="$TOKEN-admin"

pg_begin() {
    docker_begin "$PORT"
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $PG_SERVICE:
    image: $POSTGRES_IMAGE
    pull_policy: never
    environment:
      POSTGRES_PASSWORD: "$PG_ADMIN_PASSWORD"
    ports:
      - "127.0.0.1:$PORT:5432"
    volumes:
      - data:/var/lib/postgresql/data
volumes:
  data:
COMPOSE
    compose up -d --no-build --pull never
    ready pg_admin postgres -Atc 'SELECT 1'
}

pg_admin() {
    local db=$1
    shift
    compose exec -T -e "PGPASSWORD=$PG_ADMIN_PASSWORD" "$PG_SERVICE" \
        psql -X -v ON_ERROR_STOP=1 -w -h 127.0.0.1 -U postgres -d "$db" "$@"
}

pg_client() {
    local password=$1
    shift
    PGPASSWORD="$password" PGCONNECT_TIMEOUT=3 psql -X -v ON_ERROR_STOP=1 -w \
        -h 127.0.0.1 -p "$PORT" -U "$PG_APP" -d "$PG_DATABASE" "$@"
}
