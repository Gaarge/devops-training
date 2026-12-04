#!/usr/bin/env bash

WEB="$PREFIX-web"
WEB_URL="http://127.0.0.1:$PORT/"

nginx_begin() {
    docker_begin "$PORT"
    mkdir "$WORK/conf.d"
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $WEB:
    image: $NGINX_IMAGE
    pull_policy: never
    ports:
      - "127.0.0.1:$PORT:$1"
    volumes:
      - ./conf.d:/etc/nginx/conf.d:ro
COMPOSE
}

nginx_start() {
    compose up -d --no-build --pull never
}

nginx_reload() {
    compose exec -T "$WEB" nginx -t
    compose exec -T "$WEB" nginx -s reload
}
