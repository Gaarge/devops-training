#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/lib/catalog.sh"
source "$ROOT/lib/guard.sh"
cd "$ROOT"

fail() {
    printf 'FAIL %s\n' "$*" >&2
    exit 1
}

while IFS= read -r -d '' script; do bash -n "$script"; done \
    < <(find lib labs instructor tests -type f -name '*.sh' -print0)
bash -n lab
bash -n setup.sh

[[ ${#CATALOG[@]} == 30 ]]
declare -A seen=() ports=()
for row in "${CATALOG[@]}"; do
    select_lab "${row%%|*}"
    [[ ! -v 'seen[$ID]' ]]
    seen[$ID]=1
    for stage in setup break check cleanup; do [[ -x $SOURCE/$stage.sh ]]; done
    for file in task.md hints.md interview.md scenario.sh; do [[ -s $SOURCE/$file ]]; done
    for file in solution.md verify.sh; do [[ -s $ROOT/instructor/$ID/$file ]]; done
    [[ $(grep -cE '^[1-3]\. ' "$SOURCE/hints.md") == 3 && $(wc -l < "$SOURCE/hints.md") == 3 ]]
    questions=$(grep -cE '^[1-5]\. ' "$SOURCE/interview.md")
    ((questions >= 3 && questions <= 5))
    ! grep -Eq '^phase_(repair|probe)\(' "$SOURCE/scenario.sh" || fail "Материалы преподавателя в $ID"
    for variant in 0 1 2; do
        set_variant "$variant"
        for port in "$PORT" "$AUX_PORT" "$THIRD_PORT"; do
            [[ ! -v 'ports[$port]' ]] || fail "Коллизия порта $port"
            ports[$port]=$ID
        done
    done
done
printf 'PASS структура и синтаксис Bash, 30 заданий и 90 вариантов\n'

[[ $(./lab list | wc -l) == 30 ]]
[[ $(./lab progress | wc -l) == 32 ]]
for id in L01 A02 K03; do
    output=$(./lab interview "$id")
    [[ $output == "# $id — вопросы собеседования"* ]]
done
./lab status >/dev/null
if ./lab interview X99 >/dev/null 2>&1; then fail 'CLI принял неизвестный ID'; fi
printf 'PASS открытые команды CLI\n'
(
    source /etc/os-release
    if [[ $ID != ubuntu || $VERSION_ID != 24.04 ]]; then
        for action in doctor 'start L01' stop; do
            read -ra args <<< "$action"
            status=0
            ./lab "${args[@]}" >/dev/null 2>&1 || status=$?
            [[ $status == 2 ]] || fail "Защита ОС CLI: $action"
        done
        status=0
        ./setup.sh </dev/null >/dev/null 2>&1 || status=$?
        [[ $status == 2 ]] || fail 'Защита ОС установщика'
        printf 'PASS защита CLI и установщика на хосте вне Ubuntu 24.04\n'
    fi
)

response=$(printf 'GET / HTTP/1.1\r\nHost: localhost\r\n\r\n' | LAB_BODY=devops-lab-test bash lib/http.sh)
[[ $response == $'HTTP/1.1 200 OK\r\n'*$'Content-Length: 15\r\n'*$'\r\n\r\ndevops-lab-test' ]]
printf 'PASS HTTP-ответ Bash на тестовом потоке, без слушающего сокета\n'

temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT

logic_stage() {
    bash -Eeuo pipefail -c '
        ROOT=$1
        source "$ROOT/lib/catalog.sh"
        source "$ROOT/lib/guard.sh"
        select_lab "$2"
        set_variant "$3"
        WORK=$4
        META="$WORK/.lab"
        mkdir -p "$META"
        source "$SOURCE/scenario.sh"
        source "$ROOT/instructor/$ID/verify.sh"
        "phase_$5"
    ' bash "$ROOT" "$id" "$variant" "$temp/$id/$variant" "$1"
}

for id in L09 A01; do
    for variant in 0 1 2; do
        logfile="$temp/$id-$variant.log"
        for stage in setup check break probe; do
            logic_stage "$stage" >>"$logfile" 2>&1 || { cat "$logfile" >&2; fail "$id/$variant/$stage"; }
        done
        if logic_stage check >"$temp/broken.log" 2>&1; then
            fail "$id/$variant прошёл в неисправном состоянии"
        fi
        for stage in repair check; do
            logic_stage "$stage" >>"$logfile" 2>&1 || { cat "$logfile" >&2; fail "$id/$variant/$stage"; }
        done
    done
    printf 'PASS %s, три локальных варианта setup → break → repair с проверками\n' "$id"
done
