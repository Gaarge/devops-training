source "$ROOT/lib/postgres.sh"

CLIENT_SERVICE="$PREFIX-client"

write_compose() {
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $PG_SERVICE:
    image: $POSTGRES_IMAGE
    pull_policy: never
    environment:
      POSTGRES_PASSWORD: "$PG_ADMIN_PASSWORD"
      POSTGRES_DB: "$PG_DATABASE"
    volumes:
      - data:/var/lib/postgresql/data
  $CLIENT_SERVICE:
    image: $POSTGRES_IMAGE
    pull_policy: never
    entrypoint: ["sleep", "infinity"]
    tmpfs:
      - /var/lib/postgresql/data:size=16m
    environment:
      PGHOST: "$1"
      PGUSER: "$PG_APP"
      PGDATABASE: "$PG_DATABASE"
      PGPASSWORD: "$PG_APP_PASSWORD"
      PGCONNECT_TIMEOUT: "3"
volumes:
  data:
networks:
  default:
    internal: true
COMPOSE
}

client_query() {
    compose exec -T "$CLIENT_SERVICE" psql -X -w -v ON_ERROR_STOP=1 -Atc 'SELECT value FROM proof'
}

phase_setup() {
    docker_begin
    write_compose "$PG_SERVICE"
    compose up -d --no-build --pull never
    ready pg_admin "$PG_DATABASE" -Atc 'SELECT 1'
    pg_admin "$PG_DATABASE" <<SQL
CREATE ROLE "$PG_APP" LOGIN PASSWORD '$PG_APP_PASSWORD';
CREATE TABLE proof(value text PRIMARY KEY);
INSERT INTO proof VALUES ('$TOKEN');
GRANT SELECT ON proof TO "$PG_APP";
SQL
}

phase_break() {
    write_compose "$PREFIX-missing-v$VARIANT"
    compose up -d --no-build --pull never "$CLIENT_SERVICE"
}


phase_check() {
    local host rows extra
    host=$(compose exec -T "$CLIENT_SERVICE" printenv PGHOST)
    [[ $host == "$PG_SERVICE" ]]
    extra=$(docker inspect --format '{{json .HostConfig.ExtraHosts}}' "$(compose ps -q "$CLIENT_SERVICE")")
    [[ $extra == null || $extra == '[]' ]]
    rows=$(client_query)
    [[ $rows == "$TOKEN" ]]
}
