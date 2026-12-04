#!/usr/bin/env bash

phase_probe() {
    systemctl is-active --quiet "$TARGET"
    if runuser -u "$PREFIX" -- test -r "$CONF"; then return 1; fi
    if http_body "$URL" "$TOKEN"; then return 1; fi
}

phase_repair() {
    chgrp "$PREFIX" "$WORK/conf" "$CONF"
    chmod 0750 "$WORK/conf"
    chmod 0640 "$CONF"
}
