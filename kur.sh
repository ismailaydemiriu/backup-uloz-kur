#!/bin/bash
# backup-uloz kurulumu / guncellemesi. Root olarak:  bash kur.sh   |   bash kur.sh --kaldir
# Tek basina indirilip calistirilirsa backup-uloz dosyasini da kendisi indirir.
KAYNAK=https://raw.githubusercontent.com/ismailaydemiriu/backup-uloz-kur/main
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd); H=/usr/local/sbin/backup-uloz; L=/usr/local/lib/backup-uloz
[[ $EUID -eq 0 ]] || { echo "sudo ile çalıştırın: sudo bash kur.sh"; exit 1; }
if [[ ${1:-} == --kaldir ]]; then
  rm -f "$H" /etc/cron.d/backup-uloz /etc/logrotate.d/backup-uloz; rm -rf "$L"
  echo "Kaldırıldı. Ayarlar ve şifreleme anahtarı /etc/backup-uloz içinde bırakıldı; uloz.to'daki yedeklere dokunulmadı."; exit 0
fi
for f in /etc/cron.d/site-backup-guard /etc/cron.d/site-yedek-al; do
  if [[ -e $f ]]; then echo "Bu sunucuda önceki yedek sistemi zaten çalışıyor ($f). İki kez yedek almamak için kurulum durduruldu."; exit 1; fi
done

echo "Gerekli paketler denetleniyor..."
eksik=(); for p in curl jq unzip openssl tar gzip; do command -v $p >/dev/null || eksik+=("$p"); done
if command -v apt-get >/dev/null; then
  command -v cron >/dev/null || eksik+=(cron)
  if (( ${#eksik[@]} )); then apt-get update -q >/dev/null; DEBIAN_FRONTEND=noninteractive apt-get install -y -q "${eksik[@]}" ca-certificates >/dev/null; fi
elif command -v dnf >/dev/null; then
  command -v crond >/dev/null || eksik+=(cronie)
  if (( ${#eksik[@]} )); then dnf install -y -q "${eksik[@]}" >/dev/null; systemctl enable --now crond; fi
elif (( ${#eksik[@]} )); then echo "Şu programları kurup yeniden deneyin: ${eksik[*]}"; exit 1; fi

# Dagitim depolarindaki rclone cogu zaman uloz.to'yu desteklemeyecek kadar eskidir
destek(){ "$1" help backends 2>/dev/null | grep -qw ulozto; }
if ! destek "$L/rclone"; then
  case $(uname -m) in x86_64) m=amd64 ;; aarch64|arm64) m=arm64 ;; *) echo "Desteklenmeyen işlemci: $(uname -m)"; exit 1 ;; esac
  t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
  v=$(curl -fsS https://downloads.rclone.org/version.txt | grep -oE 'v[0-9.]+'); z=rclone-$v-linux-$m.zip
  echo "rclone $v indiriliyor..."
  curl -fsS -o "$t/$z" "https://downloads.rclone.org/$v/$z"; curl -fsS -o "$t/S" "https://downloads.rclone.org/$v/SHA256SUMS"
  (cd "$t" && grep " $z\$" S | sha256sum -c --status) || { echo "rclone dosyası doğrulanamadı, kurulum durduruldu."; exit 1; }
  unzip -q -j "$t/$z" '*/rclone' -d "$t"; install -D -o root -g root -m 755 "$t/rclone" "$L/rclone"; destek "$L/rclone" || { echo "Bu rclone uloz.to'yu desteklemiyor."; exit 1; }
fi

B=$D/backup-uloz
if [[ ! -f $B ]]; then n=$(mktemp -d); B=$n/backup-uloz; curl -fsSL -o "$B" "$KAYNAK/backup-uloz" || { rm -rf "$n"; echo "backup-uloz indirilemedi."; exit 1; }; fi
bash -n "$B"; install -o root -g root -m 755 "$B" "$H"; [[ -z ${n:-} ]] || rm -rf "$n"
echo "backup-uloz $("$H" surum) kuruldu."
if [[ -s /etc/backup-uloz/rclone.conf && -s /etc/cron.d/backup-uloz ]]; then echo "Ayarlarınız korundu. Değiştirmek için: sudo backup-uloz ayarla"; else BU_ORTAK="$D/ortak-ayar.txt" exec "$H" ayarla; fi
