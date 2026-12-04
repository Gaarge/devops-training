#!/usr/bin/env bash

register() {
    printf '%s\t%s\n' "$1" "$2" >> "$META/resources"
}

assert_registered() {
    [[ -f $META/resources ]] && grep -Fxq -- "$1"$'\t'"$2" "$META/resources"
}

unit_exists() {
    local unit=$1
    [[ -e /etc/systemd/system/$unit || -L /etc/systemd/system/$unit ]] ||
        [[ $(systemctl show -p LoadState --value "$unit") != not-found ]]
}

unit_install() {
    local unit=$1 path="/etc/systemd/system/$1"
    if ! assert_registered unit "$unit"; then
        ! unit_exists "$unit" || die "Учебное имя уже занято: $unit"
        ! [[ -e $path.d || -L $path.d ]] || die "Каталог уже существует: $path.d"
        register unit "$unit"
    fi
    cat > "$path"
    chmod 0644 "$path"
    systemctl daemon-reload
}

http_unit() {
    local unit=$1 address=$2 port=$3 body=$4 user=$5 namespace=$6
    local netns_prefix=
    [[ -z $namespace ]] || netns_prefix="/usr/bin/ip netns exec $namespace "
    unit_install "$unit" <<UNIT
[Unit]
Description=$unit

[Service]
Type=exec
User=$user
Environment=LAB_BODY=$body
ExecStart=${netns_prefix}/usr/bin/socat TCP4-LISTEN:$port,bind=$address,reuseaddr,fork,max-children=12 EXEC:$WORK/devops-lab-http.sh
TimeoutStopSec=3s
UNIT
}

install_http() {
    install -m 0755 "$ROOT/lib/http.sh" "$WORK/devops-lab-http.sh"
}

http() {
    local address=$1
    shift
    curl -fsS --noproxy '*' --connect-timeout 2 --max-time 4 "$@" "$address"
}

http_body() {
    local result
    result=$(http "$1") && [[ $result == "$2" ]]
}

ready() {
    local attempt
    for ((attempt=0; attempt<20; attempt++)); do
        if "$@" >/dev/null 2>&1; then return 0; fi
        sleep 0.5
    done
    return 1
}

start_http() {
    local unit=$1 address=$2 expected=$3
    systemctl start "$unit"
    ready http_body "$address" "$expected"
}

require_free_port() {
    local port=$1 sockets
    sockets=$(ss -H -ltn "sport = :$port")
    [[ -z $sockets ]] || die "TCP-порт $port уже занят."
}

new_user() {
    local user=$1
    if getent passwd "$user" >/dev/null || getent group "$user" >/dev/null; then
        die "Учебная учётная запись уже существует: $user"
    fi
    register user "$user"
    useradd --system --user-group --no-create-home --shell /usr/sbin/nologin "$user"
}

loop_mount() {
    local size=$1
    LOOP_FILE="$WORK/devops-lab-disk.img"
    MOUNT="$WORK/disk"
    register loop "$LOOP_FILE"
    mkdir "$MOUNT"
    truncate -s "$size" "$LOOP_FILE"
    mkfs.ext4 -q -m 0 -F "$LOOP_FILE"
    mount -o loop,nodev,nosuid,noexec "$LOOP_FILE" "$MOUNT"
}

loop_devices() {
    losetup --list --noheadings --output NAME --associated "$1"
}

loop_is_mounted() {
    local source devices
    source=$(findmnt -rn -o SOURCE --mountpoint "$WORK/disk") || return 1
    devices=$(loop_devices "$1") || return 2
    grep -Fxq "$source" <<< "$devices"
}

free_percent() {
    local size available
    read -r size available < <(df -B1 --output=size,avail "$1" | tail -n 1)
    printf '%s\n' "$((100 * available / size))"
}

ns() {
    ip netns exec "$@"
}

netns_new() {
    local name=$1
    [[ ! -e /run/netns/$name ]] || die "Сетевое пространство уже существует: $name"
    register netns "$name"
    ip netns add "$name"
    ip -n "$name" link set lo up
}

veth_pair() {
    local left=$1 leftdev=$2 leftip=$3 right=$4 rightdev=$5 rightip=$6
    ip link add name "$leftdev" netns "$left" type veth peer name "$rightdev" netns "$right"
    ip -n "$left" address add "$leftip" dev "$leftdev"
    ip -n "$right" address add "$rightip" dev "$rightdev"
    ip -n "$left" link set "$leftdev" up
    ip -n "$right" link set "$rightdev" up
}

compose() {
    docker compose --env-file "$WORK/.env" -p "$PREFIX" -f "$WORK/compose.yaml" "$@"
}

docker_objects() {
    local kind=$1 label
    for label in "com.docker.compose.project=$PREFIX" "devops-lab.project=$PREFIX"; do
        case $kind in
            container) docker ps -aq --filter "label=$label" || return 2 ;;
            network) docker network ls -q --filter "label=$label" || return 2 ;;
            volume) docker volume ls -q --filter "label=$label" || return 2 ;;
        esac
    done
}

docker_begin() {
    local port kind objects
    for port in "$@"; do require_free_port "$port"; done
    for kind in container network volume; do
        objects=$(docker_objects "$kind")
        [[ -z $objects ]] || die "Найдены ранее созданные Docker-ресурсы проекта $PREFIX."
    done
    register docker "$PREFIX"
    printf 'LAB_PORT=%s\n' "$PORT" > "$WORK/.env"
}

own_image() {
    if docker image inspect "$1" >/dev/null 2>&1; then
        die "Учебное имя образа уже занято: $1"
    fi
    register image "$1"
}

build_local() {
    docker image inspect "$NGINX_IMAGE" >/dev/null
    DOCKER_BUILDKIT=0 docker build --pull=false --network=none --force-rm -t "$1" "$WORK"
}

kind_cli() {
    KIND_EXPERIMENTAL_DOCKER_NETWORK="$PREFIX" "$VM_ROOT/bin/kind" "$@"
}

kube() {
    "$VM_ROOT/bin/kubectl" --kubeconfig "$WORK/devops-lab.kubeconfig" -n "$PREFIX" "$@"
}

kind_begin() {
    local clusters save_help
    local -a save_options=()
    clusters=$(kind_cli get clusters)
    ! grep -Fxq "$PREFIX" <<< "$clusters" || die "Кластер уже существует: $PREFIX"
    if docker network inspect "$PREFIX" >/dev/null 2>&1; then die "Сеть уже существует: $PREFIX"; fi
    docker image inspect "$KIND_IMAGE" "$@" >/dev/null
    register kind "$PREFIX"
    register kind-network "$PREFIX"
    cat > "$META/kind.yaml" <<CONFIG
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: $PREFIX
networking:
  apiServerAddress: "127.0.0.1"
nodes:
- role: control-plane
CONFIG
    kind_cli create cluster --config "$META/kind.yaml" --image "$KIND_IMAGE" \
        --kubeconfig "$WORK/devops-lab.kubeconfig" --wait 240s
    chmod 0600 "$WORK/devops-lab.kubeconfig"
    save_help=$(docker image save --help)
    if [[ $save_help == *--platform* ]]; then
        # A multi-platform index in Docker's containerd store can reference
        # layers for platforms that are absent from this VM.
        save_options=(--platform "linux/$(dpkg --print-architecture)")
    fi
    docker image save "${save_options[@]}" --output "$META/images.tar" "$@"
    kind_cli load image-archive "$META/images.tar" --name "$PREFIX"
    rm -- "$META/images.tar"
    kube create namespace "$PREFIX"
}

cleanup_docker() {
    local kind ids item
    for kind in container network volume; do
        ids=$(docker_objects "$kind" | sort -u) || return 1
        for item in $ids; do
            case $kind in
                container) docker rm -fv "$item" >/dev/null || return 1 ;;
                network) docker network rm "$item" >/dev/null || return 1 ;;
                volume) docker volume rm "$item" >/dev/null || return 1 ;;
            esac
        done
    done
}

cleanup_resources() {
    local kind name devices device state failed=0
    [[ -f $META/resources ]] || return 0
    while IFS=$'\t' read -r kind name; do
        [[ $kind == unit ]] || continue
        state=$(systemctl show -p ActiveState --value "$name" 2>/dev/null) || state=
        if [[ -n $state && $state != inactive && $state != failed ]]; then
            systemctl stop "$name" || { failed=1; continue; }
        fi
        systemctl reset-failed "$name" 2>/dev/null || true
        if path_has_mount "/etc/systemd/system/$name.d"; then
            failed=1
            continue
        fi
        rm -f -- "/etc/systemd/system/$name" || failed=1
        rm -rf --one-file-system -- "/etc/systemd/system/$name.d" || failed=1
    done < "$META/resources"
    if grep -q '^unit' "$META/resources"; then systemctl daemon-reload || failed=1; fi
    if assert_registered cron "$PREFIX"; then rm -f -- "/etc/cron.d/$PREFIX" || failed=1; fi
    ((failed == 0)) || return 1

    while IFS=$'\t' read -r kind name; do
        case $kind in
            netns)
                if [[ -e /run/netns/$name ]]; then
                    if [[ -n $(ip netns pids "$name") ]]; then
                        printf 'В namespace %s ещё работают процессы. Завершите свои сеансы и повторите stop.\n' "$name" >&2
                        failed=1
                    else
                        ip netns del "$name" || failed=1
                    fi
                fi
                ;;
            user)
                if getent passwd "$name" >/dev/null; then userdel "$name" || failed=1; fi
                if getent group "$name" >/dev/null; then groupdel "$name" || failed=1; fi
                ;;
            loop)
                if findmnt --mountpoint "$WORK/disk" >/dev/null; then
                    if ! loop_is_mounted "$name" || ! umount -- "$WORK/disk"; then
                        failed=1
                        continue
                    fi
                fi
                devices=$(loop_devices "$name") || { failed=1; continue; }
                for device in $devices; do losetup -d "$device" || failed=1; done
                ;;
            docker) cleanup_docker || failed=1 ;;
            kind)
                kind_cli delete cluster --name "$name" --kubeconfig "$WORK/devops-lab.kubeconfig" || failed=1
                ;;
            kind-network)
                if docker network inspect "$name" >/dev/null 2>&1; then
                    docker network rm "$name" || failed=1
                fi
                ;;
        esac
    done < "$META/resources"
    ((failed == 0)) || return 1

    while IFS=$'\t' read -r kind name; do
        [[ $kind == image ]] || continue
        if docker image inspect "$name" >/dev/null 2>&1; then docker image rm "$name" || return 1; fi
    done < "$META/resources"
}
