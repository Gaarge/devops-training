#!/usr/bin/env bash
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$ROOT/lib/guard.sh"
source "$ROOT/lib/dependencies.sh"

require_ubuntu_vm
require_root
architecture=$(dpkg --print-architecture)
case $architecture in
    amd64|arm64) ;;
    *) die "Архитектура не поддерживается: $architecture" ;;
esac
printf 'Пакеты Ubuntu: %s\n' "${PACKAGES[*]}"
printf 'Официальные бинарники: kind %s, kubectl %s\n' "$KIND_VERSION" "$KUBECTL_VERSION"
printf 'Образы: %s %s\n' "${IMAGES[*]:0:${#IMAGES[@]}-1}" "$KIND_SOURCE"
printf 'Рекомендуется от 12 ГиБ свободного места для установки и стендов.\n'
confirm 'Подтвердите, что это выделенная учебная ВМ и разрешена загрузка зависимостей.' DEDICATED-UBUNTU-VM || die 'Установка отменена.'
install -d -m 0755 "$VM_ROOT"
acquire_lock
[[ ! -e $VM_ROOT/active && ! -e $VM_ROOT/exam ]] || die 'Сначала остановите учебный стенд через sudo ./lab stop.'
local_docker
apt-get update
DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l apt-get install -y --no-install-recommends "${PACKAGES[@]}"
systemctl start docker.service cron.service

install -d -m 0755 "$VM_ROOT" "$VM_ROOT/bin" "$VM_ROOT/runtime"
download_dir=$(mktemp -d)
trap 'rm -rf -- "$download_dir"' EXIT
cd "$download_dir"
curl --fail --silent --show-error --location --retry 3 \
    "https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/kind-linux-$architecture" -o kind
curl --fail --silent --show-error --location --retry 3 \
    "https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/kind-linux-$architecture.sha256sum" -o kind.sha256
read -r digest _ < kind.sha256
printf '%s  kind\n' "$digest" | sha256sum --check
curl --fail --silent --show-error --location --retry 3 \
    "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$architecture/kubectl" -o kubectl
curl --fail --silent --show-error --location --retry 3 \
    "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$architecture/kubectl.sha256" -o kubectl.sha256
printf '%s  kubectl\n' "$(cat kubectl.sha256)" | sha256sum --check
install -m 0755 kind kubectl "$VM_ROOT/bin/"

for image in "${IMAGES[@]}"; do
    docker image inspect "$image" >/dev/null 2>&1 && continue
    if [[ $image == "$KIND_IMAGE" ]]; then
        docker pull "$KIND_SOURCE"
        docker image tag "$KIND_SOURCE" "$KIND_IMAGE"
    else
        docker pull "$image"
    fi
done
install -m 0644 /etc/machine-id "$VM_STAMP"
printf 'Установка завершена. Проверьте среду командой sudo ./lab doctor.\n'
