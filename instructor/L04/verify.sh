#!/usr/bin/env bash

phase_probe() {
    held_file
    [[ ! -e $MOUNT/devops-lab-transient.log ]]
    [[ $(free_percent "$MOUNT") -lt 80 ]]
    http_body "$URL" "$TOKEN"
}

phase_repair() {
    systemctl stop "$HOLDER"
}
