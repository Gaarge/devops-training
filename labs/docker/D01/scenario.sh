source "$ROOT/lib/container-web.sh"

container_state() {
    local id
    id=$(container_id "$WEB") && [[ -n $id ]] &&
        docker inspect --format '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}} {{.RestartCount}} {{.State.Pid}}' "$id"
}

healthy_web() {
    local state
    state=$(container_state) && [[ $state == 'running healthy '* ]] && http_body "$WEB_URL" "$TOKEN"
}

restart_seen() {
    local id restarts
    id=$(container_id "$WEB") && [[ -n $id ]] || return 1
    restarts=$(docker inspect --format '{{.RestartCount}}' "$id") || return 1
    [[ $restarts =~ ^[1-9][0-9]*$ ]]
}

write_compose() {
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $WEB:
    image: $BUSYBOX_IMAGE
    pull_policy: never
    restart: on-failure
    environment:
      DEVOPS_LAB_MODE: "$1"
    entrypoint: ["/bin/sh", "/srv/start.sh"]
    ports:
      - "127.0.0.1:$PORT:8080"
    volumes:
      - ./site:/srv:ro
    healthcheck:
      test: ["CMD", "wget", "-q", "-O", "/dev/null", "http://127.0.0.1:8080/"]
      interval: 2s
      timeout: 1s
      retries: 3
COMPOSE
}

phase_setup() {
    docker_begin "$PORT"
    mkdir "$WORK/site"
    printf '%s\n' "$TOKEN" > "$WORK/site/index.html"
    cat > "$WORK/site/start.sh" <<'SCRIPT'
#!/bin/sh
if [ "$DEVOPS_LAB_MODE" != serve ]; then
    printf '%s\n' 'Unsupported DEVOPS_LAB_MODE. Expected serve.' >&2
    exit 64
fi
exec httpd -f -p 8080 -h /srv
SCRIPT
    write_compose serve
    compose_up
    ready healthy_web
}

phase_break() {
    write_compose "invalid-v$VARIANT"
    compose_up --force-recreate
    ready restart_seen
}


phase_check() {
    local before after
    ready healthy_web
    before=$(container_state)
    sleep 5
    after=$(container_state)
    [[ $after == "$before" ]]
    healthy_web
}
