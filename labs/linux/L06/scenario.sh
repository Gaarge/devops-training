TARGET="$PREFIX.service"
UNIT="/etc/systemd/system/$TARGET"
URL="http://127.0.0.1:$PORT/"

phase_setup() {
    require_free_port "$PORT"
    install_http
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" root ''
    start_http "$TARGET" "$URL" "$TOKEN"
}

phase_break() {
    systemctl stop "$TARGET"
    sed -i "s|ExecStart=/usr/bin/socat|ExecStart=$WORK/devops-lab-missing-v$VARIANT|" "$UNIT"
    systemctl daemon-reload
    systemctl start "$TARGET" && return 1
    ready systemctl is-failed --quiet "$TARGET"
}


phase_check() {
    systemctl is-active --quiet "$TARGET"
    [[ $(systemctl show -p MainPID --value "$TARGET") =~ ^[1-9][0-9]*$ ]]
    http_body "$URL" "$TOKEN"
}
