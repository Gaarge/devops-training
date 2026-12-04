MOUNT="$WORK/disk"

phase_setup() {
    loop_mount "$((160 + VARIANT * 32))M"
    mkdir "$MOUNT/archive" "$MOUNT/logs"
    printf 'Инвентаризация %s\n' "$TOKEN" > "$MOUNT/archive/inventory.txt"
    printf '%s\n' "$TOKEN,active" > "$MOUNT/archive/records.csv"
    (cd "$MOUNT" && sha256sum archive/inventory.txt archive/records.csv) > "$META/archive.sha256"
}

phase_break() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    local available blocks
    available=$(df -B1 --output=avail "$MOUNT" | tail -n 1)
    blocks=$((available / 1048576 * 9 / 30))
    for segment in 01 02 03; do
        dd if=/dev/zero of="$MOUNT/logs/devops-lab-archive-$segment.log" bs=1M count="$blocks" status=none
    done
}


phase_check() {
    loop_is_mounted "$WORK/devops-lab-disk.img"
    [[ $(free_percent "$MOUNT") -ge 40 ]]
    (cd "$MOUNT" && sha256sum --check "$META/archive.sha256")
}
