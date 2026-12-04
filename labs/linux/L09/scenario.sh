LOG="$WORK/access.log"
REPORT="$WORK/report.txt"
REFERENCE="$META/report.txt"
LOG_ROWS=24000
FIRST=$((4300 + VARIANT * 1800))
LAST=$((FIRST + 890 + VARIANT * 29))
TOP="192.0.2.$((80 + VARIANT))"

timestamp() {
    local second=$1
    printf -v time '2026-01-0%dT%02d:%02d:%02dZ' "$((VARIANT+1))" \
        "$((second / 3600))" "$((second / 60 % 60))" "$((second % 60))"
}

phase_setup() {
    local row time ip status count=0 first= last=
    for ((row=0; row<LOG_ROWS; row++)); do
        timestamp "$row"
        ip="198.51.100.$((1 + row % 58))"
        status=200
        if ((row % 13 == 0)); then status=404; fi
        if ((row >= FIRST && row <= LAST && (row % 5 == 0 || row == FIRST || row == LAST))); then
            status=$((500 + row % 4))
            if ((row % 3 != 0)); then ip=$TOP; fi
            if [[ -z $first ]]; then first=$time; fi
            last=$time
            ((count += 1))
        fi
        printf '%s %s %s GET /api/items\n' "$time" "$ip" "$status"
    done > "$LOG"
    sha256sum "$LOG" > "$META/log.sha256"
    printf 'errors=%s\ntop_ip=%s\nfrom=%s\nto=%s\n' "$count" "$TOP" "$first" "$last" > "$REFERENCE"
    cp -- "$REFERENCE" "$REPORT"
}

phase_break() {
    rm -- "$REPORT"
}


phase_check() {
    local key value
    local -A answers=()
    [[ -f $REPORT ]]
    sha256sum --status --check "$META/log.sha256"
    while IFS='=' read -r key value || [[ -n $key || -n $value ]]; do
        case $key in errors|top_ip|from|to) ;; *) return 1 ;; esac
        [[ ! -v 'answers[$key]' && -n $value ]] || return 1
        answers[$key]=$value
    done < "$REPORT"
    [[ ${#answers[@]} == 4 ]]
    while IFS='=' read -r key value; do
        [[ ${answers[$key]:-} == "$value" ]] || return 1
    done < "$REFERENCE"
}
