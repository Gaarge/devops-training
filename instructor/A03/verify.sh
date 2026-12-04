#!/usr/bin/env bash

phase_probe() {
    local output
    if output=$(play --check 2>&1); then return 1; fi
    [[ $output == *"devops_lab_unavailable_$VARIANT"* ]]
    if systemctl is-active --quiet "$TARGET"; then return 1; fi
}

phase_repair() {
    inventory local
    play
    ready http_body "$URL" "$TOKEN"
    local output
    output=$(play)
    grep -Eq '^localhost +:.*changed=0 +unreachable=0 +failed=0' <<< "$output"
}
