# A02 — эталонное решение

В `@WORK@/deploy.env` задайте `ARTIFACT_KEY=IMAGE_TAG`. Выполните `sudo bash pipeline.sh run` и проверьте HTTP. Команда `sudo bash pipeline.sh rollback` вернёт предыдущую версию. Перед проверкой снова запустите `sudo bash pipeline.sh run`.
