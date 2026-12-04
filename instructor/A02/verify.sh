#!/usr/bin/env bash

phase_probe() {
    local output
    if output=$(pipeline run 2>&1); then return 1; fi
    if [[ $output != *"Артефакт сборки не содержит VERSION_TAG_V$VARIANT."* ]]; then
        printf '%s\n' "$output" >&2
        return 1
    fi
    http_body "$URL" "$TOKEN-$OLD"
}

phase_repair() {
    printf 'ARTIFACT_KEY=IMAGE_TAG\n' > "$WORK/deploy.env"
    pipeline run
}
