#!/usr/bin/env bash

PACKAGES=(
    ansible-core ca-certificates cron curl dnsmasq-base dnsutils docker.io
    docker-compose-v2 e2fsprogs git iproute2 iputils-ping jq lsof
    netcat-openbsd nftables openssl postgresql-client-16 procps socat tcpdump util-linux
)
COMMANDS=(
    ansible-playbook cron curl dig dnsmasq docker findmnt flock git ip jq
    losetup lsof mkfs.ext4 nc nft openssl pg_restore psql socat ss systemctl
    tcpdump timeout
)
KIND_VERSION=v0.27.0
KUBECTL_VERSION=v1.32.2
KIND_SOURCE=kindest/node:v1.32.2@sha256:f226345927d7e348497136874b6d207e0b32cc52154ad8323129352923a3142f
KIND_IMAGE=devops-lab-kind-node:v1.32.2
NGINX_IMAGE=nginx:1.28-alpine
POSTGRES_IMAGE=postgres:16-alpine
BUSYBOX_IMAGE=busybox:1.37.0
PROMETHEUS_IMAGE=prom/prometheus:v3.3.1
EXPORTER_IMAGE=prom/node-exporter:v1.9.1
IMAGES=("$NGINX_IMAGE" "$POSTGRES_IMAGE" "$BUSYBOX_IMAGE" "$PROMETHEUS_IMAGE" "$EXPORTER_IMAGE" "$KIND_IMAGE")
