#!/usr/bin/env bash

phase_probe() {
    ns_body "$SERVER" "http://$SERVER_IP:$PORT/" "$TOKEN"
    if ns "$CLIENT" nc -z -w 1 "$SERVER_IP" "$PORT"; then return 1; fi
    ns "$SERVER" nft list chain inet devops_lab input | grep -q 'policy drop'
}

phase_repair() {
    firewall open
}
