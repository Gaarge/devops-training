#!/usr/bin/env bash

phase_probe() {
    local pod address
    pod=$(ready_web_pod)
    address=$(jq -er '.status.podIP' <<< "$pod")
    probe_body "http://$address/" "$TOKEN"
    service_unavailable
}

phase_repair() {
    service_apply "$TOKEN"
    wait_kube probe_body "$URL" "$TOKEN"
}
