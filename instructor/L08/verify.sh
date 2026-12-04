#!/usr/bin/env bash

phase_probe() {
    systemctl is-active --quiet cron.service
    grep -Fxq 'PATH=/usr/bin:/bin' "$CRON"
    [[ ! -e $RESULT ]]
}

phase_repair() {
    write_cron '/usr/bin:/bin' "$WORK/bin/devops-lab-collect"
}
