#!/usr/bin/env python3
"""Đối chiếu số liệu HIỂN THỊ (silver/mart) với FILE NGUỒN: trả lời "số trên dashboard có khớp file Sở gửi không".

  doi_chieu_hien_thi.py --source demo

Mỗi cặp trong hợp đồng data/contracts/<nguồn>.yml, mục `reconcile`, gồm hai câu SQL Trino trả MỘT giá trị:
  - file_sql:   tính từ bảng raw (dữ liệu đúng như file gửi lên), áp đúng quy tắc nghiệp vụ mà silver áp dụng
  - target_sql: tính từ bảng silver/dwh/mart mà dashboard đọc
Lệch (sai số tuyệt đối > tol, mặc định 0) -> ghi FAIL vào gov.recon_result (layer 'file->hien_thi') và thoát mã 1 để DAG đỏ.
Ví dụ trong data/contracts/demo.yml: số dòng biểu, số tờ khai, số ô số liệu đã duyệt, tổng giá trị số của các ô đó.
"""
import argparse
import os
import sys

import yaml

import lakehouse_writer as lake

DATA = os.environ.get("DATA_DIR", "/data")


def one(cur, sql):
    r = lake.q(cur, sql)
    v = r[0][0] if r else None
    return 0.0 if v is None else float(v)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True)
    a = ap.parse_args()
    contract = yaml.safe_load(open(f"{DATA}/contracts/{a.source}.yml", encoding="utf-8"))
    pairs = contract.get("reconcile") or []
    if not pairs:
        print(f"Nguồn {a.source}: hợp đồng không khai báo mục `reconcile`, bỏ qua")
        return 0
    cur, run_id = lake.connect().cursor(), lake.new_run_id()
    lake.ensure_gov(cur)
    bad = 0
    for p in pairs:
        try:
            src, tgt = one(cur, p["file_sql"]), one(cur, p["target_sql"])
            ok = abs(src - tgt) <= float(p.get("tol", 0))
            note = None
        except Exception as e:  # noqa: BLE001 - câu SQL hỏng cũng phải thấy được, không im lặng
            src = tgt = 0.0
            ok, note = False, f"không chạy được: {type(e).__name__}: {str(e)[:150]}"
        lake.q(cur, "insert into iceberg.gov.recon_result values (?, current_timestamp, 'file->hien_thi', ?, ?, ?, ?, "
                    "null, null, null, null, ?, ?)",
               [run_id, f"{a.source}:{p['name']}", p.get("mo_ta", ""), int(round(src)), int(round(tgt)), "OK" if ok else "FAIL", note])
        print(f"[{'OK' if ok else 'LỆCH'}] {p['name']}: file={src:g} hiển thị={tgt:g}" + (f"  ({note})" if note else ""))
        bad += not ok
    print(f"{len(pairs) - bad}/{len(pairs)} phép đối chiếu khớp")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
