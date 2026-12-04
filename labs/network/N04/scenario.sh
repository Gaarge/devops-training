source "$ROOT/lib/network.sh"
PRIVATE_A="$PREFIX-private-a.service"
PRIVATE_B="$PREFIX-private-b.service"
NFT_FILE="$WORK/nftables.conf"

firewall() {
    local allow=
    if [[ $1 == open ]]; then allow="tcp dport $PORT accept"; fi
    cat > "$NFT_FILE" <<RULES
flush table inet devops_lab
table inet devops_lab {
    chain input {
        type filter hook input priority filter; policy drop;
        iifname "lo" accept
        ct state established,related accept
        $allow
    }
}
RULES
    ns "$SERVER" nft -f "$NFT_FILE"
}

phase_setup() {
    pair_begin
    network_http_start "$TARGET" "$SERVER_IP" "$PORT" "$TOKEN"
    network_http_start "$PRIVATE_A" "$SERVER_IP" "$AUX_PORT" "$TOKEN-private"
    network_http_start "$PRIVATE_B" "$SERVER_IP" "$THIRD_PORT" "$TOKEN-private"
    ns "$SERVER" nft add table inet devops_lab
    firewall open
}

phase_break() {
    firewall closed
}


phase_check() {
    local protected
    ns_body "$CLIENT" "http://$SERVER_IP:$PORT/" "$TOKEN"
    for protected in "$AUX_PORT" "$THIRD_PORT"; do
        ns_body "$SERVER" "http://$SERVER_IP:$protected/" "$TOKEN-private" || return 1
        if ns "$CLIENT" nc -z -w 1 "$SERVER_IP" "$protected"; then return 1; fi
    done
}
