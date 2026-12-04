#!/usr/bin/env bash

APP="$PREFIX-web"
PROBE="$PREFIX-probe"

probe_pod() {
    kube run "$PROBE" --image="$BUSYBOX_IMAGE" --image-pull-policy=Never --restart=Never \
        --command -- /bin/sh -c 'exec sleep 86400'
    kube wait --for=condition=Ready "pod/$PROBE" --timeout=60s
}

probe_get() {
    kube exec "$PROBE" -- wget -T 3 -qO- "$1"
}

probe_body() {
    local actual
    actual=$(probe_get "$1") && [[ $actual == "$2" ]]
}

web_deployment() {
    local command=
    if [[ $1 == faulty ]]; then command="command: [\"/bin/sh\", \"-c\", \"exit $((42 + VARIANT))\"]"; fi
    cat > "$WORK/deployment.yaml" <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $APP
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app: $TOKEN
  template:
    metadata:
      labels:
        app: $TOKEN
    spec:
      containers:
        - name: web
          image: $NGINX_IMAGE
          imagePullPolicy: Never
          $command
          ports:
            - name: http
              containerPort: 80
          readinessProbe:
            httpGet:
              path: /
              port: http
            periodSeconds: 2
          volumeMounts:
            - name: site
              mountPath: /usr/share/nginx/html
              readOnly: true
      volumes:
        - name: site
          configMap:
            name: $PREFIX-site
YAML
    kube apply -f "$WORK/deployment.yaml"
}

kube_web_begin() {
    kind_begin "$NGINX_IMAGE" "$BUSYBOX_IMAGE"
    probe_pod
    kube create configmap "$PREFIX-site" --from-literal="index.html=$TOKEN"
    web_deployment healthy
    kube rollout status "deployment/$APP" --timeout=60s
}

web_pods() {
    kube get pods -l "app=$TOKEN" -o json
}

ready_web_pod() {
    web_pods | jq -cer '
        [.items[]
         | select(.metadata.deletionTimestamp == null)
         | select(any(.status.conditions[]?; .type == "Ready" and .status == "True"))]
        | select(length == 1) | .[0]
    '
}

wait_kube() {
    local attempt
    for ((attempt=0; attempt<38; attempt++)); do
        if "$@" >/dev/null 2>&1; then return 0; fi
        sleep 1
    done
    return 1
}
