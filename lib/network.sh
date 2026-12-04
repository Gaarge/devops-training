#!/usr/bin/env bash

CLIENT="$PREFIX-client"
SERVER="$PREFIX-server"
CLIENT_IP="10.217.$OCTET.2"
SERVER_IP="10.217.$OCTET.3"
SERVER_DEV=devops-lab-s
CLIENT_DEV=devops-lab-c
TARGET="$PREFIX.service"

pair_begin() {
    netns_new "$CLIENT"
    netns_new "$SERVER"
    veth_pair "$CLIENT" "$CLIENT_DEV" "$CLIENT_IP/24" "$SERVER" "$SERVER_DEV" "$SERVER_IP/24"
    install_http
}

ns_body() {
    local namespace=$1 url=$2 expected=$3 result
    shift 3
    result=$(ns "$namespace" curl -fsS --noproxy '*' --connect-timeout 2 --max-time 4 "$@" "$url") &&
        [[ $result == "$expected" ]]
}

network_http_start() {
    local unit=$1 address=$2 port=$3 body=$4
    http_unit "$unit" "$address" "$port" "$body" root "$SERVER"
    systemctl restart "$unit"
    ready ns_body "$SERVER" "http://$address:$port/" "$body"
}
