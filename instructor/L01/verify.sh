#!/usr/bin/env bash

phase_probe() {
    systemctl is-failed --quiet "$TARGET"
    http_body "$URL" "$TOKEN-other"
}

phase_repair() {
    systemctl stop "$OTHER"
    systemctl start "$TARGET"
    ready http_body "$URL" "$TOKEN"
}
