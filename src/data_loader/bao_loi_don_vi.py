#!/usr/bin/env python3
"""Báo lại đơn vị cung cấp: gom lỗi chất lượng của file nguồn (gov.dq_violation) thành báo cáo riêng cho từng đơn vị.

  bao_loi_don_vi.py --source demo [--out /data/outbox/bao-loi]      # lỗi file nguồn ngoài (gov.dq_violation)
  bao_loi_don_vi.py --db                                             # lỗi dữ liệu nguồn DB theo kho (mart loi_db_chi_tiet)

Mỗi đơn vị một thư mục, chỉ giữ báo cáo MỚI NHẤT (ghi đè):
  <out>/<nguồn>/<mã đơn vị>/bao-cao-loi_<nguồn>_<mã đơn vị>.xlsx   (Tóm tắt + Chi tiết, kèm cách sửa)
  <out>/<nguồn>/<mã đơn vị>/bao-cao-loi_<nguồn>_<mã đơn vị>.csv    (cùng chi tiết, UTF-8 có BOM, mở được bằng Excel)
  <out>/<nguồn>/_tong-hop_<nguồn>.xlsx                              (mỗi đơn vị một dòng, cho người tiếp nhận)
Đơn vị không có lỗi thì xóa báo cáo cũ (đã sửa xong). Ghi gov.dq_report_log. Việc GỬI báo cáo (thư điện tử, cổng chia sẻ file)
làm thủ công hoặc qua cổng chia sẻ: chưa nối SMTP. Chỉ đọc gov.dq_violation, không ghi lakehouse ngoài nhật ký báo cáo.
"""
import argparse
import csv
import hashlib
import os
import re
import shutil
import sys
from collections import Counter, defaultdict
from datetime import datetime, timezone

from quality_rules import GUIDE, RULES

DATA = os.environ.get("DATA_DIR", "/data")
OUT = os.environ.get("DQ_REPORT_DIR", f"{DATA}/outbox/bao-loi")
COLS = ["file", "line_no", "column_name", "value", "rule", "severity", "detail"]
HEAD = ["Tệp", "Dòng", "Cột", "Giá trị", "Loại lỗi", "Mức độ", "Mô tả lỗi", "Cách sửa"]
SEV = {"reject": "Từ chối (file chưa được nạp)", "warn": "Cảnh báo (dữ liệu đã nạp, cần sửa)"}


def safe(unit: str) -> str:
    return re.sub(r"[^A-Za-z0-9_.-]+", "_", unit or "").strip("_") or "KHONG-RO-DON-VI"


def detail_rows(items):
    order = {"reject": 0, "warn": 1}
    for v in sorted(items, key=lambda v: (order.get(v["severity"], 2), v["rule"], v["file"] or "", v["line_no"] or 0)):
        yield [v["file"] or "", v["line_no"] or "", v["column_name"] or "", v["value"] or "", RULES.get(v["rule"], v["rule"]),
               SEV.get(v["severity"], v["severity"]), v["detail"] or "", GUIDE.get(v["rule"], "")]


def write_unit(openpyxl, dirpath, source, unit, name, items, stamp):
    os.makedirs(dirpath, exist_ok=True)
    base = os.path.join(dirpath, f"bao-cao-loi_{source}_{safe(unit)}")
    rows = list(detail_rows(items))
    with open(base + ".csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(HEAD)
        w.writerows(rows)
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Tóm tắt"
    by_rule = Counter((v["rule"], v["severity"]) for v in items)
    n_rej = sum(1 for v in items if v["severity"] == "reject")
    ws.append(["BÁO CÁO LỖI CHẤT LƯỢNG DỮ LIỆU"])
    ws.append(["Nguồn dữ liệu", source])
    ws.append(["Đơn vị cung cấp", f"{name} ({unit})" if name else unit])
    ws.append(["Thời điểm lập báo cáo", stamp.strftime("%d/%m/%Y %H:%M (UTC)")])
    ws.append(["Tổng số lỗi", len(items)])
    ws.append(["Trong đó làm file bị từ chối", n_rej])
    ws.append(["Tệp liên quan", ", ".join(sorted({v["file"] for v in items if v["file"]}))])
    ws.append([])
    ws.append(["Loại lỗi", "Mức độ", "Số lỗi", "Cách sửa"])
    for (rule, sev), n in sorted(by_rule.items(), key=lambda x: (x[0][1] != "reject", -x[1])):
        ws.append([RULES.get(rule, rule), SEV.get(sev, sev), n, GUIDE.get(rule, "")])
    ws.column_dimensions["A"].width = 38
    ws.column_dimensions["B"].width = 34
    ws.column_dimensions["D"].width = 90
    d = wb.create_sheet("Chi tiết")
    d.append(HEAD)
    for r in rows:
        d.append(r)
    for col, wd in zip("ABCDEFGH", (22, 8, 18, 28, 34, 28, 70, 70)):
        d.column_dimensions[col].width = wd
    d.freeze_panes = "A2"
    wb.save(base + ".xlsx")
    return base, hashlib.sha256(open(base + ".csv", "rb").read()).hexdigest()


def generate(openpyxl, violations, out_root, source, stamp=None):
    """Sinh báo cáo cho mọi đơn vị có lỗi của `source`. Trả danh sách (đơn vị, tên, số lỗi, số bị từ chối, đường dẫn, sha256)."""
    stamp = stamp or datetime.now(timezone.utc)
    src_dir = os.path.join(out_root, source)
    groups = defaultdict(list)
    names = {}
    for v in violations:
        groups[v["unit_code"] or ""].append(v)
        names.setdefault(v["unit_code"] or "", v["unit_name"] or "")
    for old in (os.listdir(src_dir) if os.path.isdir(src_dir) else []):   # đơn vị đã hết lỗi: bỏ báo cáo cũ
        p = os.path.join(src_dir, old)
        if os.path.isdir(p) and old not in {safe(u) for u in groups}:
            shutil.rmtree(p)
    out = []
    for unit, items in sorted(groups.items()):
        base, sha = write_unit(openpyxl, os.path.join(src_dir, safe(unit)), source, unit or "KHONG-RO-DON-VI", names[unit], items, stamp)
        out.append((unit, names[unit], len(items), sum(1 for v in items if v["severity"] == "reject"), base + ".xlsx", sha))
    os.makedirs(src_dir, exist_ok=True)
    tong = os.path.join(src_dir, f"_tong-hop_{source}.xlsx")
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Tổng hợp"
    ws.append(["Mã đơn vị", "Tên đơn vị", "Tổng số lỗi", "Số lỗi làm file bị từ chối", "Báo cáo"])
    for unit, name, n, rej, path, _ in out:
        ws.append([unit or "KHONG-RO-DON-VI", name, n, rej, os.path.relpath(path, src_dir)])
    if not out:
        ws.append(["(không có đơn vị nào có lỗi)", "", 0, 0, ""])
    for col, wd in zip("ABCDE", (22, 40, 14, 26, 70)):
        ws.column_dimensions[col].width = wd
    wb.save(tong)
    return out


def main() -> int:
    import openpyxl
    import lakehouse_writer as lake
    ap = argparse.ArgumentParser()
    ap.add_argument("--source")
    ap.add_argument("--db", action="store_true", help="báo lỗi dữ liệu nguồn DB theo kho (nguồn tên `db`)")
    ap.add_argument("--out", default=OUT)
    a = ap.parse_args()
    if a.db:
        a.source = "db"
    elif not a.source:
        ap.error("cần --source <nguồn> hoặc --db")
    cur = lake.connect().cursor()
    lake.ensure_gov(cur)
    if a.db:
        rows = lake.q(cur, "select kiem_tra, loai_loi, kho, doi_tuong, mo_ta from iceberg.mart_chat_luong_du_lieu.loi_db_chi_tiet")
        violations = [{"source": "db", "entity": "", "file": f"Kiểm tra: {kt}", "sha256": "", "line_no": 0, "rule": "db_" + loai,
                       "severity": "warn", "column_name": "", "value": dt or "", "detail": mt or "", "unit_code": kho, "unit_name": ""}
                      for kt, loai, kho, dt, mt in rows]
    else:
        rows = lake.q(cur, "select source, entity, file, sha256, line_no, rule, severity, column_name, value, detail, unit_code, unit_name "
                           f"from iceberg.gov.dq_violation where source = {lake.lit(a.source)}")
        keys = ["source", "entity", "file", "sha256", "line_no", "rule", "severity", "column_name", "value", "detail", "unit_code", "unit_name"]
        violations = [dict(zip(keys, r)) for r in rows]
    stamp = datetime.now(timezone.utc)
    made = generate(openpyxl, violations, a.out, a.source, stamp)
    rid = "baoloi-" + stamp.strftime("%Y%m%d%H%M%S")
    for unit, name, n, rej, path, sha in made:
        lake.q(cur, "insert into iceberg.gov.dq_report_log values (?, current_timestamp, ?, ?, ?, ?, ?, ?, ?)",
               [f"{rid}-{safe(unit)}", a.source, unit, name, path, n, rej, sha])
        print(f"BÁO CÁO  {unit or 'KHONG-RO-DON-VI':<16} {n:>6} lỗi ({rej} từ chối) -> {path}")
    if not made:
        print(f"Nguồn {a.source}: không có lỗi chất lượng, không cần báo lại đơn vị nào")
    return 0


if __name__ == "__main__":
    sys.exit(main())
