# AdGuard Home di HP Android Bekas

Tutorial menjadikan HP Android bekas sebagai server DNS penyaring
iklan untuk satu rumah, memakai [AdGuard Home](https://github.com/AdguardTeam/AdGuardHome).
Syaratnya tidak harus rolex, HP Android lain juga bisa.
Kali ini aku pakai rolex (papan Redmi 4A tanpa LCD, Android 11,
root Magisk), tapi langkahnya berlaku untuk HP Android root lain
pada umumnya.

Hasil akhirnya:

```text
HP / laptop / TV di rumah
        │  query DNS
        ▼
Router (DHCP membagikan alamat DNS)
        │
        ▼
HP bekas — AdGuard Home (port 53, dashboard port 3000)
        ▲ terhubung via WiFi, bukan kabel
        │  query yang lolos saringan
        ▼
DNS upstream (mis. 1.1.1.1 / 8.8.8.8)
```

Perangkat yang tersambung ke WiFi rumah akan memakai DNS ini
tanpa memasang aplikasi di tiap perangkat. Catatan jujurnya:
penyaringannya tidak mutlak. Sebagian perangkat tidak selalu
memakai DNS pertama, jadi sebagian query bisa langsung ke DNS
kedua (router) dan melewati AdGuard Home. Perangkat yang memakai
DNS terenkripsi sendiri (DNS-over-HTTPS di browser/aplikasi)
juga bisa melewatinya. Itu harga dari DNS cadangan: internet
tetap jalan saat HP mati, tapi tidak semua query tersaring.

## Syarat

- HP Android bekas, **sudah root Magisk**, arsitektur arm64
  (cek dengan `uname -m`, hasilnya `aarch64`).
- HP menyala terus nonstop. Karena itu rolex-ku sudah kumodif
  bypass baterai dan USB, jadi hidup langsung dari adaptor
  tanpa baterai dan otomatis menyala (auto on) begitu listrik
  masuk, tidak perlu menekan tombol power.
  Kalau kalian tanpa modif juga boleh, HP tetap dicas seperti
  biasa, tapi ada risiko baterai kembung karena dicas 24 jam.
  Periksa berkala dan jauhkan dari bahan mudah terbakar.
- Alamat IP HP tetap: buat reservasi DHCP di router,
  atau set IP statis di HP. Ini wajib, karena alamat inilah
  yang dibagikan router sebagai DNS.
- **Hal yang fatal: rolex ini terhubung lewat WiFi, bukan kabel.**
  Jadi DNS satu rumah bergantung pada sambungan WiFi HP ini.
  Kalau WiFi putus, SSID diganti nama atau kata sandinya,
  access point reboot, atau sinyalnya lemah, AdGuard ikut hilang
  dari jaringan dan semua perangkat kehilangan DNS utamanya.
  Karena itu: taruh HP dekat access point dengan sinyal kuat,
  pakai SSID yang tidak akan diganti-ganti, matikan penghemat
  baterai untuk WiFi (WiFi sleep policy: selalu menyala),
  dan pastikan HP menyambung ulang sendiri sesudah access point
  atau HP reboot. DNS cadangan di poin berikutnya bukan pilihan,
  tapi pengaman wajib untuk keadaan ini.
- Akses shell root ke HP, lewat ADB, SSH, atau terminal di HP.
- Tetap rekomendasikan DNS cadangan: router membagikan IP HP ini
  sebagai DNS utama dan IP router sendiri sebagai DNS kedua.
  Jadi kalau HP mati atau reboot, internet rumah tetap jalan,
  hanya tanpa penyaringan iklan. Syaratnya DNS router sendiri
  harus punya upstream yang berfungsi, kalau tidak cadangan itu
  tidak menolong. Sisi lainnya: karena ada DNS kedua, sebagian
  perangkat bisa memakainya langsung dan melewati penyaringan.
  Kalau mau penyaringan ketat tanpa celah itu, DNS-nya hanya
  IP HP saja, tapi sekali WiFi HP putus, satu rumah kehilangan
  DNS. Untuk setup via WiFi seperti ini, cadangan lebih aman.

> Jangan pernah membuka port 53 dan 3000 ke internet publik
> (port forwarding). DNS terbuka akan disalahgunakan orang lain.

## Nilai yang harus kamu tentukan dulu

Supaya tidak bingung di tengah jalan, catat tiga nilai ini.
Di seluruh tutorial, nilai contohnya seperti di tabel.
Ganti dengan nilai jaringanmu sendiri.

| Nama | Contoh | Artinya |
|---|---|---|
| `IP_HP` | `192.168.1.26` | IP tetap HP bekas, hasil reservasi DHCP |
| `IP_ROUTER` | `192.168.1.1` | IP router, dipakai sebagai DNS cadangan |
| `IP_CLIENT` | `192.168.1.50` | IP HP/laptop lain untuk mengetes |

Tiap langkah di bawah diakhiri **Cek:**. Jangan lanjut ke langkah
berikutnya kalau ceknya belum sesuai, selesaikan dulu di situ.

## Langkah 1 — Pasang binary AdGuard Home

File yang dibutuhkan namanya `AdGuardHome_linux_arm64.tar.gz`
dari [rilis resmi AdGuardTeam/AdGuardHome](https://github.com/AdguardTeam/AdGuardHome/releases).
Ada dua cara memasukkannya ke HP, pilih salah satu.

Cara A, unduh langsung di HP lewat Termux:

```sh
cd /data/local/tmp
curl -L -o AdGuardHome_linux_arm64.tar.gz https://github.com/AdguardTeam/AdGuardHome/releases/latest/download/AdGuardHome_linux_arm64.tar.gz
tar -xzf AdGuardHome_linux_arm64.tar.gz
```

Cara B, unduh di komputer lalu kirim lewat ADB:

```sh
adb push AdGuardHome_linux_arm64.tar.gz /data/local/tmp/
adb shell
cd /data/local/tmp
tar -xzf AdGuardHome_linux_arm64.tar.gz
```

Sesudah diekstrak akan ada folder `AdGuardHome` berisi binary
dengan nama yang sama. Masuk shell root (`su`), lalu pasang:

```sh
mkdir -p /data/adb/adguardhome
cp /data/local/tmp/AdGuardHome/AdGuardHome /data/adb/adguardhome/
chmod +x /data/adb/adguardhome/AdGuardHome
```

Folder `/data/adb/` dipilih karena bisa ditulis root dan
tidak dihapus Android saat aplikasi dibersihkan.

**Cek:** perintah ini harus menampilkan versi AdGuard Home,
bukan error `not found` atau `exec format error`
(error terakhir artinya arsitektur binary salah):

```sh
/data/adb/adguardhome/AdGuardHome --version
```

## Langkah 2 — Jalankan pertama kali

```sh
cd /data/adb/adguardhome
SSL_CERT_DIR=/system/etc/security/cacerts ./AdGuardHome -w /data/adb/adguardhome
```

Biarkan terminal itu terbuka, lalu buka dashboard awal dari
browser perangkat lain: `http://192.168.1.26:3000`
(ganti dengan `IP_HP` kamu). Di wizard-nya:

1. Antarmuka admin: pilih IP HP, port tetap `3000`.
2. Server DNS: pilih IP HP juga, port tetap `53`.
   Jangan pilih `0.0.0.0` atau semua antarmuka, alasannya di bawah.
3. Buat akun admin dengan kata sandi yang kuat.
4. Selesaikan wizard, lalu login ke dashboard.

Penting soal alamat bind DNS: di Android, port 53 sering sudah
dipakai dnsmasq bawaan untuk tethering. Kalau AdGuard Home gagal
naik karena port 53 bentrok, bind DNS harus **khusus ke IP LAN HP**
(bukan `0.0.0.0`). Di file `/data/adb/adguardhome/AdGuardHome.yaml`
bentuknya seperti ini, sesuaikan IP-nya:

```yaml
dns:
  bind_hosts:
    - 192.168.1.26
  port: 53
```

Sesudah wizard selesai, hentikan proses di terminal dengan
Ctrl+C. Nanti yang menjalankannya permanen adalah autostart
di langkah berikutnya.

**Cek:** dashboard bisa dibuka dan login berhasil,
dan dari perangkat lain perintah ini terjawab:

```sh
nslookup example.com 192.168.1.26
```

## Langkah 3 — Autostart sesudah reboot

Magisk menjalankan skrip di `/data/adb/service.d/` setiap boot.
Skripnya ada di repo ini di `scripts/start-adguardhome.sh`.
Pindahkan dulu ke HP, lalu pasang sebagai root. Dari komputer
di folder repo ini:

```sh
adb push scripts/start-adguardhome.sh /data/local/tmp/
adb shell
su
cp /data/local/tmp/start-adguardhome.sh /data/adb/service.d/
chmod +x /data/adb/service.d/start-adguardhome.sh
```

Kalau kamu bekerja langsung di HP lewat Termux, unduh file itu
dari repo ini ke `/data/local/tmp/`, lalu jalankan tiga perintah
terakhir di atas dari shell root.

Skrip itu menunggu boot selesai, lalu menunggu antarmuka WiFi
benar-benar dapat alamat IPv4, baru menjalankan AdGuard Home di
latar belakang. Ini penting karena HP terhubung via WiFi dan
AdGuard di-bind ke IP LAN-nya: kalau proses start sebelum IP WiFi
naik, bind-nya gagal. Nama antarmukanya dicari sendiri dari yang
berawalan `wlan` (`wlan0`, `wlan1`, dan seterusnya), dan pencarian
itu diulang tiap 5 detik selama menunggu, jadi antarmuka yang baru
muncul belakangan sesudah boot tetap terbaca. Kalau HP kamu memakai
nama lain, isi variabel `WIFI_IFACE_OVERRIDE` di skripnya.

Batas tunggunya 120 detik, dan ini bukan syarat mutlak: kalau
sesudah 120 detik WiFi belum juga dapat IP, skrip tetap menjalankan
AdGuard dan menulis peringatan ke log, supaya kegagalannya kelihatan
dan bisa diperiksa, bukan diam saja. Dalam keadaan itu bind ke IP
LAN bisa gagal dan DNS tidak jalan, jadi periksa
`/data/adb/adguardhome/adguardhome.log` dan sambungan WiFi-nya. Untuk mencabut autostart, hapus file
tersebut. Jalankan sekali sekarang tanpa reboot, supaya AdGuard
langsung hidup:

```sh
/data/adb/service.d/start-adguardhome.sh
```

**Cek:** `pidof` saja tidak cukup, itu hanya membuktikan prosesnya
ada, bukan DNS dan dashboard-nya berfungsi. Buktikan tiga-tiganya:

```sh
pidof AdGuardHome
```

Lalu dari perangkat lain (`IP_CLIENT`): dashboard
`http://192.168.1.26:3000` bisa dibuka, dan
`nslookup example.com 192.168.1.26` terjawab.

## Langkah 4 — Arahkan router ke HP ini

Di router, atur DHCP agar membagikan dua alamat DNS:
pertama IP HP AdGuard, kedua IP router sendiri sebagai cadangan.
Cadangan ini penting: kalau HP mati, internet rumah tetap jalan,
hanya tanpa penyaringan.

Contoh di OpenWrt (ganti `192.168.1.26` dengan IP HP kamu):

```sh
uci set dhcp.lan.dhcp_option='6,192.168.1.26,192.168.1.1'
uci commit dhcp
/etc/init.d/dnsmasq restart
```

Di router bawaan ISP, cari menu DHCP Server lalu isi
Primary DNS dengan IP HP dan Secondary DNS dengan IP router.

**Cek:** putus-sambungkan WiFi di perangkat lain, lalu lihat
pengaturan jaringannya. DNS pertama harus IP HP,
DNS kedua harus IP router. Kalau masih DNS lama,
router belum membagikan pengaturan baru.

## Langkah 5 — Tes

1. Dari perangkat lain (`IP_CLIENT`, contoh `192.168.1.50`),
   putus-sambungkan WiFi-nya agar dapat DNS baru.
2. Dari perangkat yang sama, buka dashboard
   `http://192.168.1.26:3000`, lihat query mulai masuk di Query Log.
3. Tes dari terminal perangkat yang sama:

```sh
nslookup example.com 192.168.1.26
nslookup doubleclick.net 192.168.1.26
```

Domain biasa harus terjawab, domain iklan harus diblokir
(alamat `0.0.0.0` atau halaman blokir).
4. Reboot HP bekasnya, tunggu beberapa menit, pastikan dashboard
   dan DNS hidup lagi sendiri. Ini tes autostart yang sebenarnya.

## Masalah yang sering terjadi

| Gejala | Penyebab dan obatnya |
|---|---|
| AdGuard gagal naik, port 53 bentrok | dnsmasq tethering Android memakai port 53. Bind DNS khusus ke IP LAN HP, jangan `0.0.0.0`. |
| Internet mati saat HP reboot | DNS cadangan belum diisi. Isi Secondary DNS dengan IP router. |
| Dashboard tidak bisa dibuka sesudah reboot | IP HP berubah. Buat reservasi DHCP di router. |
| DNS hilang padahal HP menyala | Sambungan WiFi HP putus atau pindah SSID. Ini titik fatal setup ini karena HP terhubung via WiFi, bukan kabel. Cek sinyal, SSID, dan WiFi sleep policy, lalu pastikan menyambung ulang sendiri. |
| AdGuard mati sendiri | Android membunuh proses latar belakang. Pastikan autostart Magisk terpasang dan HP tidak masuk mode hemat baterai agresif. |
| Storage cepat penuh | Query log membengkak. Atur masa simpan query log dan statistik secukupnya di pengaturan AdGuard. |
| DNS AdGuard ikut menyala sebagai DHCP | Jangan mengubah semua `enabled: false` di `AdGuardHome.yaml` sekaligus, itu ikut menyalakan DHCP server AdGuard dan bisa bentrok dengan router. |

## Keamanan

- Dashboard port 3000 hanya untuk jaringan rumah, pakai kata sandi kuat.
- Akses dari luar rumah pakai VPN seperti Tailscale, bukan port forwarding.
- Perbarui binary AdGuard Home berkala dari rilis resmi.
- Cadangkan `AdGuardHome.yaml` sebelum mengubah pengaturan besar.

## Untuk agent AI yang mengikuti tutorial ini

- Tentukan dulu `IP_HP` dan `IP_ROUTER` dari jaringan pengguna.
  Jangan memakai IP contoh `192.168.1.26` dan `192.168.1.1`
  kalau jaringan pengguna berbeda.
- Kerjakan langkah 1 sampai 5 berurutan, dan verifikasi tiap
  bagian **Cek:** sebelum lanjut. Kalau cek gagal, berhenti
  dan laporkan error persisnya, jangan melompat ke langkah router.
- Jangan membuka port 53 atau 3000 ke internet, jangan
  mengaktifkan DHCP server AdGuard Home, dan jangan mengubah
  semua `enabled: false` di `AdGuardHome.yaml`.
- Kata sandi admin dibuat oleh pengguna. Jangan menulisnya
  ke file, commit, atau log.
- HP ini terhubung lewat WiFi, bukan kabel, dan itu titik
  fatalnya. Verifikasi sinyalnya kuat, SSID-nya tetap,
  WiFi sleep policy selalu menyala, dan HP menyambung ulang
  sendiri sesudah access point reboot. DNS cadangan wajib ada.
- Selesai hanya kalau tiga ini terbukti: dashboard bisa login,
  `nslookup` domain biasa terjawab dan domain iklan terblokir,
  dan sesudah HP reboot AdGuard naik sendiri.

## Lisensi

Tutorial dan skrip di repo ini berlisensi MIT, lihat [LICENSE](LICENSE).
AdGuard Home adalah proyek AdGuard Team dengan lisensinya sendiri.
