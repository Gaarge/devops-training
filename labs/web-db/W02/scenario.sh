source "$ROOT/lib/nginx.sh"

host_conf() {
    cat > "$WORK/conf.d/$1.conf" <<CONFIG
server {
    listen 80;
    server_name $2;
    root /srv/$1;
}
CONFIG
}

request_host() {
    local actual
    actual=$(http "$WEB_URL" -H "Host: $1") && [[ $actual == "$2" ]]
}

phase_setup() {
    nginx_begin 80
    mkdir "$WORK/app1" "$WORK/app2"
    printf '%s\n' "$TOKEN-app1" > "$WORK/app1/index.html"
    printf '%s\n' "$TOKEN-app2" > "$WORK/app2/index.html"
    cat >> "$WORK/compose.yaml" <<'COMPOSE'
      - ./app1:/srv/app1:ro
      - ./app2:/srv/app2:ro
COMPOSE
    host_conf app1 app1.lab.test
    host_conf app2 app2.lab.test
    nginx_start
    ready request_host app2.lab.test "$TOKEN-app2"
}

phase_break() {
    host_conf app2 app1.lab.test
    nginx_reload
    ready request_host app2.lab.test "$TOKEN-app1"
}


phase_check() {
    request_host app1.lab.test "$TOKEN-app1"
    request_host app2.lab.test "$TOKEN-app2"
}
