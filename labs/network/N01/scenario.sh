source "$ROOT/lib/network.sh"

phase_setup() {
    pair_begin
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
}

phase_break() {
    network_http_start "$TARGET" 127.0.0.1 "$PORT" "$TOKEN"
}


phase_check() {
    ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"
}
