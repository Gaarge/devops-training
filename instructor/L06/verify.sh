#!/usr/bin/env bash

phase_probe() {
    [[ $(systemctl show -p ExecMainStatus --value "$TARGET") == 203 ]]
    systemctl is-failed --quiet "$TARGET"
}

phase_repair() {
    sed -i "s|ExecStart=$WORK/devops-lab-missing-v$VARIANT|ExecStart=/usr/bin/socat|" "$UNIT"
    systemctl daemon-reload
    systemctl start "$TARGET"
    ready http_body "$URL" "$TOKEN"
}
