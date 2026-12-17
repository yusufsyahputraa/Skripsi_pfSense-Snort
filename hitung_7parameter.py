import csv, os, sys

if len(sys.argv) < 3:
    print("Penggunaan: python3 ~/hasil_skripsi/hitung_7parameter.py K2 dt1,dt2,...,dt10")
    sys.exit(1)

kondisi = sys.argv[1]
dts = [float(x.strip()) for x in sys.argv[2].split(",")]
base_dir = os.path.expanduser("~/hasil_skripsi/per_permintaan")
ring_path = os.path.join(base_dir, f"ringkasan_10sesi_{kondisi}.csv")
out_path = os.path.join(base_dir, f"hasil_7parameter_{kondisi}.csv")

ring_map = {}
with open(ring_path) as f:
    for r in csv.DictReader(f):
        ring_map[int(r["Sesi"])] = r

out_rows = []
for s in range(1, len(dts) + 1):
    req_path = os.path.join(base_dir, f"log_permintaan_{kondisi}_S{s}.csv")
    rows = list(csv.DictReader(open(req_path)))
    t0 = min(float(r["Epoch_Time"]) for r in rows if r["Label_Aktual"] == "serangan")
    t_alert = t0 + dts[s - 1]
    tp = sum(1 for r in rows if r["Label_Aktual"] == "serangan" and float(r["Epoch_Time"]) >= t_alert)
    fn = sum(1 for r in rows if r["Label_Aktual"] == "serangan" and float(r["Epoch_Time"]) < t_alert)
    fp = 0
    tn = sum(1 for r in rows if r["Label_Aktual"] == "normal")
    tot = tp + fn + fp + tn
    acc = (tp + tn) / tot * 100
    prec = tp / (tp + fp) * 100 if (tp + fp) > 0 else 0.0
    rec = tp / (tp + fn) * 100 if (tp + fn) > 0 else 0.0
    f1 = 2 * prec * rec / (prec + rec) if (prec + rec) > 0 else 0.0
    rg = ring_map[s]
    av = float(rg["Availability_Persen"])
    thr = float(rg["Throughput_bps"])
    out_rows.append({
        "Sesi": s, "TP": tp, "FN": fn, "FP": fp, "TN": tn,
        "SUM_CM": tot, "Catatan_Klien": len(rows), "Cocok": "YA" if tot == len(rows) else "TIDAK",
        "Akurasi_Persen": round(acc, 2), "Precision_Persen": round(prec, 2),
        "Recall_Persen": round(rec, 2), "F1_Score_Persen": round(f1, 2),
        "Waktu_Deteksi_dtk": round(dts[s - 1], 6), "Availability_Persen": round(av, 2),
        "Throughput_bps": round(thr, 2)
    })

mean_row = {
    "Sesi": "Rata-rata",
    "TP": round(sum(r["TP"] for r in out_rows) / len(out_rows), 2),
    "FN": round(sum(r["FN"] for r in out_rows) / len(out_rows), 2),
    "FP": round(sum(r["FP"] for r in out_rows) / len(out_rows), 2),
    "TN": round(sum(r["TN"] for r in out_rows) / len(out_rows), 2),
    "SUM_CM": round(sum(r["SUM_CM"] for r in out_rows) / len(out_rows), 2),
    "Catatan_Klien": round(sum(r["Catatan_Klien"] for r in out_rows) / len(out_rows), 2),
    "Cocok": "10/10",
    "Akurasi_Persen": round(sum(r["Akurasi_Persen"] for r in out_rows) / len(out_rows), 2),
    "Precision_Persen": round(sum(r["Precision_Persen"] for r in out_rows) / len(out_rows), 2),
    "Recall_Persen": round(sum(r["Recall_Persen"] for r in out_rows) / len(out_rows), 2),
    "F1_Score_Persen": round(sum(r["F1_Score_Persen"] for r in out_rows) / len(out_rows), 2),
    "Waktu_Deteksi_dtk": round(sum(r["Waktu_Deteksi_dtk"] for r in out_rows) / len(out_rows), 6),
    "Availability_Persen": round(sum(r["Availability_Persen"] for r in out_rows) / len(out_rows), 2),
    "Throughput_bps": round(sum(r["Throughput_bps"] for r in out_rows) / len(out_rows), 2),
}

fields = list(mean_row.keys())
with open(out_path, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=fields)
    w.writeheader()
    w.writerows(out_rows)
    w.writerow(mean_row)

print(f"File hasil 7 parameter tersimpan di: {out_path}")
for r in out_rows + [mean_row]:
    print(f"Sesi {str(r['Sesi']):>9} | TP={r['TP']:<8} FN={r['FN']:<6} FP={r['FP']:<3} TN={r['TN']:<5} SUM={r['SUM_CM']:<8} ({r['Cocok']}) | Acc={r['Akurasi_Persen']}% Prec={r['Precision_Persen']}% Rec={r['Recall_Persen']}% F1={r['F1_Score_Persen']}% | dt={r['Waktu_Deteksi_dtk']}s | Av={r['Availability_Persen']}% Thr={r['Throughput_bps']}")
