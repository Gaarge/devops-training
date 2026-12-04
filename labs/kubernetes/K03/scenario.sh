source "$ROOT/lib/kubernetes.sh"

PROM="$PREFIX-prometheus"
EXPORTER="$PREFIX-exporter"
SCRAPE_PORT=9100
PROM_URL="http://$PROM:$PORT"
WRONG="$PREFIX-missing-v$VARIANT:$SCRAPE_PORT"
RIGHT="$EXPORTER:$SCRAPE_PORT"

apply_manifest() {
    local attempt output
    for attempt in 1 2 3; do
        if output=$(kube apply -f "$1" 2>&1); then
            printf '%s\n' "$output"
            return 0
        fi
        printf '%s\n' "$output" >&2
        [[ $output == *'etcdserver: request timed out'* && $attempt -lt 3 ]] || return 1
        sleep 2
    done
}

prom_config() {
    cat > "$WORK/prometheus.yml" <<YAML
global:
  scrape_interval: 2s
  scrape_timeout: 1s
scrape_configs:
  - job_name: $EXPORTER
    static_configs:
      - targets: ["$1"]
YAML
    kube create configmap "$PROM" --from-file="prometheus.yml=$WORK/prometheus.yml" \
        --dry-run=client -o yaml > "$META/prometheus-configmap.yaml"
    apply_manifest "$META/prometheus-configmap.yaml"
}

targets() {
    probe_get "$PROM_URL/api/v1/targets?state=active"
}

target_state() {
    local endpoint=$1 health=$2 raw
    raw=$(targets) || return 1
    jq -e --arg job "$EXPORTER" --arg endpoint "$endpoint" --arg health "$health" '
        any(.data.activeTargets[];
            .labels.job == $job and .labels.instance == $endpoint and .health == $health)
    ' <<< "$raw"
}

exporter_instance() {
    local raw address
    address=$(kube get "service/$EXPORTER" -o jsonpath='{.spec.clusterIP}') || return 1
    raw=$(targets) || return 1
    jq -er --arg job "$EXPORTER" --arg ns "$PREFIX" --arg ip "$address" --arg port "$SCRAPE_PORT" '
        ([$job, ($job + "." + $ns), ($job + "." + $ns + ".svc"),
          ($job + "." + $ns + ".svc.cluster.local"), $ip]
         | map("http://" + . + ":" + $port + "/metrics")) as $urls
        | [.data.activeTargets[]
           | select(.labels.job == $job and .health == "up")
           | select(.scrapeUrl as $url | $urls | index($url))
           | .labels.instance][0] // empty
    ' <<< "$raw"
}

promql() {
    local metric=$1 raw instance
    instance=$(exporter_instance) || return 1
    raw=$(probe_get "$PROM_URL/api/v1/query?query=$metric%7Bjob%3D%22$EXPORTER%22%7D") || return 1
    jq -e --arg instance "$instance" '
        .status == "success" and
        any(.data.result[]; .metric.instance == $instance and (.value[1] == "1"))
    ' <<< "$raw"
}

phase_setup() {
    kind_begin "$PROMETHEUS_IMAGE" "$EXPORTER_IMAGE" "$BUSYBOX_IMAGE"
    probe_pod
    prom_config "$RIGHT"
    cat > "$WORK/resources.yaml" <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $EXPORTER
spec:
  selector:
    matchLabels:
      app: $EXPORTER
  template:
    metadata:
      labels:
        app: $EXPORTER
    spec:
      containers:
        - name: exporter
          image: $EXPORTER_IMAGE
          imagePullPolicy: Never
          args: ["--collector.disable-defaults", "--collector.cpu", "--collector.meminfo", "--web.listen-address=:$SCRAPE_PORT"]
          ports:
            - containerPort: $SCRAPE_PORT
          readinessProbe:
            httpGet:
              path: /metrics
              port: $SCRAPE_PORT
            periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: $EXPORTER
spec:
  selector:
    app: $EXPORTER
  ports:
    - port: $SCRAPE_PORT
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $PROM
spec:
  selector:
    matchLabels:
      app: $PROM
  template:
    metadata:
      labels:
        app: $PROM
    spec:
      securityContext:
        fsGroup: 65534
      containers:
        - name: prometheus
          image: $PROMETHEUS_IMAGE
          imagePullPolicy: Never
          args: ["--config.file=/etc/prometheus-lab/prometheus.yml", "--storage.tsdb.path=/prometheus", "--storage.tsdb.retention.time=1h", "--storage.tsdb.retention.size=100MB"]
          ports:
            - containerPort: 9090
          readinessProbe:
            httpGet:
              path: /-/ready
              port: 9090
            periodSeconds: 2
          volumeMounts:
            - name: data
              mountPath: /prometheus
            - name: config
              mountPath: /etc/prometheus-lab
              readOnly: true
      volumes:
        - name: data
          emptyDir:
            sizeLimit: 160Mi
        - name: config
          configMap:
            name: $PROM
---
apiVersion: v1
kind: Service
metadata:
  name: $PROM
spec:
  selector:
    app: $PROM
  ports:
    - port: $PORT
      targetPort: 9090
YAML
    apply_manifest "$WORK/resources.yaml"
    kube rollout status "deployment/$EXPORTER" --timeout=75s
    kube rollout status "deployment/$PROM" --timeout=75s
    wait_kube target_state "$RIGHT" up
    wait_kube promql up
}

restart_prom() {
    kube rollout restart "deployment/$PROM"
    kube rollout status "deployment/$PROM" --timeout=75s
}

phase_break() {
    prom_config "$WRONG"
    restart_prom
    wait_kube target_state "$WRONG" down
}


phase_check() {
    promql up
    promql node_exporter_build_info
}
