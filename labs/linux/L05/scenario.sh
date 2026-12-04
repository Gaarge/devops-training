TARGET="$PREFIX.service"
CONF="$WORK/conf/service.conf"
URL="http://127.0.0.1:$PORT/"

phase_setup() {
    require_free_port "$PORT"
    new_user "$PREFIX"
    mkdir "$WORK/conf"
    printf '%s\n' "$TOKEN" > "$CONF"
    chgrp "$PREFIX" "$WORK/conf" "$CONF"
    chmod 0750 "$WORK/conf"
    chmod 0640 "$CONF"
    install -m 0755 "$ROOT/lib/http.sh" "$WORK/devops-lab-response.sh"
    cat > "$WORK/devops-lab-http.sh" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
export LAB_BODY
LAB_BODY=\$(cat "$CONF")
exec "$WORK/devops-lab-response.sh"
SCRIPT
    chmod 0755 "$WORK/devops-lab-http.sh"
    http_unit "$TARGET" 127.0.0.1 "$PORT" "$TOKEN" "$PREFIX" ''
    start_http "$TARGET" "$URL" "$TOKEN"
}

phase_break() {
    if ((VARIANT == 1)); then chmod 0700 "$WORK/conf"; else chmod 0600 "$CONF"; fi
}


phase_check() {
    local pid file mode uid
    systemctl is-active --quiet "$TARGET"
    pid=$(systemctl show -p MainPID --value "$TARGET")
    uid=$(id -u "$PREFIX")
    [[ $uid != 0 ]]
    [[ $(ps -p "$pid" -o euid= | tr -d ' ') == "$uid" ]]
    for file in "$WORK/conf" "$CONF"; do
        mode=$(stat -Lc '%a' "$file")
        (( (8#$mode & 2) == 0 ))
    done
    runuser -u "$PREFIX" -- test -r "$CONF"
    http_body "$URL" "$TOKEN"
}
