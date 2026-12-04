#!/usr/bin/env bash

WEB="$PREFIX-web"
WEB_URL="http://127.0.0.1:$PORT/"

compose_web() {
    cat > "$WORK/compose.yaml" <<COMPOSE
services:
  $WEB:
    image: $1
    pull_policy: never
    ports:
      - "127.0.0.1:$2:80"
COMPOSE
}

compose_up() {
    compose up -d --no-build --pull never "$@"
}

container_id() {
    compose ps -aq "$1"
}
