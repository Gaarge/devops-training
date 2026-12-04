#!/usr/bin/env bash

phase_probe() {
    dns_ready "$WRONG_IP"
    ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"
}

phase_repair() {
    write_dns "$SERVER_IP"
    systemctl restart "$DNS"
    ready dns_ready "$SERVER_IP"
}
