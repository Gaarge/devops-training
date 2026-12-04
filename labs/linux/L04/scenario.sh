MOUNT="$WORK/disk"
TARGET="$PREFIX.service"
HOLDER="$PREFIX-retention.service"
URL="http://127.0.0.1:$PORT/"

held_file() {
    local pid
    pid=$(systemctl show -p MainPID --value "$HOLDER")
    [[ $pid =~ ^[1-9][0-9]*$ ]] &&
        [[ $(readlink "/proc/$pid/fd/3") == "$MOUNT/devops-lab-transient.log (deleted)" ]]
}

phase_setup() {
    require_free_port "$PORT"
    loop_mount "$((160 + VARIANT * 32))M"
    printf '%s\n' "$TOKEN" > "$MOUNT/keep.txt"
    install_http
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" root ''
    start_http "$TARGET" "$URL" "$TOKEN"
    cat > "$WORK/devops-lab-hold.sh" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
exec 3< "$MOUNT/devops-lab-transient.log"
rm -- "$MOUNT/devops-lab-transient.log"
exec /usr/bin/sleep infinity
SCRIPT
    chmod 0755 "$WORK/devops-lab-hold.sh"
    unit_install "$HOLDER" <<UNIT
[Unit]
Description=$HOLDER

[Service]
Type=exec
ExecStart=$WORK/devops-lab-hold.sh
TimeoutStopSec=3s
UNIT
}

phase_break() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    dd if=/dev/zero of="$MOUNT/devops-lab-transient.log" bs=1M count="$((110 + VARIANT * 24))" status=none
    systemctl start "$HOLDER"
    ready held_file
}


phase_check() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    [[ $(free_percent "$MOUNT") -ge 80 ]]
    [[ $(<"$MOUNT/keep.txt") == "$TOKEN" ]]
    systemctl is-active --quiet "$TARGET"
    http_body "$URL" "$TOKEN"
}
