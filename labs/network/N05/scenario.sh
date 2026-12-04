source "$ROOT/lib/network.sh"

identity() {
    local pid proc
    local -a fields
    pid=$(systemctl show -p MainPID --value "$TARGET")
    [[ $pid =~ ^[1-9][0-9]*$ ]] || return 1
    proc=$(<"/proc/$pid/stat")
    read -ra fields <<< "${proc##*) }"
    printf '%s %s\n' "$pid" "${fields[19]}"
}

phase_setup() {
    pair_begin
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
    identity > "$META/identity"
}

phase_break() {
    systemctl kill --kill-whom=main --signal=STOP "$TARGET"
}


phase_check() {
    [[ $(identity) == "$(<"$META/identity")" ]]
    ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"
}
