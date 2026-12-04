# N05 — эталонное решение

Возобновите исходный процесс через `sudo systemctl kill --kill-whom=main --signal=CONT @PREFIX@.service`. Для анализа используйте `sudo ip netns exec @PREFIX@-client tcpdump -ni devops-lab-c tcp port @PORT@`. TCP handshake выполняется ядром, обработка HTTP требует выполнения пользовательского процесса.
