#!/usr/bin/env bash

phase_probe() {
    local mounts
    mounts=$(compose exec -T "$PG_SERVICE" cat /proc/mounts)
    grep -Eq "^tmpfs $PGDATA_PATH tmpfs " <<< "$mounts"
    same_data
}

phase_repair() {
    local backup="$META/orders.dump"
    compose exec -T -e "PGPASSWORD=$PG_ADMIN_PASSWORD" "$PG_SERVICE" \
        pg_dump -w -h 127.0.0.1 -U postgres --format=custom "$PG_DATABASE" > "$backup"
    write_compose persistent
    compose up -d --no-build --pull never --force-recreate "$PG_SERVICE"
    wait_for_postgres
    compose exec -T -e "PGPASSWORD=$PG_ADMIN_PASSWORD" "$PG_SERVICE" \
        pg_restore --exit-on-error -w -h 127.0.0.1 -U postgres -d "$PG_DATABASE" < "$backup"
}
