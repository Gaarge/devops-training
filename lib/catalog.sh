#!/usr/bin/env bash

CATALOG=(
    'L01|linux|1|Конфликт портов'
    'L02|linux|1|Высокая нагрузка CPU'
    'L03|linux|1|Заполненный диск'
    'L04|linux|2|Удалённый открытый файл'
    'L05|linux|1|Права доступа'
    'L06|linux|1|Неисправный systemd-сервис'
    'L07|linux|2|Восстановление systemd-сервиса'
    'L08|linux|2|Cron'
    'L09|linux|2|Анализ логов'
    'N01|network|1|Недоступный сервер'
    'N02|network|2|DNS'
    'N03|network|3|Маршрутизация'
    'N04|network|2|Firewall'
    'N05|network|2|TCP есть, HTTP нет'
    'W01|web-db|1|Nginx 502'
    'W02|web-db|1|Виртуальные хосты'
    'W03|web-db|2|TLS'
    'W04|web-db|2|PostgreSQL'
    'W05|web-db|2|Восстановление PostgreSQL'
    'D01|docker|1|Restart loop'
    'D02|docker|1|Контейнер недоступен'
    'D03|docker|3|Потеря данных'
    'D04|docker|2|Контейнерные сети'
    'D05|docker|2|Dockerfile'
    'A01|automation|2|Git'
    'A02|automation|3|CI/CD'
    'A03|automation|2|Ansible'
    'K01|kubernetes|2|CrashLoopBackOff'
    'K02|kubernetes|2|Неисправный Kubernetes Service'
    'K03|kubernetes|3|Prometheus'
)

select_lab() {
    local row index
    for index in "${!CATALOG[@]}"; do
        row=${CATALOG[index]}
        IFS='|' read -r ID GROUP LEVEL TITLE <<< "$row"
        if [[ $ID == "$1" ]]; then
            NUMBER=$((index + 1))
            SOURCE="$ROOT/labs/$GROUP/$ID"
            PREFIX="devops-lab-${ID,,}"
            WORK="$VM_ROOT/runtime/$PREFIX"
            META="$WORK/.lab"
            return 0
        fi
    done
    return 1
}

set_variant() {
    [[ $1 =~ ^[0-2]$ ]] || return 2
    VARIANT=$1
    PORT=$((18080 + 10 * NUMBER + VARIANT * 400))
    AUX_PORT=$((PORT + 1))
    THIRD_PORT=$((PORT + 2))
    OCTET=$((NUMBER + VARIANT * 40))
    TOKEN="$PREFIX-v$VARIANT"
}
