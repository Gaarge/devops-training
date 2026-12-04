# K03 — Prometheus

## Что происходит

Prometheus запущен, но помечает цель сбора метрик задания как `DOWN`. Из-за этого в запросах нет свежих метрик нужного node_exporter. Восстановите сбор метрик именно с этого экспортёра.

## Где работать

Файлы стенда находятся в `@WORK@`. Из Pod `@PREFIX@-probe` Prometheus доступен по адресу `http://@PREFIX@-prometheus:@PORT@`. Имя задания сбора метрик — `@PREFIX@-exporter`.

Для доступа к кластеру добавляйте нужную подкоманду к этому префиксу.

```bash
sudo /var/lib/devops-lab/bin/kubectl \
  --kubeconfig @WORK@/devops-lab.kubeconfig \
  -n @PREFIX@
```

## Критерии приёмки

- В Prometheus нужный node_exporter отображается как `UP`.
- Запрос PromQL к метрике `up` этого экспортёра возвращает `1`. От того же экспортёра доступны данные `node_exporter_build_info`.
