#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/lib/guard.sh"
require_vm
require_root
[[ -e /proc/$$/fd/9 && /proc/$$/fd/9 -ef $VM_LOCK ]] || die 'Запускайте этапы через ./lab или tests/acceptance.sh.'
source "$ROOT/lib/catalog.sh"
source "$ROOT/lib/dependencies.sh"
source "$ROOT/lib/resources.sh"
local_docker

select_lab "$1" || die 'Неизвестное задание.'
set_variant "$3" || die 'Неизвестный вариант.'
[[ -d $META ]] || die 'Учебный каталог не подготовлен.'
source "$SOURCE/scenario.sh"

case $2 in
    setup|break) "phase_$2" ;;
    check) trap 'exit 1' ERR; phase_check ;;
    repair|probe)
        source "$ROOT/instructor/$ID/verify.sh"
        if [[ $2 == probe ]]; then trap 'exit 1' ERR; fi
        "phase_$2" ;;
    cleanup) cleanup_resources ;;
    *) die 'Неизвестный этап.' ;;
esac
