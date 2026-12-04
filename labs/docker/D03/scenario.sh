source "$ROOT/lib/postgres.sh"

PGDATA_PATH=/devops-lab-data

write_compose() {
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $PG_SERVICE:
    image: $POSTGRES_IMAGE
    pull_policy: never
    environment:
      POSTGRES_PASSWORD: "$PG_ADMIN_PASSWORD"
      POSTGRES_DB: "$PG_DATABASE"
      PGDATA: "$PGDATA_PATH"
    ports:
      - "127.0.0.1:$PORT:5432"
    tmpfs:
      - /var/lib/postgresql/data
COMPOSE
    if [[ $1 == persistent ]]; then
        cat >> "$WORK/compose.yaml" <<COMPOSE
    volumes:
      - data:$PGDATA_PATH
volumes:
  data:
COMPOSE
    else
        printf '      - %s:size=128m\n' "$PGDATA_PATH" >> "$WORK/compose.yaml"
    fi
}

wait_for_postgres() {
    local deadline=$((SECONDS + 45))
    while ((SECONDS < deadline)); do
        if pg_admin "$PG_DATABASE" -Atc 'SELECT 1' >/dev/null 2>&1; then return 0; fi
        sleep 0.5
    done
    compose logs --no-color --tail 40 "$PG_SERVICE" >&2 || true
    return 1
}

seed_db() {
    compose up -d --no-build --pull never
    wait_for_postgres
    pg_admin "$PG_DATABASE" < "$META/seed.sql"
}

order_rows() {
    pg_admin "$PG_DATABASE" -Atc 'SELECT id, customer, receipt FROM public.orders ORDER BY id'
}

same_data() {
    order_rows > "$META/observed"
    cmp --silent "$META/orders" "$META/observed"
}

phase_setup() {
    local receipt
    docker_begin "$PORT"
    receipt=$(openssl rand -hex 16)
    cat > "$META/seed.sql" <<SQL
CREATE TABLE public.orders (id integer PRIMARY KEY, customer text NOT NULL, receipt text UNIQUE NOT NULL);
INSERT INTO public.orders VALUES
  ($((101 + VARIANT)), 'Amina', '$receipt-a'),
  ($((203 + VARIANT)), 'Boris', '$receipt-b'),
  ($((345 + VARIANT)), 'Daria', '$receipt-c');
SQL
    write_compose persistent
    seed_db
    order_rows > "$META/orders"
}

phase_break() {
    compose down --volumes
    write_compose ephemeral
    seed_db
}


persistent_mount() {
    local id=$1 config data_dir target mount name
    data_dir=$(compose exec -T "$PG_SERVICE" printenv PGDATA)
    [[ $data_dir == /* ]] || return 1
    config=$(compose config --format json)
    # Obtain the actual Compose volume name for the mount that contains PGDATA.
    mount=$(jq -er --arg service "$PG_SERVICE" --arg dir "$data_dir" '
        . as $project | .services[$service].volumes[]
        | .target as $target
        | select(.type == "volume" and ($dir == $target or ($dir | startswith($target + "/"))))
        | [.target, $project.volumes[.source].name] | @tsv
    ' <<< "$config") || return 1
    [[ $mount != *$'\n'* ]] || return 1
    IFS=$'\t' read -r target name <<< "$mount"
    [[ -n $target && $name == "$PREFIX"_* ]] || return 1
    docker inspect --format '{{json .Mounts}}' "$id" |
        jq -e --arg target "$target" --arg name "$name" \
            'any(.[]; .Type == "volume" and .Destination == $target and .Name == $name)'
}

phase_check() {
    local before after
    before=$(compose ps -q "$PG_SERVICE")
    [[ -n $before ]]
    same_data
    persistent_mount "$before"
    compose up -d --no-build --pull never --force-recreate --renew-anon-volumes "$PG_SERVICE"
    wait_for_postgres
    after=$(compose ps -q "$PG_SERVICE")
    [[ -n $after && $after != "$before" ]]
    same_data
}
