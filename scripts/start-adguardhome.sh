#!/system/bin/sh
# Autostart AdGuard Home lewat Magisk.
# Pasang sebagai /data/adb/service.d/start-adguardhome.sh
# Cabut autostart: hapus file tersebut.
#
# HP ini terhubung via WiFi, bukan kabel. AdGuard Home di-bind
# ke IP LAN HP, jadi prosesnya hanya boleh start sesudah wlan0
# benar-benar dapat alamat IPv4. Skrip ini menunggu itu,
# bukan sekadar menunggu sekian detik.

AGH_DIR=/data/adb/adguardhome
AGH_BIN=$AGH_DIR/AdGuardHome
AGH_LOG=$AGH_DIR/adguardhome.log
# Nama antarmuka WiFi dicari sendiri (wlan0, wlan1, dan seterusnya).
# Kalau HP kamu memakai nama lain, isi WIFI_IFACE di sini.
WIFI_IFACE=$(ls /sys/class/net 2>/dev/null | grep -E '^wlan' | head -n 1)
[ -z "$WIFI_IFACE" ] && WIFI_IFACE=wlan0
MAX_WAIT=120

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$AGH_LOG"
}

# Tunggu boot selesai
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 5
done

# Tunggu wlan0 dapat alamat IPv4, maksimal MAX_WAIT detik.
# Kalau lewat batas itu WiFi belum juga naik, tetap start dan
# catat di log, supaya kegagalannya kelihatan, bukan diam saja.
waited=0
while ! ip -4 addr show "$WIFI_IFACE" 2>/dev/null | grep -q 'inet '; do
  if [ "$waited" -ge "$MAX_WAIT" ]; then
    log "PERINGATAN: $WIFI_IFACE belum dapat IPv4 sesudah ${MAX_WAIT} detik, AdGuard tetap dijalankan"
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
log "Menjalankan AdGuard Home, $WIFI_IFACE: $(ip -4 addr show "$WIFI_IFACE" 2>/dev/null | grep 'inet ')"
SSL_CERT_DIR=/system/etc/security/cacerts nohup "$AGH_BIN" -c "$AGH_DIR/AdGuardHome.yaml" -w "$AGH_DIR" >> "$AGH_LOG" 2>&1 &
