#!/usr/bin/env bash
set -euo pipefail

IFS= read -r -t 3 request
[[ $request == 'GET '* ]] || exit 1
while IFS= read -r -t 3 header; do
    [[ $header != $'\r' && -n $header ]] || break
done
printf 'HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "${#LAB_BODY}" "$LAB_BODY"
