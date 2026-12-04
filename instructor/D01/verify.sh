#!/usr/bin/env bash

phase_probe() {
    restart_seen
    if healthy_web; then return 1; fi
}

phase_repair() {
    write_compose serve
    compose_up --force-recreate
    ready healthy_web
}
