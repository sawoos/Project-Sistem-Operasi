#!/usr/bin/env bash
# Host Security Monitor (sisi BLUE TEAM) - proyek Sistem Operasi
export LC_ALL=C

INTERVAL=5
CPU_LIMIT=80
MEM_LIMIT=90
FAIL_LIMIT=3
DIR="$(cd "$(dirname "$0")" && pwd)"
WATCH_DIR="$DIR/uji"
BASELINE="$DIR/baseline.sha256"
LOG="$DIR/sysmon_$(date +%F).log"

if [ "$(id -u)" -ne 0 ]; then
  echo "Jalankan dengan sudo: sudo ./sysmon-sec.sh"; exit 1
fi
if [ ! -f "$BASELINE" ]; then
  echo "Baseline belum ada. Jalankan dulu: ./reset-demo.sh"; exit 1
fi

touch "$LOG"
chmod 640 "$LOG"
[ -n "$SUDO_USER" ] && chown "$SUDO_USER" "$LOG"

catat() {   # $1 = tingkat (INFO/ALERT), $2 = pesan
  local baris
  baris="$(date '+%F %T') [$1] $2"
  echo "$baris" >> "$LOG"
  if [ "$1" = "ALERT" ]; then
    printf '\033[1;31m%s\033[0m\n' "$baris"
  else
    printf '%s\n' "$baris"
  fi
}

trap 'catat INFO "Monitor dihentikan"; exit 0' INT TERM
catat INFO "Monitor dimulai (interval ${INTERVAL}s, batas CPU ${CPU_LIMIT}%, batas memori ${MEM_LIMIT}%)"

PREV_F=0; PREV_GAGAL=""; PREV_LONGGAR=""

while true; do
  # 1. Proses dan memori
  CPU=$(vmstat 1 2 | tail -1 | awk '{print 100-$15}')
  MEM=$(free | awk '/Mem:/ {printf "%.0f", $3/$2*100}')
  catat INFO "cpu=${CPU}% mem=${MEM}%"
  [ "$CPU" -gt "$CPU_LIMIT" ] && catat ALERT "CPU tinggi: ${CPU}% (batas ${CPU_LIMIT}%)"
  [ "$MEM" -gt "$MEM_LIMIT" ] && catat ALERT "Memori tinggi: ${MEM}% (batas ${MEM_LIMIT}%)"

  # 2. Login gagal berulang (60 detik terakhir)
  F=$(journalctl -t sshd -t sshd-session --since "60 seconds ago" --no-pager -q 2>/dev/null | grep -c "Failed password")
  if [ "$F" -ge "$FAIL_LIMIT" ] && [ "$F" -gt "$PREV_F" ]; then
    catat ALERT "Login gagal berulang: ${F} percobaan dalam 60 detik"
  fi
  PREV_F=$F

  # 3. Integritas berkas (checksum)
  GAGAL=$(cd "$DIR" && sha256sum -c --quiet "$BASELINE" 2>/dev/null | grep 'FAILED' | cut -d: -f1 | tr '\n' ' ')
  if [ -n "$GAGAL" ] && [ "$GAGAL" != "$PREV_GAGAL" ]; then
    catat ALERT "Isi berkas berubah: ${GAGAL}"
  fi
  PREV_GAGAL=$GAGAL

  # 4. Izin berkas terlalu longgar (others boleh menulis)
  LONGGAR=""
  for f in "$WATCH_DIR"/*; do
    [ -e "$f" ] || continue
    if [ $(( 8#$(stat -c %a "$f") & 2 )) -ne 0 ]; then
      LONGGAR="$LONGGAR$(basename "$f") "
    fi
  done
  if [ -n "$LONGGAR" ] && [ "$LONGGAR" != "$PREV_LONGGAR" ]; then
    catat ALERT "Izin berkas terlalu longgar: ${LONGGAR}"
  fi
  PREV_LONGGAR=$LONGGAR

  sleep "$INTERVAL"
done
