# L06 — эталонное решение

В `/etc/systemd/system/@PREFIX@.service` укажите `/usr/bin/socat` в ExecStart, сохранив параметры. Выполните `sudo systemctl daemon-reload` и `sudo systemctl start @PREFIX@.service`.
