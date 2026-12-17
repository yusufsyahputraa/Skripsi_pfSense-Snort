#!/usr/bin/env bash

ulimit -n 8192
KONDISI=$1
if [ -z "$KONDISI" ]; then
    echo "Penggunaan: bash ~/hasil_skripsi/uji_10sesi.sh K2"
    exit 1
fi

JUMLAH_SESI=10
DURASI=60
JEDA=30
OUT_DIR=~/hasil_skripsi/per_permintaan
mkdir -p "$OUT_DIR"
rm -f "$OUT_DIR/log_permintaan_${KONDISI}_S"*.csv "$OUT_DIR/ringkasan_10sesi_${KONDISI}.csv" "$OUT_DIR/paket_10sesi_${KONDISI}.tar.gz"

LOG_RING="$OUT_DIR/ringkasan_10sesi_${KONDISI}.csv"
echo "Kondisi,Sesi,Waktu_Mulai,R_total_Normal,R_berhasil_Normal,R_gagal_Normal,Availability_Persen,D_total_Bytes,D_total_Bits,Throughput_bps,HTTP_Serangan_Selesai_wrk,Log_Serangan_Lua,Socket_Connect_Error,Socket_Read_Error,Socket_Timeout_Error,Total_HTTP_Tercatat" > "$LOG_RING"

for SESI in $(seq 1 $JUMLAH_SESI); do
    rm -f /tmp/wrk_req_*.csv /tmp/ab_req.csv /tmp/wrk_out.txt
    LOG_REQ="$OUT_DIR/log_permintaan_${KONDISI}_S${SESI}.csv"
    WAKTU_MULAI=$(date "+%Y-%m-%d %H:%M:%S.%3N")
    echo "============================================================"
    echo " Memulai Kondisi $KONDISI - Sesi $SESI dari $JUMLAH_SESI (Tepat $DURASI detik)"
    echo " Waktu Mulai: $WAKTU_MULAI"
    echo "============================================================"

    wrk -t2 -c100 -d${DURASI}s -s ~/hasil_skripsi/log_serangan.lua --timeout 2s http://192.168.20.10/ -- P1 > /tmp/wrk_out.txt 2>&1 &
    PID_WRK=$!

    R_TOTAL=0
    R_BERHASIL=0
    R_GAGAL=0
    D_TOTAL=0
    N_ID=0

    START_EPOCH=$(date +%s)
    END_EPOCH=$((START_EPOCH + DURASI))

    while [ $(date +%s) -lt $END_EPOCH ]; do
        N_ID=$((N_ID + 1))
        REQ_EPOCH=$(date "+%s.%6N")
        REQ_ISO=$(date "+%Y-%m-%d %H:%M:%S.%6N")
        RID=$(printf "N-S%s-%04d" "$SESI" "$N_ID")
        OUT_AB=$(timeout 3 ab -n 1 -c 1 -B 192.168.10.20 -s 2 -H "X-Req-ID: $RID" http://192.168.20.10/ 2>/dev/null)
        if echo "$OUT_AB" | grep -q "Complete requests:      1"; then
            FAIL=$(echo "$OUT_AB" | awk '/Failed requests:/ {print $3}')
            TOT_BYTES=$(echo "$OUT_AB" | awk '/Total transferred:/ {print $3}')
            FAIL=${FAIL:-0}
            TOT_BYTES=${TOT_BYTES:-0}
            R_TOTAL=$((R_TOTAL + 1))
            if [ "$FAIL" -eq 0 ]; then
                R_BERHASIL=$((R_BERHASIL + 1))
                D_TOTAL=$((D_TOTAL + TOT_BYTES))
                echo "$RID,$REQ_EPOCH,$REQ_ISO,192.168.10.20,normal,berhasil,$TOT_BYTES" >> /tmp/ab_req.csv
            else
                R_GAGAL=$((R_GAGAL + 1))
                echo "$RID,$REQ_EPOCH,$REQ_ISO,192.168.10.20,normal,gagal_http,0" >> /tmp/ab_req.csv
            fi
        else
            R_TOTAL=$((R_TOTAL + 1))
            R_GAGAL=$((R_GAGAL + 1))
            echo "$RID,$REQ_EPOCH,$REQ_ISO,192.168.10.20,normal,gagal_koneksi,0" >> /tmp/ab_req.csv
        fi
        sleep 0.5
    done

    wait $PID_WRK 2>/dev/null

    echo "Req_ID,Epoch_Time,Waktu_Kali,IP_Sumber,Label_Aktual,Status_HTTP,Bytes_Diterima" > "$LOG_REQ"
    cat /tmp/ab_req.csv /tmp/wrk_req_*.csv 2>/dev/null | sort -t, -k2,2n >> "$LOG_REQ"

    ATK_TERKIRIM=$(grep -c ",192.168.10.10,serangan," "$LOG_REQ")
    NORM_TERKIRIM=$(grep -c ",192.168.10.20,normal," "$LOG_REQ")
    TOTAL_REQ=$((ATK_TERKIRIM + NORM_TERKIRIM))

    WRK_COMP=$(awk '/requests in/ {sum += $1} END {print sum+0}' /tmp/wrk_out.txt)
    CONN_ERR=$(awk '/Socket errors:/ {for(i=1;i<=NF;i++) if($i=="connect") sum+=$(i+1)+0} END {print sum+0}' /tmp/wrk_out.txt)
    READ_ERR=$(awk '/Socket errors:/ {for(i=1;i<=NF;i++) if($i=="read") sum+=$(i+1)+0} END {print sum+0}' /tmp/wrk_out.txt)
    TO_ERR=$(awk '/Socket errors:/ {for(i=1;i<=NF;i++) if($i=="timeout") sum+=$(i+1)+0} END {print sum+0}' /tmp/wrk_out.txt)

    AVAIL=$(awk "BEGIN {printf \"%.2f\", ($R_BERHASIL / ($R_TOTAL>0?$R_TOTAL:1)) * 100}")
    D_BIT=$((D_TOTAL * 8))
    THROUGHPUT=$(awk "BEGIN {printf \"%.2f\", $D_BIT / $DURASI}")

    echo "$KONDISI,$SESI,$WAKTU_MULAI,$R_TOTAL,$R_BERHASIL,$R_GAGAL,$AVAIL,$D_TOTAL,$D_BIT,$THROUGHPUT,$WRK_COMP,$ATK_TERKIRIM,$CONN_ERR,$READ_ERR,$TO_ERR,$TOTAL_REQ" >> "$LOG_RING"

    echo " HASIL SESI $SESI ($KONDISI):"
    echo "- Normal (.20)         : $R_BERHASIL berhasil / $R_TOTAL total (Gagal: $R_GAGAL) -> Availability: $AVAIL %"
    echo "- Throughput           : $THROUGHPUT bit/s ($D_TOTAL bytes)"
    echo "- Serangan wrk (.10)   : $WRK_COMP selesai | Log Lua: $ATK_TERKIRIM | Koneksi Gagal: connect=$CONN_ERR timeout=$TO_ERR"
    echo "- Total Log Permintaan : $TOTAL_REQ request"

    if [ "$KONDISI" = "K3" ] && [ $SESI -lt $JUMLAH_SESI ]; then
        echo " >>> SEGERA KLIK [CLEAR] DI TAB SERVICES > SNORT > BLOCKED PFSENSE! <<<"
    fi

    if [ $SESI -lt $JUMLAH_SESI ]; then
        echo " Menunggu jeda pendinginan $JEDA detik sebelum Sesi $((SESI + 1))..."
        sleep $JEDA
    fi
done

PAKET="$OUT_DIR/paket_10sesi_${KONDISI}.tar.gz"
(cd "$OUT_DIR" && tar -czf "$PAKET" "ringkasan_10sesi_${KONDISI}.csv" log_permintaan_${KONDISI}_S*.csv)

echo "============================================================"
echo " PENGUJIAN 10 SESI $KONDISI SELESAI!"
echo " File 10 sesi siap unduh: $PAKET"
echo "============================================================"
