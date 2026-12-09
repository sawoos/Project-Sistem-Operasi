#!/usr/bin/env bash
# Simulasi serangan (sisi RED TEAM). HANYA di VM milik sendiri.
DIR="$(cd "$(dirname "$0")" && pwd)"
case "$1" in
  cpu)
    echo "[RED] Beban CPU 25 detik (simulasi cryptojacking)"
    stress-ng --cpu 0 --timeout 25s
    ;;
  login)
    echo "[RED] 5 percobaan login gagal ke akun uji ujidemo"
    for i in 1 2 3 4 5; do
      sshpass -p "salah$i" ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o PubkeyAuthentication=no -o PreferredAuthentications=password \
        -o ConnectTimeout=5 ujidemo@127.0.0.1 true 2>/dev/null
      echo "  percobaan $i selesai"
    done
    ;;
  berkas)
    echo "[RED] Menyusupkan teks ke berkas uji"
    echo "disusupi" >> "$DIR/uji/config.conf"
    ;;
  izin)
    echo "[RED] Mengubah izin berkas uji menjadi 777"
    chmod 777 "$DIR/uji/config.conf"
    ;;
  *)
    echo "Pakai: ./serangan.sh cpu | login | berkas | izin"
    ;;
esac
