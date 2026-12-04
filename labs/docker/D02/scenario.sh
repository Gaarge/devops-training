source "$ROOT/lib/container-web.sh"

mapped_to() {
    compose_web "$NGINX_IMAGE" "$1"
    cat >> "$WORK/compose.yaml" <<'COMPOSE'
    volumes:
      - ./site:/usr/share/nginx/html:ro
COMPOSE
    compose_up
    ready http_body "http://127.0.0.1:$1/" "$TOKEN"
}

phase_setup() {
    docker_begin "$PORT" "$AUX_PORT" "$THIRD_PORT"
    mkdir "$WORK/site"
    printf '%s\n' "$TOKEN" > "$WORK/site/index.html"
    mapped_to "$PORT"
}

phase_break() {
    mapped_to "$((PORT + 1 + VARIANT % 2))"
}


phase_check() {
    local mapping
    mapping=$(compose port "$WEB" 80)
    [[ $mapping == "127.0.0.1:$PORT" ]]
    http_body "$WEB_URL" "$TOKEN"
}
