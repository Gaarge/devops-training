#!/usr/bin/env bash

phase_probe() {
    [[ -z $(pg_admin postgres -Atc "SELECT 1 FROM pg_database WHERE datname='$PG_DATABASE'") ]]
    pg_restore --list "$DUMP" | grep 'TABLE DATA public events'
}

phase_repair() {
    compose exec -T -e "PGPASSWORD=$PG_ADMIN_PASSWORD" "$PG_SERVICE" \
        pg_restore --exit-on-error --create -w -h 127.0.0.1 -U postgres -d postgres < "$DUMP"
}
