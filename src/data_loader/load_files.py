#!/usr/bin/env python3
"""Nạp file CSV/XLSX của 1 nguồn ngoài vào lakehouse (đi qua gateway về phía nguồn ở prod: WSO2).

  loader --source demo [--dir /data/samples/demo] [--purge]

Luồng mỗi thực thể (governance từng bước):
  (ADR-004: không còn tầng landing S3; file gốc nằm ở hộp SFTP tạm, mỗi dòng raw mang _source_file + _sha256)
  1. Đọc + kiểm tra HỢP ĐỒNG (/data/contracts/<nguồn>.yml) + quy tắc chất lượng (trùng/thiếu/lệch mã, quality_rules.py)\n     -> sai cứng: log 'rejected', raw giữ nguyên; lỗi mềm: vẫn nạp; mọi lỗi ghi gov.dq_violation (báo lại đơn vị: bao_loi_don_vi.py)
  2. Băm sha256 file; raw đã chứa đúng file (sha256 trùng)   -> log 'duplicate', không nạp lại
  3. Ghi THẲNG iceberg.raw.ext_<nguồn>__<thực_thể> qua Trino (schema-on-read, thêm _source_file, _sha256)
  4. Đối chiếu số dòng file ↔ bảng raw -> gov.recon_result; nhật ký -> gov.ingest_log
"""
import argparse
import csv
import logging
import os
import sys

import openpyxl
import yaml

import lakehouse_writer as lake
from contract_validation import normalize_name, normalize_value, validate_detailed
from quality_rules import check as quality_check, with_units

DATA = os.environ.get("DATA_DIR", "/data")
REF_DIR = os.environ.get("REF_DIR", f"{DATA}/reference")   # danh mục chuẩn để đối chiếu mã (data/reference/<tên>.csv)


def read_table(path, sheet=None):
    """Trả (columns đã chuẩn hóa, rows) — mọi giá trị là str."""
    if path.lower().endswith(".csv"):
        with open(path, newline="", encoding="utf-8-sig") as f:
            data = list(csv.reader(f))
    else:
        wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        data = [list(r) for r in wb[sheet or wb.sheetnames[0]].iter_rows(values_only=True)]
    if not data:
        return [], []
    cols = [normalize_name(c) for c in data[0]]
    width = len(cols)
    rows = [[normalize_value(c) for c in (list(r) + [None] * width)[:width]] for r in data[1:]
            if any(normalize_value(c) for c in r)]
    return cols, rows


def read_peer(directory, spec):
    """Đọc file của thực thể khác (để đối chiếu mã chéo giữa các file); None nếu không có/không đọc được."""
    if not spec or not os.path.exists(os.path.join(directory, spec["file"])):
        return None
    try:
        return read_table(os.path.join(directory, spec["file"]), spec.get("sheet"))
    except Exception:  # noqa: BLE001
        return None


def load_entity(cur, run_id, source, entity, spec, directory, provider=None, entities=None) -> bool:
    """Kiểm tra hợp đồng + quy tắc chất lượng, khử trùng, ghi raw, ghi nhật ký và lỗi (gov.dq_violation) cho 1 thực thể.

    Lỗi cứng (thiếu cột, ô bắt buộc rỗng, sai kiểu) và quy tắc có mức `reject` -> từ chối file, raw giữ nguyên.
    Quy tắc mức `warn` (trùng khóa, lệch mã, thiếu tỷ lệ) -> vẫn nạp, ghi lỗi để báo lại đơn vị cung cấp.
    """
    provider = provider or {}
    path = os.path.join(directory, spec["file"])
    if not os.path.exists(path):
        v = [{"line_no": 0, "rule": "thieu_file", "severity": "reject", "column": "", "value": "",
              "detail": f"không thấy file {spec['file']}", "unit_code": provider.get("code", ""), "unit_name": provider.get("name", "")}]
        lake.replace_violations(cur, run_id, source, entity, spec["file"], None, v)
        lake.log_ingest(cur, run_id, source, entity, spec["file"], None, None, 0, "rejected",
                        f"không thấy file {spec['file']} trong {directory}")
        print(f"TỪ CHỐI  {entity:<8} không thấy file {spec['file']}")
        return False
    digest = lake.sha256_of(path)
    try:
        cols, rows = read_table(path, spec.get("sheet"))
    except Exception as e:  # noqa: BLE001 - file hỏng/sai định dạng cũng phải báo lại đơn vị
        msg = f"không đọc được file: {type(e).__name__}: {str(e)[:150]}"
        lake.replace_violations(cur, run_id, source, entity, spec["file"], digest,
                                [{"line_no": 0, "rule": "sai_hop_dong", "severity": "reject", "column": "", "value": "", "detail": msg,
                                  "unit_code": provider.get("code", ""), "unit_name": provider.get("name", "")}])
        lake.log_ingest(cur, run_id, source, entity, spec["file"], digest, None, 0, "rejected", msg)
        print(f"TỪ CHỐI  {entity:<8} {spec['file']}: {msg}")
        return False
    hard = with_units(validate_detailed(entity, cols, rows, spec.get("required", {}), spec.get("optional", {})), cols, rows, spec, provider)
    soft = [] if any(v["rule"] == "thieu_cot" for v in hard) else quality_check(
        entity, cols, rows, spec, REF_DIR, provider, peers=lambda e: read_peer(directory, (entities or {}).get(e)))
    found = hard + soft
    lake.replace_violations(cur, run_id, source, entity, spec["file"], digest, found)   # luôn là trạng thái của file mới nhất
    rejects = [v for v in found if v["severity"] == "reject"]
    if rejects:
        lines = [f"[{entity}] dòng {v['line_no']}: {v['detail']}" for v in rejects[:20]]
        if len(rejects) > 20:
            lines.append(f"... (còn {len(rejects) - 20} lỗi khác, xem gov.dq_violation)")
        lake.log_ingest(cur, run_id, source, entity, spec["file"], digest, None, len(rows), "rejected", "\n".join(lines))
        print(f"TỪ CHỐI  {entity:<8} {spec['file']}:\n  " + "\n  ".join(lines))
        return False
    note = f"{len(found)} cảnh báo chất lượng" if found else None
    if lake.loaded_sha(cur, source, entity) == digest:
        lake.log_ingest(cur, run_id, source, entity, spec["file"], digest, None, len(rows), "duplicate", note)
        print(f"BỎ QUA   {entity:<8} {spec['file']}: raw đã chứa đúng file này (sha256 trùng)")
        return True
    table = lake.write_table(cur, source, entity, cols, rows, spec["file"], run_id, digest)
    ok = lake.reconcile_rows(cur, run_id, table, f"file:{spec['file']}", len(rows))
    lake.log_ingest(cur, run_id, source, entity, spec["file"], digest, None, len(rows), "loaded" if ok else "recon_fail", note)
    print(f"ĐÃ NẠP   {entity:<8} {spec['file']}: {len(rows)} dòng -> {table} (đối chiếu {'OK' if ok else 'FAIL'})"
          + (f"; {len(found)} cảnh báo chất lượng" if found else ""))
    return ok


def load_source(source, directory) -> bool:
    contract = yaml.safe_load(open(f"{DATA}/contracts/{source}.yml", encoding="utf-8"))
    provider = contract.get("provider") or {}
    conn = lake.connect()
    cur, run_id = conn.cursor(), lake.new_run_id()
    lake.ensure_gov(cur)
    results = [load_entity(cur, run_id, source, e, spec, directory, provider, contract["entities"]) for e, spec in contract["entities"].items()]
    return all(results)

def purge(source):
    cur = lake.connect().cursor()
    for (t,) in lake.q(cur, f"show tables from iceberg.raw like 'ext\\_{source}\\_\\_%' escape '\\'"):
        lake.q(cur, f'drop table iceberg.raw."{t}"')
        print("đã xóa iceberg.raw." + t)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True)
    ap.add_argument("--dir")
    ap.add_argument("--purge", action="store_true", help="xóa mọi bảng raw của nguồn này (file nguồn không bị đụng)")
    a = ap.parse_args()
    if a.purge:
        purge(a.source)
        sys.exit(0)
    sys.exit(0 if load_source(a.source, a.dir or f"{DATA}/inbox/{a.source}") else 1)
