#!/usr/bin/env bash

phase_probe() {
    if ip -n "$CLIENT" route get "$SERVER_IP"; then return 1; fi
    ns_body "$ROUTER" "http://$SERVER_IP:$PORT/" "$TOKEN"
}

phase_repair() {
    client_route add
}
