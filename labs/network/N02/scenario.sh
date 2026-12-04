source "$ROOT/lib/network.sh"
DNS="$PREFIX-dns.service"
HOSTNAME_LAB=app.lab.test
WRONG_IP="10.217.$OCTET.$((99 + VARIANT))"
CONFIG="$WORK/dnsmasq.conf"

write_dns() {
    cat > "$CONFIG" <<CONFIG
no-resolv
no-hosts
no-daemon
bind-interfaces
listen-address=$SERVER_IP
port=$AUX_PORT
host-record=$HOSTNAME_LAB,$1
CONFIG
}

query() {
    ns "$CLIENT" dig @"$SERVER_IP" -p "$AUX_PORT" +time=1 +tries=1 +short "$HOSTNAME_LAB" A
}

dns_ready() {
    [[ $(query) == "$1" ]]
}

phase_setup() {
    pair_begin
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
    write_dns "$SERVER_IP"
    unit_install "$DNS" <<UNIT
[Unit]
Description=$DNS

[Service]
Type=exec
ExecStart=/usr/bin/ip netns exec $SERVER /usr/sbin/dnsmasq --conf-file=$CONFIG
TimeoutStopSec=3s
UNIT
    systemctl start "$DNS"
    ready dns_ready "$SERVER_IP"
}

phase_break() {
    write_dns "$WRONG_IP"
    systemctl restart "$DNS"
    ready dns_ready "$WRONG_IP"
}


phase_check() {
    local address
    address=$(query)
    [[ $address == "$SERVER_IP" ]]
    ns_body "$CLIENT" "http://$HOSTNAME_LAB:$PORT/" "$TOKEN" \
        --resolve "$HOSTNAME_LAB:$PORT:$address"
}
