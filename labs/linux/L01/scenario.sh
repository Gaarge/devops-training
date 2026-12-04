TARGET="$PREFIX.service"
OTHER="$PREFIX-contender.service"
URL="http://127.0.0.1:$PORT/"

phase_setup() {
    require_free_port "$PORT"
    install_http
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" root ''
    start_http "$TARGET" "$URL" "$TOKEN"
}

phase_break() {
    systemctl stop "$TARGET"
    http_unit "$OTHER" 127.0.0.1 "$PORT" "$TOKEN-other" root ''
    start_http "$OTHER" "$URL" "$TOKEN-other"
    systemctl start "$TARGET" || true
    ready systemctl is-failed --quiet "$TARGET"
}


phase_check() {
    systemctl is-active --quiet "$TARGET"
    http_body "$URL" "$TOKEN"
}
