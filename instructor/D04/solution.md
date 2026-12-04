# D04 — эталонное решение

Установите `PGHOST: @PREFIX@-db` в настройках `@PREFIX@-client`. Выполните `sudo docker compose -p @PREFIX@ up -d --pull never @PREFIX@-client` из `@WORK@`. Проверьте psql из контейнера.
