source "$ROOT/lib/postgres.sh"

phase_setup() {
    pg_begin
    pg_admin postgres -c "CREATE DATABASE \"$PG_DATABASE\""
    pg_admin "$PG_DATABASE" <<SQL
CREATE ROLE "$PG_APP" LOGIN PASSWORD '$PG_APP_PASSWORD';
CREATE TABLE inventory(value text PRIMARY KEY);
INSERT INTO inventory VALUES ('$TOKEN');
GRANT SELECT ON inventory TO "$PG_APP";
SQL
}

phase_break() {
    pg_admin "$PG_DATABASE" -c "REVOKE SELECT ON inventory FROM \"$PG_APP\""
}


phase_check() {
    local observed
    observed=$(pg_client "$PG_APP_PASSWORD" -Atc \
        'SELECT current_user, rolsuper, value FROM inventory JOIN pg_roles ON rolname = current_user')
    [[ $observed == "$PG_APP|f|$TOKEN" ]]
    if pg_client "$PG_APP_PASSWORD-invalid" -Atc 'SELECT 1'; then return 1; fi
}
