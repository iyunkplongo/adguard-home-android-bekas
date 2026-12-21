#!/system/bin/sh
# Autostart AdGuard Home lewat Magisk.
# Pasang sebagai /data/adb/service.d/start-adguardhome.sh
# Cabut autostart: hapus file tersebut.
#
# HP ini terhubung via WiFi, bukan kabel. AdGuard Home di-bind
# ke IP LAN HP, jadi prosesnya hanya boleh start sesudah antarmuka
# WiFi benar-benar dapat alamat IPv4. Skrip ini menunggu itu,
# bukan sekadar menunggu sekian detik.

AGH_DIR=/data/adb/adguardhome
AGH_BIN=$AGH_DIR/AdGuardHome
AGH_LOG=$AGH_DIR/adguardhome.log
# Kosongkan agar nama antarmuka WiFi dicari sendiri (wlan0, wlan1,
# dan seterusnya). Kalau HP kamu memakai nama lain, isi di sini,
# misalnya WIFI_IFACE_OVERRIDE=eth0
WIFI_IFACE_OVERRIDE=
MAX_WAIT=120

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$AGH_LOG"
}

# Cari nama antarmuka WiFi. Dipanggil berulang selama menunggu,
# karena antarmukanya bisa belum muncul saat skrip mulai jalan.
detect_iface() {
  if [ -n "$WIFI_IFACE_OVERRIDE" ]; then
    echo "$WIFI_IFACE_OVERRIDE"
  else
    ls /sys/class/net 2>/dev/null | grep -E '^wlan' | head -n 1
  fi
}

# Tunggu boot selesai
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 5
done

# Tunggu antarmuka WiFi muncul dan dapat alamat IPv4,
# maksimal MAX_WAIT detik. Nama antarmuka dicari ulang tiap
# putaran, jadi antarmuka yang muncul belakangan tetap terbaca.
# Kalau lewat batas itu WiFi belum juga naik, tetap start dan
# catat di log, supaya kegagalannya kelihatan, bukan diam saja.
waited=0
WIFI_IFACE=
while :; do
  WIFI_IFACE=$(detect_iface)
  if [ -n "$WIFI_IFACE" ] && ip -4 addr show "$WIFI_IFACE" 2>/dev/null | grep -q 'inet '; then
    break
  fi
  if [ "$waited" -ge "$MAX_WAIT" ]; then
    log "PERINGATAN: antarmuka WiFi belum dapat IPv4 sesudah ${MAX_WAIT} detik, AdGuard tetap dijalankan"
    break
  fi
  sleep 5
  waited=$((waited + 5))
done

# Jangan jalankan dua kali
if pidof AdGuardHome >/dev/null 2>&1; then
  exit 0
fi

cd "$AGH_DIR" || exit 1
log "Menjalankan AdGuard Home, ${WIFI_IFACE:-antarmuka tidak ditemukan}: $(ip -4 addr show "$WIFI_IFACE" 2>/dev/null | grep 'inet ')"
SSL_CERT_DIR=/system/etc/security/cacerts nohup "$AGH_BIN" -c "$AGH_DIR/AdGuardHome.yaml" -w "$AGH_DIR" >> "$AGH_LOG" 2>&1 &
