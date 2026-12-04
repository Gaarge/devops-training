#!/usr/bin/env bash

phase_probe() {
    reports_502
    compose exec -T "$BACKEND" wget -qO- "http://127.0.0.1:$BACKEND_PORT/" | grep -Fx "$TOKEN"
}

phase_repair() {
    proxy_config "$BACKEND_PORT"
    nginx_reload
    ready http_body "$WEB_URL" "$TOKEN"
}
