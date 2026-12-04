# W05 — эталонное решение

Выполните `PGPASSWORD=@TOKEN@-admin pg_restore --exit-on-error --create -h 127.0.0.1 -p @PORT@ -U postgres -d postgres @WORK@/devops-lab-backup.dump`. Сверьте строки и ограничения public.events.
