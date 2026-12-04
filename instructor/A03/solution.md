# A03 — эталонное решение

В `inventory.ini` для localhost задайте `ansible_connection=local`. Выполните `sudo ansible-playbook -i inventory.ini playbook.yaml` из каталога задачи дважды. Во втором выводе проверьте `changed=0` и сделайте HTTP-запрос.
