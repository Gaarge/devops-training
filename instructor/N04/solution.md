# N04 — эталонное решение

Добавьте в `inet devops_lab input` правило `tcp dport @PORT@ accept` внутри `@PREFIX@-server`. Сохраните drop для остальных входящих соединений. При правке `@WORK@/nftables.conf` загружайте его только через `ip netns exec @PREFIX@-server nft -f @WORK@/nftables.conf`.
