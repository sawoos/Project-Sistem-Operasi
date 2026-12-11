#!/usr/bin/env bash
# Mengembalikan berkas uji dan baseline ke kondisi awal. Jalankan TANPA sudo.
DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p  "$DIR/uji"
echo "konfigurasi penting v1" > "$DIR/uji/config.conf"
chmod 640 "$DIR/uji/config.conf"
(cd "$DIR" && sha256sum uji/config.conf > baseline.sha256)
echo "Demo direset: berkas uji dan baseline dibuat ulang."
