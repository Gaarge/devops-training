CRON="/etc/cron.d/$PREFIX"
RESULT="$WORK/result.txt"

write_cron() {
    cat > "$CRON" <<CRONTAB
SHELL=/bin/bash
PATH=$1
* * * * * root $2
CRONTAB
    chmod 0644 "$CRON"
}

phase_setup() {
    systemctl is-active --quiet cron.service
    [[ ! -e $CRON && ! -L $CRON ]] || die "Учебное имя уже используется: $CRON"
    mkdir "$WORK/bin"
    cat > "$WORK/bin/devops-lab-collect" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
temp=\$(mktemp "$WORK/.result.XXXXXX")
printf '%s\n' '$TOKEN' > "\$temp"
chmod 0644 "\$temp"
mv -- "\$temp" "$RESULT"
SCRIPT
    chmod 0755 "$WORK/bin/devops-lab-collect"
    register cron "$PREFIX"
    write_cron "$WORK/bin:/usr/bin:/bin" devops-lab-collect
}

phase_break() {
    if ((VARIANT == 1)); then
        write_cron '/usr/bin:/bin' './bin/devops-lab-collect'
    else
        write_cron '/usr/bin:/bin' devops-lab-collect
    fi
    rm -f -- "$RESULT"
}


phase_check() {
    local marker attempt
    marker=$(mktemp "$META/cron.XXXXXX")
    for ((attempt=0; attempt<38; attempt++)); do
        if [[ $RESULT -nt $marker && $(<"$RESULT") == "$TOKEN" ]]; then
            rm -- "$marker"
            return 0
        fi
        sleep 2
    done
    rm -- "$marker"
    return 1
}
