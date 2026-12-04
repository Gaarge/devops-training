#!/usr/bin/env bash

phase_probe() {
    crash_loop
}

phase_repair() {
    web_deployment healthy
    kube rollout status "deployment/$APP" --timeout=90s
}
