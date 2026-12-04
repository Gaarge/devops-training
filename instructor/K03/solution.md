# K03 — эталонное решение

В `@WORK@/prometheus.yml` задайте target `@PREFIX@-exporter:9100`. Выполните в учебном namespace `kubectl create configmap @PREFIX@-prometheus --from-file=prometheus.yml=@WORK@/prometheus.yml --dry-run=client -o yaml | kubectl apply -f -` с одинаковым kubeconfig и namespace для обеих команд. Затем `kubectl rollout restart deployment/@PREFIX@-prometheus` и проверьте target и метрики.
