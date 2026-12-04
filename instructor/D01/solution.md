# D01 — эталонное решение

В `compose.yaml` установите `DEVOPS_LAB_MODE: serve`. В `@WORK@` выполните `sudo docker compose -p @PREFIX@ up -d --pull never`. Проверьте healthcheck и динамику RestartCount.
