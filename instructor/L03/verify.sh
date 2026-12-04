#!/usr/bin/env bash

phase_probe() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    [[ $(free_percent "$MOUNT") -lt 40 ]]
    [[ -s $MOUNT/logs/devops-lab-archive-03.log ]]
}

phase_repair() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    rm -- "$MOUNT"/logs/devops-lab-archive-{01,02,03}.log
}
