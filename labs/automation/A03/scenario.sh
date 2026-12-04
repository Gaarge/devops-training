TARGET="$PREFIX.service"
UNIT="/etc/systemd/system/$TARGET"
URL="http://127.0.0.1:$PORT/"

inventory() {
    printf '[training]\nlocalhost ansible_connection=%s ansible_python_interpreter=/usr/bin/python3\n' "$1" \
        > "$WORK/inventory.ini"
}

play() {
    (cd "$WORK" && ANSIBLE_CONFIG="$WORK/ansible.cfg" ANSIBLE_NOCOLOR=1 \
        ansible-playbook -i inventory.ini playbook.yaml "$@")
}

phase_setup() {
    require_free_port "$PORT"
    ! unit_exists "$TARGET" || die "Учебное имя уже используется: $TARGET"
    ! [[ -e $UNIT.d || -L $UNIT.d ]] || die "Существует каталог $UNIT.d"
    register unit "$TARGET"
    new_user "$PREFIX"
    install -m 0755 "$ROOT/lib/http.sh" "$WORK/devops-lab-response.sh"
    cat > "$WORK/devops-lab-read.sh" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
export LAB_BODY
LAB_BODY=\$(cat "$WORK/managed/index.txt")
exec "$WORK/devops-lab-response.sh"
SCRIPT
    chmod 0755 "$WORK/devops-lab-read.sh"
    cat > "$WORK/ansible.cfg" <<CONFIG
[defaults]
retry_files_enabled = False
local_tmp = $META/ansible-local
remote_tmp = $META/ansible-remote
CONFIG
    cat > "$WORK/playbook.yaml" <<PLAY
- name: Configure the training service
  hosts: training
  gather_facts: false
  tasks:
    - name: Create the application data directory
      ansible.builtin.file:
        path: $WORK/managed
        state: directory
        owner: root
        group: $PREFIX
        mode: '0750'

    - name: Install the response body
      ansible.builtin.copy:
        dest: $WORK/managed/index.txt
        content: "$TOKEN"
        owner: root
        group: $PREFIX
        mode: '0640'

    - name: Install the systemd unit
      ansible.builtin.copy:
        dest: $UNIT
        mode: '0644'
        content: |
          [Unit]
          Description=$TARGET

          [Service]
          Type=exec
          User=$PREFIX
          ExecStart=/usr/bin/socat TCP4-LISTEN:$PORT,bind=127.0.0.1,reuseaddr,fork,max-children=12 EXEC:$WORK/devops-lab-read.sh
          TimeoutStopSec=3s
      notify: Reload and restart the training unit

    - name: Apply pending unit changes
      ansible.builtin.meta: flush_handlers

    - name: Ensure the training unit is started
      ansible.builtin.systemd_service:
        name: $TARGET
        state: started

  handlers:
    - name: Reload and restart the training unit
      ansible.builtin.systemd_service:
        name: $TARGET
        daemon_reload: true
        state: restarted
PLAY
    inventory local
    play
    ready http_body "$URL" "$TOKEN"
}

phase_break() {
    systemctl stop "$TARGET"
    rm -- "$UNIT" "$WORK/managed/index.txt"
    rmdir -- "$WORK/managed"
    systemctl daemon-reload
    inventory "devops_lab_unavailable_$VARIANT"
}


phase_check() {
    local pid output
    systemctl is-active --quiet "$TARGET"
    pid=$(systemctl show -p MainPID --value "$TARGET")
    [[ $(ps -p "$pid" -o euid= | tr -d ' ') == "$(id -u "$PREFIX")" ]]
    http_body "$URL" "$TOKEN"
    output=$(play --check)
    grep -Eq '^localhost +:.*changed=0 +unreachable=0 +failed=0' <<< "$output"
}
