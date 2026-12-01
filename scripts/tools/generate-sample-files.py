#!/usr/bin/env python3
"""Sinh bộ file THỬ NGHIỆM data/samples/demo (forms.csv, sheets.csv, values.xlsx).
Đây là dữ liệu giả lập để kiểm thử luồng nguồn ngoài, KHÔNG phải dữ liệu thật. Kho tương ứng: `demo`."""
import csv
from pathlib import Path

import openpyxl

OUT = Path(__file__).resolve().parents[2] / "data" / "samples" / "demo"
OUT.mkdir(parents=True, exist_ok=True)

forms = [("DM-01-1", "Test report A - monthly summary"), ("DM-01-2", "Test report B - project progress")]
with open(OUT / "forms.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["form_code", "form_name", "department_code", "department_name", "period_type"])
    for code, name in forms:
        w.writerow([code, name, "DM", "Demo Department", "day"])

sheets = [  # form, period, status, submitted_by, submitted_at, approved_by, approved_at
    ("DM-01-1", "2026-11-24", "approved", "demo.user1", "2026-11-24 09:10:00", "demo.lead", "2026-11-24 15:30:00"),
    ("DM-01-1", "2026-11-25", "approved", "demo.user1", "2026-11-25 08:55:00", "demo.lead", "2026-11-25 11:00:00"),
    ("DM-01-1", "2026-11-26", "submitted", "demo.user2", "2026-11-26 10:20:00", "", ""),
    ("DM-01-2", "2026-11-24", "approved", "demo.user2", "2026-11-24 13:00:00", "demo.lead", "2026-11-25 09:00:00"),
    ("DM-01-2", "2026-11-25", "draft", "", "", "", ""),
    ("DM-01-2", "2026-11-26", "returned", "demo.user1", "2026-11-26 14:00:00", "", ""),
]
with open(OUT / "sheets.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["form_code", "period", "status", "submitted_by", "submitted_at", "approved_by", "approved_at"])
    w.writerows(sheets)

wb = openpyxl.Workbook()
ws = wb.active
ws.title = "values"
ws.append(["form_code", "period", "row_no", "row_label", "column_key", "column_label", "value"])
labels = {1: "Region North", 2: "Region South", 3: "Region East", 4: "Region West"}
cols = [("target", "Target"), ("actual", "Actual"), ("note", "Note")]
for form, period in [("DM-01-1", "2026-11-24"), ("DM-01-1", "2026-11-25"), ("DM-01-2", "2026-11-24"),
                     ("DM-01-1", "2026-11-26")]:  # kỳ cuối chưa duyệt -> không được vào số liệu đã duyệt
    nrows = 2 if period == "2026-11-26" else 4
    for r in range(1, nrows + 1):
        base = 100 * r
        vals = {"target": base, "actual": round(base * (0.8 + 0.05 * r), 1), "note": "ok" if r % 2 else "check"}
        for key, label in cols:
            ws.append([form, period, r, labels[r], key, label, vals[key]])
wb.save(OUT / "values.xlsx")
print("đã sinh", [p.name for p in OUT.iterdir()])
