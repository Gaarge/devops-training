#!/usr/bin/env bash

phase_probe() {
    http_body "http://127.0.0.1:$((PORT + 1 + VARIANT % 2))/" "$TOKEN"
    if http_body "$WEB_URL" "$TOKEN"; then return 1; fi
}

phase_repair() {
    mapped_to "$PORT"
}
