#!/usr/bin/env bash

VM_ROOT=/var/lib/devops-lab
VM_STAMP="$VM_ROOT/confirmed-vm"
VM_LOCK="$VM_ROOT/lock"

die() {
    printf '%s\n' "$*" >&2
    exit 2
}

require_ubuntu_vm() {
    local ID VERSION_ID
    source /etc/os-release
    [[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || die 'Требуется выделенная Ubuntu Server 24.04 LTS.'
    systemd-detect-virt --vm --quiet || die 'Виртуальная машина не обнаружена.'
    [[ $(ps -p 1 -o comm=) == systemd ]] || die 'Требуется systemd в качестве PID 1.'
}

require_root() {
    ((EUID == 0)) || die 'Для этой команды требуется sudo внутри учебной ВМ.'
}

require_vm() {
    require_ubuntu_vm
    [[ -f $VM_STAMP && ! -L $VM_STAMP ]] || die 'Сначала выполните sudo ./setup.sh в учебной ВМ.'
    [[ $(stat -c '%u:%a' "$VM_STAMP") == 0:644 ]] || die 'Неверный владелец или режим отметки установки.'
    [[ $(<"$VM_STAMP") == "$(</etc/machine-id)" ]] || die 'Отметка установки принадлежит другой ВМ.'
}

local_docker() {
    unset DOCKER_CONTEXT DOCKER_TLS DOCKER_TLS_VERIFY DOCKER_CERT_PATH
    export DOCKER_HOST=unix:///var/run/docker.sock
    export KIND_EXPERIMENTAL_PROVIDER=docker
}

confirm() {
    local answer
    printf '%s Введите %s для подтверждения: ' "$1" "$2" >&2
    IFS= read -r answer && [[ $answer == "$2" ]]
}

acquire_lock() {
    exec 9>"$VM_LOCK"
    flock -n 9 || die 'Другая команда тренажёра уже выполняется.'
}

path_has_mount() {
    local mountpoints target
    mountpoints=$(findmnt -rn -o TARGET) || die 'Не удалось прочитать список смонтированных файловых систем.'
    while IFS= read -r target; do
        if [[ $target == "$1" || $target == "$1/"* ]]; then return 0; fi
    done <<< "$mountpoints"
    return 1
}
