# Skripsi-pfSense-Snort

Repositori skrip pengujian, audit performa, serta bukti tangkapan paket (`.pcap`) dan log peringatan Snort untuk skripsi:

> **Analisis Performa IPS Snort Terintegrasi pfSense untuk Mitigasi Serangan DoS Berbasis HTTP Flood terhadap Nginx**  
> Muhammad Yusuf Syahputra (NIM `2311102441213`)  
> Program Studi S1 Teknik Informatika, Fakultas Sains dan Teknologi  
> Universitas Muhammadiyah Kalimantan Timur (Desember 2026)

## Struktur Berkas

| Berkas | Fungsi |
| :--- | :--- |
| `README.md` | Dokumentasi repositori, lingkungan uji, dan panduan membuka seluruh berkas. |
| `uji_10sesi.sh` | Skrip otomasi pengujian 10 sesi seragam untuk kondisi **K1** (Tanpa IPS), **K2** (Snort Mode Deteksi), dan **K3** (Snort Mode Pemblokiran). |
| `log_serangan.lua` | Skrip Lua pendamping `wrk` untuk menyisipkan header `X-Req-ID` dan mencatat setiap permintaan serangan HTTP flood beresolusi mikrodetik (`gettimeofday`). |
| `hitung_7parameter.py` | Skrip audit *per-request* untuk mencocokkan log klien dengan hasil *confusion matrix* serta menghitung 7 parameter evaluasi performa pada kondisi **K2** dan **K3**. |
| `ringkasan_pcap_K2_K3.txt` | Pratinjau teks (dapat langsung dibaca di GitHub) berisi statistik dan cuplikan paket awal dari `.pcap` K2 dan K3. |
| `alert_K2_sampel.txt` | Pratinjau teks (100 baris awal & 20 baris akhir) dari 12.005 peringatan Snort kondisi K2. |
| `alert_K3_sampel.txt` | Pratinjau teks (100 baris awal & 20 baris akhir) dari 8.600 peringatan Snort kondisi K3. |
| `K2 packetcapture-em0-20261123220310.pcap` | Bukti tangkapan paket mentah antarmuka `em0` kondisi K2 (55.990 paket; 19.811 paket serangan ke port 80). |
| `K3 packetcapture-em0-20261123223156.pcap` | Bukti tangkapan paket mentah antarmuka `em0` kondisi K3 (52.502 paket; 21.237 paket serangan ke port 80). |
| `K2 snort_logs_2026-11-23-22-18-16_em0.tar.gz` | Arsip penuh log `alert` Snort kondisi K2 (12.005 baris peringatan). |
| `K3 snort_logs_2026-11-23-22-48-23_em0.tar.gz` | Arsip penuh log `alert` Snort kondisi K3 (8.600 baris peringatan). |

## Cara Membuka Berkas `.pcap` dan `.tar.gz`

GitHub tidak menampilkan pratinjau langsung di browser untuk berkas biner (`.pcap`) maupun arsip terkompresi (`.tar.gz`).

- **Untuk melihat ringkasan langsung di browser GitHub:** buka [`ringkasan_pcap_K2_K3.txt`](ringkasan_pcap_K2_K3.txt), [`alert_K2_sampel.txt`](alert_K2_sampel.txt), dan [`alert_K3_sampel.txt`](alert_K3_sampel.txt).
- **Untuk memverifikasi berkas mentah secara penuh:** klik berkas `.pcap` atau `.tar.gz`, pilih **View raw** / **Download raw file**, lalu:
  - Buka berkas `.pcap` menggunakan **Wireshark** (gunakan filter `ip.src == 192.168.10.10 && tcp.dstport == 80`).
  - Ekstrak berkas `.tar.gz` (Windows Explorer, 7-Zip, WinRAR, atau `tar -xzf`) untuk membaca berkas teks `alert` di dalamnya.

## Lingkungan Pengujian

- **VM Target (Nginx):** Ubuntu Server 24.04 LTS, Nginx 1.24.0 (`192.168.20.10/24`)
- **VM Gateway / IPS:** pfSense 2.9.0-RELEASE, Snort 4.1.10 (`snort-2.9.20_9`, Legacy Mode)
  - WAN (`em0`): `192.168.10.1/24`
  - LAN (`em1`): `192.168.20.1/24`
- **VM Penyerang & Klien Sah:** Kali Linux 2026.2 (`wrk` 4.1.0, `ApacheBench` 2.3)
  - IP Serangan: `192.168.10.10/24`
  - IP Klien Sah (Alias): `192.168.10.20/24`
- **Aturan Kustom Snort (SID `1:1000001`):** `detection_filter: track by_src, count 200, seconds 5` (dengan *Pass List* khusus `PassList_Skripsi` dan *suppression* `gen_id 119, sig_id 34` serta `gen_id 120, sig_id 3`).

## Cara Menjalankan Skrip

1. Salin seluruh skrip ke direktori `~/hasil_skripsi/` di mesin Kali Linux dan beri izin eksekusi:
   ```bash
   mkdir -p ~/hasil_skripsi
   cp uji_10sesi.sh log_serangan.lua hitung_7parameter.py ~/hasil_skripsi/
   chmod +x ~/hasil_skripsi/uji_10sesi.sh
   ```

2. Jalankan pengujian 10 sesi (durasi 60 detik/sesi, jeda pendinginan 30 detik/sesi) secara seragam untuk ketiga kondisi:
   ```bash
   # Kondisi K1 (Tanpa IPS)
   bash ~/hasil_skripsi/uji_10sesi.sh K1

   # Kondisi K2 (Snort Mode Deteksi / Block Offenders Nonaktif)
   bash ~/hasil_skripsi/uji_10sesi.sh K2

   # Kondisi K3 (Snort Mode Pemblokiran / Block Offenders Aktif)
   bash ~/hasil_skripsi/uji_10sesi.sh K3
   ```
   > **Catatan:** Pada kondisi **K3**, bersihkan daftar blokir melalui **Services > Snort > Blocked** pada WebGUI pfSense di setiap jeda pendinginan 30 detik antar-sesi.

3. Hitung audit *confusion matrix* dan 7 parameter evaluasi untuk **K2** dan **K3** menggunakan 10 nilai waktu deteksi (`dt`, dalam detik) hasil pencocokan berkas `.pcap` dan log alert Snort:
   ```bash
   python3 ~/hasil_skripsi/hitung_7parameter.py K2 dt1,dt2,dt3,dt4,dt5,dt6,dt7,dt8,dt9,dt10
   python3 ~/hasil_skripsi/hitung_7parameter.py K3 dt1,dt2,dt3,dt4,dt5,dt6,dt7,dt8,dt9,dt10
   ```

## Ringkasan Hasil Rata-Rata (10 Sesi per Kondisi)

| Parameter Evaluasi | K1 (Tanpa IPS) | K2 (Mode Deteksi) | K3 (Mode Pemblokiran) |
| :--- | :---: | :---: | :---: |
| **Availability (%)** | 49,24% | 55,43% | 95,99% |
| **Throughput (bit/s)** | 1.382,63 | 1.599,73 | 7.941,53 |
| **Volume Serangan (Log Lua)** | 9.302,70 req/sesi | 9.657,80 req/sesi | 1.389,20 req/sesi |
| **Waktu Deteksi (detik)** | — | 0,618625 | 0,849691 |
| **Akurasi Deteksi (%)** | — | 98,61% | 85,08% |
| **Precision (%)** | — | 100,00% | 100,00% |
| **Recall (%)** | — | 98,60% | 83,61% |
| **F1-Score (%)** | — | 99,30% | 90,58% |

## Lisensi & Catatan

Seluruh pengujian dilakukan pada lingkungan laboratorium terisolasi menggunakan Oracle VM VirtualBox untuk keperluan penelitian akademik.
