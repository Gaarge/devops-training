#!/usr/bin/env bash

phase_probe() {
    [[ -s $LOG && ! -e $REPORT ]]
    [[ $(wc -l < "$LOG") == "$LOG_ROWS" ]]
}

phase_repair() {
    local error_file="$META/errors.txt"
    local count top first last
    grep -E '^[^ ]+ [^ ]+ 5[0-9]{2} ' "$LOG" > "$error_file"
    count=$(wc -l < "$error_file")
    top=$(cut -d' ' -f2 "$error_file" | sort | uniq -c | sort -nr | sed -n '1{s/^ *[0-9]* //;p;}')
    first=$(head -n1 "$error_file" | cut -d' ' -f1)
    last=$(tail -n1 "$error_file" | cut -d' ' -f1)
    printf 'errors=%s\ntop_ip=%s\nfrom=%s\nto=%s\n' "$count" "$top" "$first" "$last" > "$REPORT"
}
