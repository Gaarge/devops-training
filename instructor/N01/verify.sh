#!/usr/bin/env bash

phase_probe() {
    ns_body "$SERVER" "http://127.0.0.1:$PORT/" "$TOKEN"
    if ns "$CLIENT" nc -z -w 1 "$SERVER_IP" "$PORT"; then return 1; fi
}

phase_repair() {
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
}
