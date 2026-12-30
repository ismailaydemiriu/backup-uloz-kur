# backup-uloz

Bir sunucudaki siteleri, MySQL/MariaDB veritabanlarını ve sunucu ayarlarını her gece şifreleyip uloz.to'ya yedekler. Gönderim doğrulanınca sunucudaki kopya silinir. Sonuç Telegram'a bildirilir.

Ubuntu 24.04'te denendi. Debian/Ubuntu dışında RHEL türevleri için de paket adımı vardır, ancak orada denenmedi.

## Kurulum

Sunucuda root olarak:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ismailaydemiriu/backup-uloz-kur/main/kur.sh)
```

Root değilseniz önce tek başına `sudo -i` çalıştırın.

Kurulum şunları sorar:

- Bildirimlerde görünecek sunucu adı
- Varsa ortak ayar satırı ve kurulum parolası (aşağıda). Yoksa uloz.to hesabı ve iki şifreleme anahtarı.
- uloz.to klasör adı veya kodu. Enter derseniz sunucunun adı kullanılır, klasör yoksa oluşturulur. **Her sunucuya ayrı ad verin.** Var olan bir klasörün adresini de yapıştırabilirsiniz.
- İsterseniz Telegram bot anahtarı
- Yedek saati

Bu bilgiler yalnızca sunucuda, `/etc/backup-uloz` içinde durur.

## Bilgileri her sunucuda yeniden girmemek için

İlk sunucuda bir kez çalıştırın:

```bash
backup-uloz aktar
```

Şifreli bir **ortak ayar** satırı ve bir **kurulum parolası** yazar. İkisini parola yöneticinizde saklayın, herkese açık bir yere koymayın. Sonraki sunucularda bu ikisini girince uloz.to hesabı, şifreleme anahtarları ve Telegram kendiliğinden ayarlanır; yalnızca klasör adı sorulur.

uloz.to parolanızı değiştirirseniz her sunucuda `backup-uloz ayarla` ile yenileyin, sonra yeni ortak ayar üretin.

## Komutlar

| Komut | Ne yapar |
|---|---|
| `backup-uloz kapsam` | Neler yedekleniyor |
| `backup-uloz simdi` | Hemen yedek alır |
| `backup-uloz durum` | Son yedeğin sonucu |
| `backup-uloz liste` | uloz.to'daki yedekler |
| `backup-uloz indir <yol> <klasör>` | Yedeği indirir ve doğrular |
| `backup-uloz ayarla` | uloz.to bilgilerini ve saati değiştirir |
| `backup-uloz aktar` | Ayarı diğer sunucular için şifreler |
| `backup-uloz telegram` | Telegram bildirimini kurar |

## Neler yedeklenir

- **Siteler:** `/home/<alan adı>`, `/home/*/public_html`, `/home/*/web/*`, `/home/*/domains/*`, `/var/www/*`, `/var/www/vhosts/*`, `/www/wwwroot/*`. Yeni siteler kendiliğinden eklenir.
- **Veritabanları:** Sistem veritabanları dışında hepsi, `ek-veritabanlari` klasörüne.
- **Ayarlar:** `/etc`, cron kayıtları ve OpenLiteSpeed ayarları, `sunucu-ayarlari` klasörüne.

Başka klasör eklemek, site hariç tutmak veya saklanacak yedek sayısını (varsayılan 7) değiştirmek için `/etc/backup-uloz/ayar.conf` dosyasını düzenleyin. WordPress, LiteSpeed ve Laravel önbellek klasörleri alınmaz.

PostgreSQL ve Docker birimleri yedeklenmez.

## Telegram bildirimleri

- Her sabah 09:00'da yedek özeti
- Yedek alınamazsa veya gönderilemezse uyarı
- Disk ya da inode %80'e ulaşırsa, veritabanı yanıt vermezse uyarı

Sunucu tamamen kapalıysa mesaj gönderemez. Sabah özeti gelmeyen sunucuya bakın.

## Yedeği geri açma

```bash
backup-uloz indir a.com/a.com-20261230-030000.tar.gz /root/geri
cd /root/geri && tar -xf a.com-20261230-030000.tar.gz && tar -xzf files.tar.gz
```

Veritabanı arşivinden `<ad>.sql.gz` çıkar: `zcat ad.sql.gz | mysql ad`

## Güncelleme ve kaldırma

Güncellemek için kurulum komutunu yeniden çalıştırın, ayarlar korunur. Kaldırmak için:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/ismailaydemiriu/backup-uloz-kur/main/kur.sh) --kaldir
```

Kaldırma, ayarları ve uloz.to'daki yedekleri silmez.
