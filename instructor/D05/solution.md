# D05 — эталонное решение

В Dockerfile используйте `COPY site/ /usr/share/nginx/html/`. Из `@WORK@` выполните `sudo env DOCKER_BUILDKIT=0 docker build --pull=false -t @PREFIX@:site .` и `sudo docker compose -p @PREFIX@ up -d --pull never`.
