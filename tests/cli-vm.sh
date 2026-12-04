#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/lib/guard.sh"
require_vm
require_root

ACTIVE="$VM_ROOT/active"
EXAM="$VM_ROOT/exam"
[[ ! -e $ACTIVE && ! -e $EXAM ]] || die 'Остановите активный стенд перед проверкой CLI.'
sandbox=$(mktemp -d /tmp/devops-lab-cli.XXXXXX)
owned=0

finish() {
    local status=$?
    if ((owned)); then
        "$sandbox/lab" stop >> "$sandbox/cli.log" 2>&1 || status=1
    fi
    if ((status == 0)); then
        rm -rf -- "$sandbox"
    else
        printf 'Журнал проверки CLI: %s/cli.log\n' "$sandbox" >&2
    fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir "$sandbox/progress"
cp -a "$ROOT/lab" "$ROOT/lib" "$ROOT/labs" "$ROOT/instructor" "$sandbox"

expect() {
    local expected=$1 status=0
    shift
    "$sandbox/lab" "$@" > "$sandbox/last.log" 2>&1 || status=$?
    {
        printf '\n./lab %s → %s\n' "$*" "$status"
        cat "$sandbox/last.log"
    } >> "$sandbox/cli.log"
    [[ $status == "$expected" ]] || die "Ожидался код $expected для ./lab $*, получен $status"
}

repair() (
    local id variant mode
    acquire_lock
    read -r id variant mode < "$ACTIVE"
    [[ $id == "$1" ]] || die "У теста другой активный стенд: $id"
    "$sandbox/lib/phase.sh" "$id" repair "$variant" >> "$sandbox/cli.log" 2>&1
)

expect 0 doctor
expect 0 list
expect 2 exam
owned=1
expect 0 start L01
grep -Fqx '# L01 — Конфликт портов' "$sandbox/last.log"
grep -Fqx '## Критерии приёмки' "$sandbox/last.log"
if grep -Fq 'devops-lab-l01-contender' "$sandbox/last.log"; then die 'В описании L01 раскрыта причина.'; fi
expect 2 start L09
expect 0 status
grep -Fq L01 "$sandbox/last.log"
expect 0 interview L01
expect 1 check L01
for step in 1 2 3; do
    expect 0 hint L01
    grep -Eq "^$step\\. " "$sandbox/last.log"
done
expect 2 hint L01
printf 'no\n' | expect 2 reset L01
printf 'RESET\n' | expect 0 reset L01
expect 1 check L01
expect 0 hint L01
grep -Eq '^1\. ' "$sandbox/last.log"
printf 'no\n' | expect 2 solution L01
printf 'SOLUTION\n' | expect 0 solution L01
grep -Fq 'эталонное решение' "$sandbox/last.log"
repair L01
expect 0 check L01
expect 0 stop
owned=0
printf 'PASS CLI, запуск, проверки, подсказки, сброс и подтверждение решения\n'

for id in L09 A01; do
    owned=1
    expect 0 start "$id"
    repair "$id"
    expect 0 check "$id"
    expect 0 stop
    owned=0
done
read -r passed seconds hints attempts solutions runs < "$sandbox/progress/L01.tsv"
[[ $passed == 1 && $seconds -ge 0 && $hints == 4 && $attempts == 3 && $solutions == 1 && $runs == 2 ]]
expect 0 progress
grep -Fq 'Пройдено: 3 из 30.' "$sandbox/last.log"

owned=1
expect 0 exam
declare -A seen=()
for step in 1 2 3; do
    read -r id variant mode < "$ACTIVE"
    [[ $mode == exam && $variant =~ ^[12]$ && ! -v 'seen[$id]' ]]
    seen[$id]=1
    expect 2 hint "$id"
    printf 'SOLUTION\n' | expect 2 solution "$id"
    repair "$id"
    expect 0 check "$id"
done
[[ ! -e $ACTIVE && ! -e $EXAM ]]
owned=0
expect 0 status
grep -Fq 'Активного задания нет.' "$sandbox/last.log"
printf 'PASS CLI, прогресс и полный экзамен из трёх задач\n'
