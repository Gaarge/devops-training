#!/usr/bin/env bash

phase_probe() {
    if build_local "$VERIFY"; then return 1; fi
    if http_body "$WEB_URL" "$TOKEN"; then return 1; fi
}

phase_repair() {
    dockerfile site
    deploy_image
}
