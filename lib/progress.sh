#!/usr/bin/env bash

PROGRESS="$ROOT/progress"

read_progress() {
    PASSED=0 SECONDS_SPENT=0 HINTS=0 ATTEMPTS=0 SOLUTIONS=0 RUNS=0
    if [[ -s $PROGRESS/$1.tsv ]]; then
        IFS=$'\t' read -r PASSED SECONDS_SPENT HINTS ATTEMPTS SOLUTIONS RUNS < "$PROGRESS/$1.tsv"
    fi
}

save_progress() {
    local temp
    temp=$(mktemp "$PROGRESS/.devops-lab-$ID.XXXXXX")
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$PASSED" "$SECONDS_SPENT" "$HINTS" "$ATTEMPTS" "$SOLUTIONS" "$RUNS" > "$temp"
    chmod 0644 "$temp"
    mv -T -- "$temp" "$PROGRESS/$ID.tsv"
}

record_duration() {
    local now
    read_progress "$ID"
    [[ ! -f $META/finished ]] || return 0
    now=$(date +%s)
    SECONDS_SPENT=$((SECONDS_SPENT + now - $(<"$META/started")))
    save_progress
    touch "$META/finished"
}
