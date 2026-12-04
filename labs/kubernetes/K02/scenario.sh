source "$ROOT/lib/kubernetes.sh"

SERVICE="$PREFIX-http"
URL="http://$SERVICE:$PORT/"

service_apply() {
    cat > "$WORK/service.yaml" <<YAML
apiVersion: v1
kind: Service
metadata:
  name: $SERVICE
spec:
  selector:
    app: $1
  ports:
    - port: $PORT
      targetPort: http
YAML
    kube apply -f "$WORK/service.yaml"
}

endpoints() {
    kube get endpointslice -l "kubernetes.io/service-name=$SERVICE" -o json
}

no_endpoints() {
    endpoints | jq -e 'all(.items[].endpoints[]?; .conditions.ready != true)'
}

service_unavailable() {
    no_endpoints >/dev/null || return 1
    if probe_get "$URL" >/dev/null 2>&1; then return 1; fi
}

phase_setup() {
    kube_web_begin
    service_apply "$TOKEN"
    wait_kube probe_body "$URL" "$TOKEN"
}

phase_break() {
    service_apply "$PREFIX-unknown-v$VARIANT"
    wait_kube service_unavailable
}


phase_check() {
    local pod address
    pod=$(ready_web_pod)
    address=$(jq -er '.status.podIP' <<< "$pod")
    endpoints | jq -e --arg address "$address" '
        [.items[].endpoints[]? | select(.conditions.ready == true) | .addresses[]]
        | length > 0 and all(.[]; . == $address)
    '
    probe_body "$URL" "$TOKEN"
}
