#!/usr/bin/env bash

phase_probe() {
    [[ $(systemctl show -p Restart --value "$TARGET") == no ]]
    http_body "$URL" "$TOKEN"
    systemctl kill --kill-whom=main --signal=KILL "$TARGET"
    ready systemctl is-failed --quiet "$TARGET"
    [[ $(systemctl show -p MainPID --value "$TARGET") == 0 ]]
    start_http "$TARGET" "$URL" "$TOKEN"
}

phase_repair() {
    restart_config on-failure
}
