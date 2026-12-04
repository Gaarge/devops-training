# K01 — CrashLoopBackOff

## Что происходит

Kubernetes создаёт Pod веб-приложения, но его контейнер вскоре завершается. Kubernetes пробует запускать его снова, и Pod показывает `CrashLoopBackOff`. Текущая версия Deployment недоступна. Восстановите стабильную работу контейнера.

## Где работать

Deployment — `@PREFIX@-web`. Файлы стенда находятся в `@WORK@`. Для проверки запросов из кластера есть Pod `@PREFIX@-probe`.

Для доступа к кластеру добавляйте нужную подкоманду к этому префиксу.

```bash
sudo /var/lib/devops-lab/bin/kubectl \
  --kubeconfig @WORK@/devops-lab.kubeconfig \
  -n @PREFIX@
```

## Критерии приёмки

- Актуальная ревизия Deployment доступна, её Pod в состоянии `Ready`, счётчик рестартов не растёт.
- Проверочный Pod получает от приложения HTTP-ответ `@TOKEN@`.
