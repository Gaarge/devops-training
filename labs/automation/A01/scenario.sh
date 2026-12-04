BARE="$WORK/$PREFIX.git"
PRIMARY="$WORK/main"
SECONDARY="$WORK/feature"
CONF=service.conf
DEBUG=devops-lab-debug.conf
WORKERS=$((4 + VARIANT))
TIMEOUT=$((25 + VARIANT * 5))

local_git() {
    GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null git "$@"
}

primary() {
    local_git -C "$PRIMARY" "$@"
}

identity_config() {
    local_git -C "$1" config user.name 'DevOps Lab'
    local_git -C "$1" config user.email 'devops-lab@lab.test'
    local_git -C "$1" config commit.gpgsign false
}

resolve_merge() {
    printf 'workers=%s timeout=%s\n' "$WORKERS" "$TIMEOUT" > "$PRIMARY/$CONF"
    primary add "$CONF"
    primary -c core.editor=true commit --no-edit
}

make_conflict() {
    if primary merge --no-ff --no-edit origin/feature; then return 1; fi
    [[ -n $(primary ls-files --unmerged -- "$CONF") ]]
}

phase_setup() {
    unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
    local_git init --bare -b main "$BARE"
    local_git clone "$BARE" "$PRIMARY"
    identity_config "$PRIMARY"
    printf 'workers=2 timeout=10\n' > "$PRIMARY/$CONF"
    primary add "$CONF"
    primary commit -m 'Initial configuration'
    primary push origin main

    local_git clone "$BARE" "$SECONDARY"
    identity_config "$SECONDARY"
    local_git -C "$SECONDARY" switch -c feature
    printf 'workers=2 timeout=%s\n' "$TIMEOUT" > "$SECONDARY/$CONF"
    local_git -C "$SECONDARY" commit -am 'Raise request timeout'
    local_git -C "$SECONDARY" push origin feature
    primary fetch origin feature
    primary rev-parse origin/feature > "$META/feature"

    printf 'workers=%s timeout=10\n' "$WORKERS" > "$PRIMARY/$CONF"
    primary commit -am 'Increase number of workers'
    primary rev-parse HEAD > "$META/main"
    printf 'debug=true\n' > "$PRIMARY/$DEBUG"
    primary add "$DEBUG"
    primary commit -m 'Enable temporary verbose debugging'
    primary rev-parse HEAD > "$META/bad"

    primary revert --no-edit "$(<"$META/bad")"
    make_conflict
    resolve_merge
}

phase_break() {
    primary reset --hard "$(<"$META/bad")"
    make_conflict
}


phase_check() {
    local key actual
    [[ $(primary symbolic-ref --short HEAD) == main ]]
    [[ -z $(primary ls-files --unmerged) ]]
    for key in main feature bad; do
        primary merge-base --is-ancestor "$(<"$META/$key")" HEAD || return 1
    done
    actual=$(primary show "HEAD:$CONF")
    [[ $actual == "workers=$WORKERS timeout=$TIMEOUT" ||
       $actual == "timeout=$TIMEOUT workers=$WORKERS" ]]
    [[ $(<"$PRIMARY/$CONF") == "$actual" && ! -e $PRIMARY/$DEBUG ]]
    if primary cat-file -e "HEAD:$DEBUG" 2>/dev/null; then return 1; fi
}
