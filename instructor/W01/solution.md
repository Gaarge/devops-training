# W01 — эталонное решение

В `@WORK@/conf.d/frontend.conf` направьте `proxy_pass` на `@PREFIX@-backend` и порт `listen` из `@WORK@/backend/backend.conf`. В контейнере `@PREFIX@-web` проверьте `nginx -t` и выполните `nginx -s reload`.
