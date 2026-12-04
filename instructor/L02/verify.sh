#!/usr/bin/env bash

phase_probe() {
    local pid usage
    systemctl is-active --quiet "$LOAD"
    pid=$(systemctl show -p MainPID --value "$LOAD")
    [[ $pid =~ ^[1-9][0-9]*$ ]]
    sleep 1
    usage=$(LC_ALL=C ps -p "$pid" -o pcpu=)
    [[ $usage =~ ^[[:space:]]*([0-9]+)\.[0-9]+[[:space:]]*$ ]]
    ((10#${BASH_REMATCH[1]} >= 20))
    http_body "$URL" "$TOKEN"
}

phase_repair() {
    systemctl stop "$LOAD"
}
