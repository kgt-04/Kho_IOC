#!/usr/bin/env python3
"""Sinh khung hợp đồng dữ liệu data/contracts/<nguồn>.yml từ file mẫu của Sở/xã (đoán tên cột, kiểu, cột bắt buộc, khóa gợi ý).

  python scripts/tools/tao-hop-dong-nguon.py --source skhcn --provider-code SKHCN --provider-name "Sở Khoa học và Công nghệ" \
      --entity cong_viec=data/samples/skhcn/cong_viec.csv --entity kinh_phi=data/samples/skhcn/kinh_phi.xlsx#Sheet1

Kết quả là KHUNG để người phụ trách rà soát: cột nào bắt buộc, khóa trùng là gì, cột nào phải khớp danh mục (reference), cột nào là đơn vị.
Không ghi đè hợp đồng có sẵn (thêm --force nếu chắc chắn). Sau khi sửa: thêm danh mục chuẩn vào data/reference/<tên>.csv (cột ma,ten) rồi
đặt file thật vào data/inbox/<nguồn>/ ; DAG ingest_files_<nguồn> tự xuất hiện. Cần openpyxl nếu có file .xlsx. Xem docs/12-nguon-moi-va-chat-luong-file.md.
"""
import argparse
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "src", "data_loader"))
from contract_validation import TYPE_CHECKS, normalize_name, normalize_value  # noqa: E402


def read(path, sheet=None):
    import csv
    if path.lower().endswith(".csv"):
        with open(path, newline="", encoding="utf-8-sig") as f:
            data = list(csv.reader(f))
    else:
        import openpyxl
        wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        data = [list(r) for r in wb[sheet or wb.sheetnames[0]].iter_rows(values_only=True)]
    cols = [normalize_name(c) for c in data[0]]
    rows = [[normalize_value(c) for c in (list(r) + [None] * len(cols))[:len(cols)]] for r in data[1:] if any(normalize_value(c) for c in r)]
    return cols, rows


def infer(values):
    """Kiểu hẹp nhất mà mọi giá trị không rỗng đều thỏa: int < numeric < date < timestamp < text."""
    vals = [v for v in values if v != ""]
    for t in ("int", "numeric", "date", "timestamp"):
        if vals and all(TYPE_CHECKS[t](v) for v in vals):
            return t
    return "text"


def entity_block(name, path, sheet):
    cols, rows = read(path, sheet)
    req, opt = {}, {}
    for i, c in enumerate(cols):
        col = [r[i] for r in rows]
        (req if rows and all(v != "" for v in col) else opt)[c] = infer(col)
    uniq = [c for i, c in enumerate(cols) if rows and len({r[i] for r in rows}) == len(rows) and c in req]
    fmt = lambda d: "{" + ", ".join(f"{k}: {v}" for k, v in d.items()) + "}"  # noqa: E731
    lines = [f"  {name}:", f"    file: {os.path.basename(path)}"]
    if sheet:
        lines.append(f"    sheet: {sheet}")
    lines.append(f"    required: {fmt(req) if req else '{}'}   # đoán: cột không có ô rỗng trong file mẫu ({len(rows)} dòng). RÀ SOÁT")
    if opt:
        lines.append(f"    optional: {fmt(opt)}")
    lines.append(f"    key: [{uniq[0] if uniq else ', '.join(list(req)[:2])}]   # ĐOÁN: cột/tổ hợp cột định danh một dòng; sai thì sửa. Trùng khóa sẽ báo lỗi")
    lines.append("    # unit: {code: <cột mã đơn vị>, name: <cột tên đơn vị>}   # bỏ chú thích nếu file có nhiều đơn vị; nếu không dùng provider ở trên")
    lines.append("    # reference: {<cột mã>: <tên danh mục trong data/reference/<tên>.csv>}   # lệch mã; hoặc {entity: <thực thể khác>, column: <cột>}")
    lines.append("    # completeness: {<cột>: 0.9}                              # tỷ lệ ô có giá trị tối thiểu")
    lines.append("    min_rows: 1")
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True)
    ap.add_argument("--provider-code", default="")
    ap.add_argument("--provider-name", default="")
    ap.add_argument("--entity", action="append", required=True, help="tên=đường_dẫn_file[#tên_sheet]")
    ap.add_argument("--out")
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    out = a.out or os.path.join(ROOT, "data", "contracts", f"{a.source}.yml")
    if os.path.exists(out) and not a.force:
        sys.exit(f"Đã có {out}; thêm --force nếu muốn ghi đè")
    head = [f"# Hợp đồng dữ liệu nguồn \"{a.source}\" (khung sinh tự động từ file mẫu, CẦN RÀ SOÁT). Xem docs/12-nguon-moi-va-chat-luong-file.md",
            f"source: {a.source}", f"provider: {{code: {a.provider_code or a.source.upper()}, name: \"{a.provider_name}\"}}", "entities:"]
    blocks = []
    for e in a.entity:
        name, _, rest = e.partition("=")
        path, _, sheet = rest.partition("#")   # tên=đường_dẫn_file[#tên_sheet]
        blocks.append(entity_block(name, path, sheet or None))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(out, "w", encoding="utf-8", newline="\n").write("\n".join(head + blocks) + "\n")
    print(f"Đã tạo {out}. Việc tiếp: rà soát required/key, thêm unit/reference/completeness, tạo danh mục data/reference/*.csv, đặt file vào data/inbox/{a.source}/")


if __name__ == "__main__":
    main()
