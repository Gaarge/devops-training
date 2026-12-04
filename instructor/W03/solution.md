# W03 — эталонное решение

Скопируйте `@WORK@/lab-ca.crt` в `@WORK@/client/ca.pem`. Выполните `curl --cacert @WORK@/client/ca.pem --resolve app.lab.test:@PORT@:127.0.0.1 https://app.lab.test:@PORT@/`.
