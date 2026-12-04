TARGET="$PREFIX.service"
LOAD="$PREFIX-worker.service"
URL="http://127.0.0.1:$PORT/"
LIMIT=$((600 + VARIANT * 120))

phase_setup() {
    require_free_port "$PORT"
    install_http
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" root ''
    start_http "$TARGET" "$URL" "$TOKEN"
    systemctl show -p MainPID --value "$TARGET" > "$META/target.pid"
    unit_install "$LOAD" <<UNIT
[Unit]
Description=$LOAD

[Service]
Type=exec
ExecStart=/usr/bin/bash -c 'while :; do :; done'
CPUQuota=100%
Nice=15
RuntimeMaxSec=$LIMIT
TimeoutStopSec=3s
UNIT
}

phase_break() {
    systemctl start "$LOAD"
}


phase_check() {
    ! systemctl is-active --quiet "$LOAD"
    [[ $(systemctl show -p MainPID --value "$LOAD") == 0 ]]
    systemctl is-active --quiet "$TARGET"
    [[ $(systemctl show -p MainPID --value "$TARGET") == "$(<"$META/target.pid")" ]]
    http_body "$URL" "$TOKEN"
}
