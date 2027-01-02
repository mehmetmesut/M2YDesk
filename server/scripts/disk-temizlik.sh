#!/usr/bin/env bash
# Plesk yedeği (00:00) yeni yedeği bitirmeden eskisini silmez; ~10 GB boşluk gerekir.
# Yalnız yeniden üretilebilen artıkları siler: apt paketleri ve M2YDesk derleme önbellekleri.
# Zamanlama: /etc/cron.d/m2y-disk-temizlik (her gün 23:40)
set -uo pipefail

once="$(df --output=pcent / | tail -1 | tr -d ' ')"
hata=0
apt-get clean || hata=1

# Adlar tek tek yazılı: prune kullanılmaz, diğer projelere dokunulmaz.
for birim in m2y-go-build m2y-go-mod m2y-go-derleme m2y-go-onbellek m2y-cargo-kayit m2y-cargo-hedef2; do
  docker volume inspect "$birim" >/dev/null 2>&1 || continue
  docker volume rm "$birim" >/dev/null || hata=1 # kullanımdaysa Docker reddeder
done
for imaj in rust:1-bookworm rust:1.81-bookworm; do
  docker image inspect "$imaj" >/dev/null 2>&1 || continue
  docker image rm "$imaj" >/dev/null || hata=1
done

echo "$(date '+%F %T') disk $once -> $(df --output=pcent / | tail -1 | tr -d ' ') hata=$hata"
exit "$hata"
