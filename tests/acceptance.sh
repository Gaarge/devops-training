#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/lib/guard.sh"
source "$ROOT/lib/catalog.sh"
source "$ROOT/lib/dependencies.sh"
source "$ROOT/lib/resources.sh"

require_vm
require_root
local_docker
acquire_lock
ACTIVE="$VM_ROOT/active"
[[ ! -e $ACTIVE && ! -e $VM_ROOT/exam ]] || die 'Остановите активный стенд перед проверкой.'

requested=("$@")
if (($# == 0)); then
    for row in "${CATALOG[@]}"; do requested+=("${row%%|*}"); done
fi
for id in "${requested[@]}"; do select_lab "$id" || die "Неизвестный ID: $id"; done
"$ROOT/lab" doctor

logs=$(mktemp -d /tmp/devops-lab-acceptance.XXXXXX)
owned=0

stage() {
    local name=$1
    case $name in
        setup|break|check|cleanup) "$SOURCE/$name.sh" "$VARIANT" ;;
        probe|repair) "$ROOT/lib/phase.sh" "$ID" "$name" "$VARIANT" ;;
    esac
}

cleaned_up() {
    local kind name objects resource
    [[ -f $META/resources ]] || return 0
    while IFS=$'\t' read -r kind name; do
        case $kind in
            unit)
                if unit_exists "$name" || [[ -e /etc/systemd/system/$name.d ]]; then return 1; fi
                ;;
            user)
                if getent passwd "$name" || getent group "$name"; then return 1; fi
                ;;
            cron) [[ ! -e /etc/cron.d/$name ]] || return 1 ;;
            netns) [[ ! -e /run/netns/$name ]] || return 1 ;;
            loop)
                if path_has_mount "$WORK/disk"; then return 1; fi
                objects=$(loop_devices "$name") || return 1
                [[ -z $objects ]] || return 1
                ;;
            docker)
                for resource in container network volume; do
                    objects=$(docker_objects "$resource") || return 1
                    [[ -z $objects ]] || return 1
                done
                ;;
            kind)
                objects=$(kind_cli get clusters) || return 1
                if grep -Fxq "$name" <<< "$objects"; then return 1; fi
                ;;
            kind-network)
                if docker network inspect "$name" >/dev/null 2>&1; then return 1; fi
                ;;
            image)
                if docker image inspect "$name" >/dev/null 2>&1; then return 1; fi
                ;;
            *) return 1 ;;
        esac
    done < "$META/resources"
}

cleanup_current() {
    local volumes_after
    if [[ -d $META ]]; then
        stage cleanup || return 1
        cleaned_up || return 1
        volumes_after=$(docker volume ls -q | LC_ALL=C sort) || return 1
        diff -u <(printf '%s\n' "$volumes_before") <(printf '%s\n' "$volumes_after") || return 1
    fi
    if path_has_mount "$WORK"; then return 1; fi
    rm -rf --one-file-system -- "$WORK" || return 1
    [[ ! -e $WORK && ! -L $WORK ]] || return 1
    rm -f -- "$ACTIVE" || return 1
    owned=0
}

finish() {
    local status=$?
    if ((owned)); then
        if cleanup_current >> "$logs/cleanup-on-exit.log" 2>&1; then
            printf 'После ошибки учебные ресурсы очищены.\n' >&2
        else
            printf 'Очистка не завершена. Повторите sudo ./lab stop в ВМ.\n' >&2
            status=1
        fi
    fi
    if ((status == 0)); then
        rm -rf -- "$logs"
    else
        printf 'Журналы приёмки: %s\n' "$logs" >&2
    fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

begin_case() {
    [[ ! -e $WORK && ! -L $WORK ]] || die "Каталог уже занят: $WORK"
    volumes_before=$(docker volume ls -q | LC_ALL=C sort)
    printf '%s %s practice\n' "$ID" "$VARIANT" > "$ACTIVE"
    chmod 0644 "$ACTIVE"
    owned=1
    install -d -m 0755 "$WORK"
    install -d -m 0700 "$META"
}

require_stage() {
    local label=$1 entry=$2
    if ! stage "$entry" > "$logs/$CASE.$label.log" 2>&1; then die "$CASE — не пройден этап $label"; fi
}

normal_case() {
    local code=0
    begin_case
    require_stage setup setup
    require_stage check-healthy check
    require_stage break break
    require_stage probe-fault probe
    stage check > "$logs/$CASE.check-fault.log" 2>&1 || code=$?
    [[ $code == 1 ]] || die "$CASE — ожидалось обнаружение неисправности (код 1), получено $code"
    require_stage repair repair
    require_stage check-repaired check
    cleanup_current > "$logs/$CASE.cleanup.log" 2>&1 || die "$CASE — очистка не прошла"
    printf 'PASS %s, исправный → неисправный → восстановленный → очищен\n' "$CASE"
}

for id in "${requested[@]}"; do
    select_lab "$id"
    for variant in 0 1 2; do
        set_variant "$variant"
        CASE="$ID-v$VARIANT"
        normal_case
        if ((VARIANT == 0)); then
            CASE="$ID-v0-repeat"
            begin_case
            require_stage setup setup
            require_stage break break
            require_stage probe-fault probe
            cleanup_current > "$logs/$CASE.cleanup.log" 2>&1 || die "$CASE — очистка не прошла"
            printf 'PASS %s, повторный запуск и очистка\n' "$CASE"
        fi
    done
done
