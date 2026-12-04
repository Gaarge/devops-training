source "$ROOT/lib/nginx.sh"

BACKEND="$PREFIX-backend"
BACKEND_PORT=$((8080 + VARIANT * 10))

proxy_config() {
    cat > "$WORK/conf.d/frontend.conf" <<CONFIG
server {
    listen 80;
    location / {
        proxy_pass http://$BACKEND:$1;
    }
}
CONFIG
}

phase_setup() {
    nginx_begin 80
    mkdir "$WORK/backend"
    cat >> "$WORK/compose.yaml" <<COMPOSE
    depends_on:
      - $BACKEND
  $BACKEND:
    image: $NGINX_IMAGE
    pull_policy: never
    volumes:
      - ./backend:/etc/nginx/conf.d:ro
COMPOSE
    cat > "$WORK/backend/backend.conf" <<CONFIG
server {
    listen $BACKEND_PORT;
    location / {
        default_type text/plain;
        return 200 '$TOKEN';
    }
}
CONFIG
    proxy_config "$BACKEND_PORT"
    nginx_start
    ready http_body "$WEB_URL" "$TOKEN"
}

phase_break() {
    proxy_config "$((BACKEND_PORT + 1))"
    nginx_reload
    ready reports_502
}

reports_502() {
    local status
    status=$(curl -sS --noproxy '*' --max-time 4 -o /dev/null -w '%{http_code}' "$WEB_URL")
    [[ $status == 502 ]]
}


backend_saw() {
    local request=$1 logs
    logs=$(compose logs --no-color "$BACKEND") || return 1
    grep -Fq "\"GET /$request " <<< "$logs"
}

phase_check() {
    local request response
    request=$(openssl rand -hex 12)
    response=$(http "$WEB_URL$request" --write-out $'\n%{http_code}')
    [[ $response == "$TOKEN"$'\n200' ]]
    ready backend_saw "$request"
}
