#!/usr/bin/env bash

phase_probe() {
    local identity_pid rest
    read -r identity_pid rest < "$META/identity"
    [[ $(ps -p "$identity_pid" -o state=) == T ]]
    ns "$CLIENT" nc -z -w 1 "$SERVER_IP" "$PORT"
    if ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"; then return 1; fi
}

phase_repair() {
    [[ $(identity) == "$(<"$META/identity")" ]]
    systemctl kill --kill-whom=main --signal=CONT "$TARGET"
}
