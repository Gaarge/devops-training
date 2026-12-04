#!/usr/bin/env bash

phase_probe() {
    [[ $(pg_client "$PG_APP_PASSWORD" -Atc 'SELECT current_user') == "$PG_APP" ]]
    local error
    if error=$(LC_ALL=C pg_client "$PG_APP_PASSWORD" -Atc 'SELECT value FROM inventory' 2>&1); then return 1; fi
    [[ $error == *'permission denied for table inventory'* ]]
}

phase_repair() {
    pg_admin "$PG_DATABASE" -c "GRANT SELECT ON inventory TO \"$PG_APP\""
}
