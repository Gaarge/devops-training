source "$ROOT/lib/postgres.sh"

DUMP="$WORK/devops-lab-backup.dump"

snapshot() {
    pg_admin "$PG_DATABASE" -At <<'SQL'
SELECT count(*) FROM public.events;
SELECT id, label, qty FROM public.events ORDER BY id;
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'events' ORDER BY ordinal_position;
SELECT contype, pg_get_constraintdef(oid), convalidated
FROM pg_constraint WHERE conrelid = 'public.events'::regclass ORDER BY contype, pg_get_constraintdef(oid);
SQL
}

phase_setup() {
    pg_begin
    pg_admin postgres -c "CREATE DATABASE \"$PG_DATABASE\""
    pg_admin "$PG_DATABASE" <<SQL
CREATE TABLE public.events (
    id integer PRIMARY KEY,
    label text NOT NULL UNIQUE,
    qty integer NOT NULL CHECK (qty > 0)
);
INSERT INTO public.events SELECT id, '$TOKEN-' || id, id * ($VARIANT + 2)
FROM generate_series(1, $((12 + VARIANT * 5))) AS id;
SQL
    snapshot > "$META/snapshot"
    compose exec -T -e "PGPASSWORD=$PG_ADMIN_PASSWORD" "$PG_SERVICE" \
        pg_dump -w -h 127.0.0.1 -U postgres --format=custom "$PG_DATABASE" > "$DUMP"
}

phase_break() {
    pg_admin postgres -c "DROP DATABASE \"$PG_DATABASE\""
}


phase_check() {
    snapshot > "$META/restored"
    cmp --silent "$META/snapshot" "$META/restored"
}
