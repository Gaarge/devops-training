#!/usr/bin/env bash

phase_probe() {
    local stderr
    [[ $(pg_admin "$PG_DATABASE" -Atc 'SELECT value FROM proof') == "$TOKEN" ]]
    if stderr=$(client_query 2>&1); then return 1; fi
    [[ $stderr == *'could not translate host name'* ]]
}

phase_repair() {
    write_compose "$PG_SERVICE"
    compose up -d --no-build --pull never "$CLIENT_SERVICE"
}
