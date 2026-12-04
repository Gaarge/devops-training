#!/usr/bin/env bash
set -Eeuo pipefail

WORK=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
[[ $WORK == /var/lib/devops-lab/runtime/devops-lab-a02 ]] || exit 2
source "$WORK/.lab/guard.sh"
require_vm
require_root
if [[ ! -e /proc/$$/fd/9 || ! /proc/$$/fd/9 -ef $VM_LOCK ]]; then acquire_lock; fi
local_docker

source "$WORK/.lab/pipeline.conf"
CONTAINER="$PREFIX-web"
LABEL="devops-lab.project=$PREFIX"
ARTIFACT="$WORK/artifacts/image.env"
STATE="$WORK/.lab"
URL="http://127.0.0.1:$PORT/"

validate() {
    [[ -s $WORK/Dockerfile && -s $WORK/index.template.html && -s $WORK/.gitlab-ci.yml ]]
    grep -Fq '@RELEASE@' "$WORK/index.template.html"
}

build() {
    local release=$1
    docker image inspect "$BASE_IMAGE" >/dev/null
    sed "s/@RELEASE@/$release/g" "$WORK/index.template.html" > "$WORK/.build/index.html"
    DOCKER_BUILDKIT=0 docker build --pull=false --network=none --force-rm --tag "$PREFIX:$release" "$WORK"
    printf 'IMAGE_TAG=%s\n' "$release" > "$ARTIFACT"
}

current_release() {
    local label
    label=$(docker inspect --format '{{index .Config.Labels "devops-lab.project"}}' "$CONTAINER" 2>/dev/null) || return 1
    [[ $label == "$PREFIX" ]] || return 2
    docker inspect --format '{{index .Config.Labels "devops-lab.release"}}' "$CONTAINER"
}

serve() {
    local release=$1 status=0
    [[ $release == "$OLD" || $release == "$NEW" ]] || return 1
    docker image inspect "$PREFIX:$release" >/dev/null || return 1
    current_release >/dev/null || status=$?
    case $status in
        0) docker rm -f "$CONTAINER" >/dev/null || return 1 ;;
        1) ;;
        *) die 'Имя контейнера занято ресурсом другого проекта.' ;;
    esac
    docker run --detach --pull=never --name "$CONTAINER" --label "$LABEL" \
        --label "devops-lab.release=$release" --publish "127.0.0.1:$PORT:80" "$PREFIX:$release"
}

deploy() {
    local key release previous= status=0
    key=$(sed -n 's/^ARTIFACT_KEY=//p' "$WORK/deploy.env")
    [[ $key =~ ^[A-Z_][A-Z_0-9]*$ ]] || die 'Ошибка параметра ARTIFACT_KEY.'
    release=$(sed -n "s/^$key=//p" "$ARTIFACT")
    [[ -n $release ]] || die "Артефакт сборки не содержит $key."
    previous=$(current_release) || status=$?
    if ((status == 0)) && [[ $previous != "$release" ]]; then
        printf '%s\n' "$previous" > "$STATE/previous"
    fi
    serve "$release"
}

smoke() {
    local expected=$1 attempt body
    for ((attempt=0; attempt<12; attempt++)); do
        if body=$(curl -fsS --noproxy '*' --max-time 2 "$URL" 2>/dev/null) &&
            [[ $body == "$TOKEN-$expected" ]]; then return 0; fi
        sleep 0.5
    done
    return 1
}

rollback() {
    [[ -s $STATE/previous ]] || die 'Предыдущая версия отсутствует.'
    local release
    release=$(<"$STATE/previous")
    serve "$release" && smoke "$release"
}

case ${1:-} in
    validate) validate ;;
    build) build "$NEW" ;;
    deploy) deploy ;;
    smoke-test) smoke "$NEW" ;;
    rollback) rollback ;;
    run)
        : > "$STATE/stages"
        for stage in validate build deploy smoke-test; do
            printf '%s\n' "$stage"
            if bash "$0" "$stage"; then
                printf '%s %s\n' "$stage" "$NEW" >> "$STATE/stages"
            else
                if [[ $stage == deploy || $stage == smoke-test ]] &&
                    [[ -s $STATE/previous ]] &&
                    [[ $(current_release || true) != "$(<"$STATE/previous")" ]]; then
                    bash "$0" rollback
                fi
                exit 1
            fi
        done
        ;;
    *) die 'Использование: bash pipeline.sh run|rollback|validate|build|deploy|smoke-test' ;;
esac
