TARGET="$PREFIX.service"
UNIT="/etc/systemd/system/$TARGET"
URL="http://127.0.0.1:$PORT/"

restart_config() {
    sed -i '/^Restart=/d; /^RestartSec=/d' "$UNIT"
    printf 'Restart=%s\nRestartSec=1s\n' "$1" >> "$UNIT"
    systemctl daemon-reload
    systemctl restart "$TARGET"
    ready http_body "$URL" "$TOKEN"
}

phase_setup() {
    require_free_port "$PORT"
    install_http
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" root ''
    sed -i -e '/^\[Unit\]$/a StartLimitBurst=12' \
        -e '/^\[Service\]$/a SuccessExitStatus=143' "$UNIT"
    restart_config on-failure
}

phase_break() {
    restart_config no
}


responds_with_new_pid() {
    local old=$1 current
    current=$(systemctl show -p MainPID --value "$TARGET")
    [[ $current != "$old" && $current != 0 ]] && http_body "$URL" "$TOKEN"
}

phase_check() {
    local old restart_delay wait
    case "$(systemctl show -p Restart --value "$TARGET")" in
        always|on-failure|on-abnormal|on-abort) ;;
        *) return 1 ;;
    esac
    http_body "$URL" "$TOKEN"
    old=$(systemctl show -p MainPID --value "$TARGET")
    systemctl kill --kill-whom=main --signal=KILL "$TARGET"
    ready responds_with_new_pid "$old"
    systemctl stop "$TARGET"
    restart_delay=$(systemctl show -p RestartUSec --value "$TARGET")
    wait=2
    if [[ $restart_delay =~ ^([0-9]+)s$ ]] && ((BASH_REMATCH[1] < 10)); then
        wait=$((BASH_REMATCH[1] + 1))
    fi
    sleep "$wait"
    [[ $(systemctl show -p ActiveState --value "$TARGET") == inactive ]]
    start_http "$TARGET" "$URL" "$TOKEN"
}
