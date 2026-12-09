# Host Security Monitor

Pemantau keamanan host Linux berbasis Bash yang mendeteksi tanda serangan dasar, dilengkapi skrip simulasi serangan terkontrol untuk pengujian (pendekatan blue team dan red team).

Proyek kelompok mata kuliah **Sistem Operasi (TIK103)**, D4 Rekayasa Keamanan Siber, Politeknik Negeri Jakarta.

## Anggota Kelompok

Kelompok: **[isi nomor atau nama kelompok]**

| Nama | NIM | Peran |
|---|---|---|
| [isi] | [isi] | Ketua |
| [isi] | [isi] | Pengembang inti |
| [isi] | [isi] | Penguji (QA) |
| [isi] | [isi] | Dokumentator |

## Latar Belakang Singkat

Admin sistem sering terlambat menyadari serangan atau penyalahgunaan sumber daya di server Linux, padahal tanda-tandanya sudah ada di penggunaan CPU, memori, log login, dan berkas penting. Proyek ini membuat monitor sederhana yang membaca tanda-tanda tersebut secara berkala, mencatatnya ke log, dan memberi peringatan.

## Fitur

Monitor menjalankan satu putaran pemeriksaan setiap sekitar 6 detik (1 detik pengukuran CPU ditambah jeda 5 detik).

| No | Deteksi | Cara kerja | Ambang batas |
|---|---|---|---|
| 1 | CPU dan memori tinggi | `vmstat` untuk CPU, `free` untuk memori | CPU lebih dari 80%, memori lebih dari 90% |
| 2 | Login gagal berulang | Menghitung baris `Failed password` dari SSH di `journalctl` | 3 percobaan atau lebih dalam 60 detik |
| 3 | Isi berkas berubah | Membandingkan checksum SHA-256 dengan baseline | Hash berbeda dari baseline |
| 4 | Izin berkas terlalu longgar | Memeriksa apakah kelompok others boleh menulis | Bit tulis untuk others aktif (misalnya 777) |

Format log (satu baris per kejadian):

```
2026-11-09 14:38:13 [INFO] cpu=3% mem=21%
2026-11-09 14:38:19 [ALERT] CPU tinggi: 100% (batas 80%)
```

Peringatan (`ALERT`) juga tampil berwarna merah di terminal.

## Struktur Repositori

```
.
├── README.md
├── CHANGELOG.md
├── .gitignore
├── src/        skrip utama (monitor, reset, simulasi serangan)
├── tests/      skenario dan hasil pengujian
└── docs/       proposal, diagram, pemetaan konsep, laporan, slide
```

Skrip di `src/`:

| File | Fungsi |
|---|---|
| `sysmon-sec.sh` | Monitor (sisi blue team) |
| `reset-demo.sh` | Membuat ulang berkas uji dan baseline checksum |
| `serangan.sh` | Simulasi serangan (sisi red team), hanya untuk VM sendiri |

## Prasyarat

- Linux Ubuntu (diuji pada **[isi versi Ubuntu yang benar-benar dipakai, contoh 24.04 LTS]**) di mesin virtual (VirtualBox atau VMware)
- Hak akses `sudo`
- Paket: `openssh-server`, `sshpass`, `stress-ng`, `procps`

## Instalasi

1. Pasang paket yang dibutuhkan:

   ```bash
   sudo apt update
   sudo apt install -y openssh-server sshpass stress-ng procps
   ```

2. Aktifkan SSH dan pastikan port 22 aktif:

   ```bash
   sudo systemctl enable --now ssh
   ss -tln | grep ':22'
   ```

3. Pastikan login dengan password diizinkan (hasil harus `passwordauthentication yes`):

   ```bash
   sudo sshd -T | grep -i '^passwordauthentication'
   ```

   Jika hasilnya `no`:

   ```bash
   echo 'PasswordAuthentication yes' | sudo tee /etc/ssh/sshd_config.d/00-demo.conf
   sudo systemctl restart ssh
   ```

4. Buat akun uji dengan password acak (supaya semua tebakan simulasi pasti gagal):

   ```bash
   sudo useradd -m -s /bin/bash ujidemo
   echo "ujidemo:$(openssl rand -base64 12)" | sudo chpasswd
   ```

5. Ambil repositori dan siapkan skrip:

   ```bash
   git clone [isi URL repositori]
   cd [isi nama folder repositori]/src
   chmod +x *.sh
   ./reset-demo.sh
   ```

   Jalankan `reset-demo.sh` **tanpa sudo**.

## Cara Menjalankan

Buka dua terminal, keduanya di folder `src/`.

**Terminal 1 (blue team), jalankan monitor:**

```bash
sudo ./sysmon-sec.sh
```

Tekan `Ctrl+C` untuk menghentikan.

**Terminal 2 (red team), jalankan simulasi, satu per satu:**

```bash
./serangan.sh cpu       # beban CPU 25 detik
./serangan.sh login     # 5 percobaan login gagal ke akun ujidemo
./serangan.sh berkas    # menambah teks ke berkas uji
./serangan.sh izin      # mengubah izin berkas uji menjadi 777
```

Setiap serangan harus memunculkan baris `[ALERT]` merah di Terminal 1 dalam sekitar 6 detik. Untuk mengulang skenario `berkas` dan `izin`, jalankan `./reset-demo.sh` lagi (monitor tidak perlu dihentikan).

Log tersimpan di `src/sysmon_TANGGAL.log` dengan izin `640`.

## Pembersihan Setelah Pengujian

```bash
sudo userdel -r ujidemo
sudo rm -f /etc/ssh/sshd_config.d/00-demo.conf
sudo systemctl disable --now ssh
```

## Pemetaan Konsep Sistem Operasi

| Bagian program | Konsep SO |
|---|---|
| `vmstat` | Proses dan penggunaan CPU |
| `free` | Manajemen memori |
| `journalctl` dan file log | I/O dan pencatatan kejadian sistem |
| `sha256sum` dan baseline | Integritas berkas |
| `stat`, `chmod`, izin 640 dan 777 | Izin dan hak akses berkas |
| `while true` dan `sleep` | Pemantauan berkala |
| `>>` ke file log | Penulisan berkas mode append |
| `trap` dan `Ctrl+C` | Sinyal antar proses |
| `sudo` | Hak istimewa (root) |

Penjelasan lengkap ada di `docs/pemetaan-konsep.md`.

## Batasan

- Berjalan di Linux dengan systemd (membaca log SSH lewat `journalctl`).
- Pemeriksaan berkas hanya untuk folder uji `uji/` yang dibuat oleh `reset-demo.sh`.
- Pemeriksaan izin hanya mendeteksi izin tulis untuk kelompok others.
- Peringatan CPU diulang pada setiap putaran selama beban tinggi masih berlangsung.
- Proyek ini untuk pembelajaran dan bukan pengganti sistem deteksi intrusi profesional.

## Etika dan Keselamatan

- Semua simulasi serangan hanya dijalankan di **mesin virtual milik sendiri** dan pada akun uji `ujidemo`.
- Jangan menjalankan `serangan.sh` terhadap komputer, jaringan, atau akun milik orang lain.
- Tidak ada password, kunci, atau token yang disimpan di repositori ini.

## Referensi dan Alat Bantu

- Silberschatz, A., Galvin, P. B., dan Gagne, G. (2021). *Operating System Concepts*. Wiley.
- Stallings, W. (2018). *Operating Systems: Internals and Design Principles*. Pearson.
- Kerangka kode awal dari materi ajar Pertemuan 12 (Proyek Sistem Operasi), dikembangkan dan tidak disalin apa adanya.
- Alat bantu yang digunakan: **[tulis semua alat bantu yang benar-benar dipakai, termasuk AI, dan bagian mana yang dibantu]**

## Lisensi

Proyek untuk keperluan akademik. **[isi jika ada lisensi, atau hapus bagian ini]**
