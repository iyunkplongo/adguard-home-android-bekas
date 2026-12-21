#!/system/bin/sh
# Autostart AdGuard Home lewat Magisk.
# Pasang sebagai /data/adb/service.d/start-adguardhome.sh
# Cabut autostart: hapus file tersebut.

AGH_DIR=/data/adb/adguardhome
AGH_BIN=$AGH_DIR/AdGuardHome
AGH_LOG=$AGH_DIR/adguardhome.log

# Tunggu boot selesai
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 5
done

# Beri waktu Wi-Fi dan alamat IP naik
sleep 10

# Jangan jalankan dua kali
if pidof AdGuardHome >/dev/null 2>&1; then
  exit 0
fi

cd "$AGH_DIR" || exit 1
SSL_CERT_DIR=/system/etc/security/cacerts nohup "$AGH_BIN" -c "$AGH_DIR/AdGuardHome.yaml" -w "$AGH_DIR" >> "$AGH_LOG" 2>&1 &
