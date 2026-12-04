# K02 — Неисправный Kubernetes Service

## Что происходит

Pod веб-приложения готов и отвечает при обращении напрямую. Через Kubernetes Service страница из другого Pod недоступна. Восстановите доступ по имени Service.

## Где работать

Файлы стенда находятся в `@WORK@`. Клиентский Pod — `@PREFIX@-probe`. Адрес Service из этого Pod — `http://@PREFIX@-http:@PORT@/`.

Для доступа к кластеру добавляйте нужную подкоманду к этому префиксу.

```bash
sudo /var/lib/devops-lab/bin/kubectl \
  --kubeconfig @WORK@/devops-lab.kubeconfig \
  -n @PREFIX@
```

## Критерии приёмки

- В EndpointSlice этого Service есть адреса готовых Pod веб-приложения.
- HTTP-запрос через Service из `@PREFIX@-probe` возвращает `@TOKEN@`.
