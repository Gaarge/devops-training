source "$ROOT/lib/network.sh"

ROUTER="$PREFIX-router"
ROUTER_LEFT="10.217.$OCTET.1"
ROUTER_RIGHT="10.218.$OCTET.1"
SERVER_IP="10.218.$OCTET.2"
TABLE=218
CLIENT_NET="10.217.$OCTET.0/24"
SERVER_NET="10.218.$OCTET.0/24"

client_route() {
    ip -n "$CLIENT" route "$1" "$SERVER_NET" via "$ROUTER_LEFT" dev "$CLIENT_DEV" onlink table "$TABLE"
}

phase_setup() {
    netns_new "$CLIENT"
    netns_new "$ROUTER"
    netns_new "$SERVER"
    veth_pair "$CLIENT" "$CLIENT_DEV" "$CLIENT_IP/24" "$ROUTER" devops-lab-rc "$ROUTER_LEFT/24"
    veth_pair "$ROUTER" devops-lab-rs "$ROUTER_RIGHT/24" "$SERVER" "$SERVER_DEV" "$SERVER_IP/24"
    ns "$ROUTER" sysctl -qw net.ipv4.ip_forward=1
    ip -n "$CLIENT" rule add pref 1210 to "$SERVER_NET" lookup "$TABLE"
    ip -n "$SERVER" rule add pref 1210 to "$CLIENT_NET" lookup "$TABLE"
    client_route add
    ip -n "$SERVER" route add "$CLIENT_NET" via "$ROUTER_RIGHT" dev "$SERVER_DEV" onlink table "$TABLE"
    install_http
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
}

phase_break() {
    client_route del
}


phase_check() {
    local route
    route=$(ip -n "$CLIENT" route get "$SERVER_IP")
    [[ $route == *"via $ROUTER_LEFT dev $CLIENT_DEV "* ]]
    route=$(ip -n "$SERVER" route get "$CLIENT_IP")
    [[ $route == *"via $ROUTER_RIGHT dev $SERVER_DEV "* ]]
    ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"
}
