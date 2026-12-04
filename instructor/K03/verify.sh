#!/usr/bin/env bash

phase_probe() {
    local metrics
    metrics=$(probe_get "http://$EXPORTER:$SCRAPE_PORT/metrics")
    grep -q '^node_exporter_build_info{' <<< "$metrics"
    target_state "$WRONG" down
}

phase_repair() {
    prom_config "$RIGHT"
    restart_prom
    wait_kube target_state "$RIGHT" up
    wait_kube promql node_exporter_build_info
}
