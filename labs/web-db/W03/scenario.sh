source "$ROOT/lib/nginx.sh"

TRUST="$WORK/client/ca.pem"
DOMAIN=app.lab.test
TLS_URL="https://$DOMAIN:$PORT/"

tls_request() {
    http "$TLS_URL" --resolve "$DOMAIN:$PORT:127.0.0.1" --cacert "$TRUST" --capath "$META/empty"
}

tls_body() {
    local body
    body=$(tls_request) && [[ $body == "$TOKEN" ]]
}

phase_setup() {
    nginx_begin 8443
    mkdir "$WORK/pki" "$WORK/client" "$META/empty"
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 -sha256 \
        -subj "/CN=$TOKEN training CA" -keyout "$META/ca.key" -out "$WORK/lab-ca.crt"
    openssl req -new -newkey rsa:2048 -nodes -sha256 -subj "/CN=$DOMAIN" \
        -keyout "$WORK/pki/server.key" -out "$META/server.csr"
    cat > "$META/server.ext" <<CONFIG
subjectAltName=DNS:$DOMAIN
extendedKeyUsage=serverAuth
basicConstraints=CA:FALSE
CONFIG
    openssl x509 -req -in "$META/server.csr" -CA "$WORK/lab-ca.crt" -CAkey "$META/ca.key" \
        -CAserial "$META/ca.srl" -CAcreateserial -days 365 -sha256 -extfile "$META/server.ext" -out "$WORK/pki/server.crt"
    rm -- "$META/ca.key" "$META/server.csr"
    cat >> "$WORK/compose.yaml" <<'COMPOSE'
      - ./pki:/etc/nginx/pki:ro
COMPOSE
    cat > "$WORK/conf.d/site.conf" <<CONFIG
server {
    listen 8443 ssl;
    server_name $DOMAIN;
    ssl_certificate /etc/nginx/pki/server.crt;
    ssl_certificate_key /etc/nginx/pki/server.key;
    location / { return 200 '$TOKEN'; }
}
CONFIG
    cp -- "$WORK/lab-ca.crt" "$TRUST"
    nginx_start
    ready tls_body
}

phase_break() {
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 -sha256 -subj "/CN=$TOKEN unrelated CA" \
        -keyout "$META/unrelated.key" -out "$TRUST"
    rm -- "$META/unrelated.key"
}


phase_check() {
    openssl verify -CAfile "$WORK/lab-ca.crt" -verify_hostname "$DOMAIN" "$WORK/pki/server.crt"
    local trusted
    trusted=$(http "$TLS_URL" --resolve "$DOMAIN:$PORT:127.0.0.1" --cacert "$WORK/lab-ca.crt" --capath "$META/empty")
    [[ $trusted == "$TOKEN" ]]
    tls_body
}
