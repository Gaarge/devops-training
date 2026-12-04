1. Проверьте exporter отдельно и сравните его endpoint с тем, на который ходит Prometheus.
2. Посмотрите /api/v1/targets и lastError, проверьте DNS и /metrics из учебного namespace.
3. После правки убедитесь, что Prometheus загрузил актуальную конфигурацию, и дождитесь одного scrape.
