#!/usr/bin/env bash

phase_probe() {
    local status=0
    tls_request || status=$?
    [[ $status == 60 ]]
    openssl verify -CAfile "$WORK/lab-ca.crt" -verify_hostname "$DOMAIN" "$WORK/pki/server.crt"
}

phase_repair() {
    cp -- "$WORK/lab-ca.crt" "$TRUST"
}
