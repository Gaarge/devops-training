# N02 — эталонное решение

В `@WORK@/dnsmasq.conf` задайте `host-record=app.lab.test,10.217.@OCTET@.3`. Перезапустите `@PREFIX@-dns.service`. Проверьте ответ dig из namespace клиента и затем HTTP.
