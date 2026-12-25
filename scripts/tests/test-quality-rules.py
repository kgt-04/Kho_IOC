#!/usr/bin/env python3
"""Test offline quy tắc chất lượng file nguồn (trùng, thiếu, lệch mã) + báo cáo theo đơn vị. Không cần Trino.

Chạy trong container (có openpyxl, pyyaml):
  docker cp scripts/tests/test-quality-rules.py ioc-airflow:/tmp/ && docker exec -e PYTHONPATH=/opt/loader -e DATA=/data ioc-airflow /opt/venv/bin/python /tmp/test-quality-rules.py
Hoặc trên máy chủ nếu có openpyxl, pyyaml: python scripts/tests/test-quality-rules.py
"""
import os
import sys
import tempfile
from collections import Counter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA = os.environ.get("DATA", os.path.join(ROOT, "data"))
sys.path.insert(0, os.environ.get("LOADER", os.path.join(ROOT, "src", "data_loader")))
os.environ.setdefault("DATA_DIR", DATA)

import openpyxl  # noqa: E402
import yaml  # noqa: E402

import bao_loi_don_vi as bl  # noqa: E402
import quality_rules as qr  # noqa: E402
from contract_validation import validate, validate_detailed  # noqa: E402

FAILS = []


def expect(name, cond, extra=""):
    print(("ĐẠT " if cond else "LỖI ") + name + (f"  {extra}" if extra and not cond else ""))
    if not cond:
        FAILS.append(name)


REF = os.path.join(DATA, "reference")
PROV = {"code": "DM", "name": "Demo Department"}

# --- 1. Quy tắc trên dữ liệu trong bộ nhớ ---
cols = ["ma", "ten", "dv"]
rows = [["A", "x", "DM"], ["a ", "y", "DM"], ["B", "z", "ZZ"], ["C", "", "DM"]]
v = qr.check("t", cols, rows, {"key": ["ma"], "reference": {"dv": "don_vi"}, "completeness": {"ten": 0.9}, "min_rows": 10}, REF, PROV)
c = Counter(x["rule"] for x in v)
expect("trùng khóa không phân biệt hoa/thường và khoảng trắng ('A' và 'a ')", c["trung_khoa"] == 1, str(c))
expect("lệch mã đúng 1 dòng (ZZ)", c["lech_ma"] == 1 and any(x["value"] == "ZZ" and x["line_no"] == 4 for x in v), str(c))
expect("thiếu tỷ lệ: cột ten 75% < 90%", c["thieu_ty_le"] == 1, str(c))
expect("ít dòng: 4 < 10 và mặc định là reject", any(x["rule"] == "it_dong" and x["severity"] == "reject" for x in v))
expect("trùng/lệch mã/thiếu tỷ lệ mặc định là warn", all(x["severity"] == "warn" for x in v if x["rule"] in ("trung_khoa", "lech_ma", "thieu_ty_le")))
v2 = qr.check("t", cols, rows, {"key": ["ma"], "severity": {"trung_khoa": "reject"}}, REF, PROV)
expect("ghi đè mức độ: trung_khoa=reject", v2 and v2[0]["severity"] == "reject")
v3 = qr.check("t", cols, rows, {"reference": {"dv": {"list": "don_vi", "severity": "reject"}}}, REF, PROV)
expect("danh mục dạng đầy đủ severity=reject", v3 and v3[0]["severity"] == "reject")
v4 = qr.check("t", ["ma"], [["A"], ["B"]], {"reference": {"ma": {"entity": "peer", "column": "k"}}}, REF, PROV, peers=lambda e: (["k"], [["A"]]))
expect("đối chiếu mã chéo giữa file: B không có trong peer.k", len(v4) == 1 and v4[0]["value"] == "B", str(v4))
v5 = qr.check("t", ["ma"], [["B"]], {"reference": {"ma": {"entity": "peer", "column": "k"}}}, REF, PROV, peers=lambda e: None)
expect("file đối chiếu không có thì bỏ qua (lỗi đã báo ở thực thể kia)", v5 == [])
vu = qr.check("t", ["ma", "dv"], [["A", "XX"], ["B", ""]], {"reference": {"dv": "don_vi"}, "unit": {"code": "dv"}}, REF, PROV)
expect("đơn vị lấy từ cột unit của dòng lỗi", vu and vu[0]["unit_code"] == "XX")
vp = qr.check("t", ["ma", "dv"], [["A", ""], ["A", ""]], {"key": ["ma"]}, REF, PROV)
expect("không có cột unit thì dùng đơn vị cung cấp mặc định", vp and vp[0]["unit_code"] == "DM")
big = qr.check("t", ["ma"], [["A"]] * (qr.CAP_PER_RULE + 50), {"key": ["ma"]}, REF, PROV)
expect("giới hạn số dòng lỗi lưu và có dòng tổng kết", len(big) == qr.CAP_PER_RULE + 1 and big[-1]["line_no"] == 0, str(len(big)))

# --- 2. Lỗi hợp đồng cấu trúc (validate_detailed) và tương thích validate cũ ---
det = validate_detailed("e", ["a", "b"], [["1", ""], ["x", "2"]], {"a": "int", "b": "text"}, {})
expect("validate_detailed: ô rỗng + sai kiểu", {d["rule"] for d in det} == {"thieu_bat_buoc", "sai_kieu"} and det[0]["line_no"] == 2, str(det))
expect("validate_detailed: thiếu cột", validate_detailed("e", ["a"], [], {"a": "int", "z": "text"}, {})[0]["rule"] == "thieu_cot")
old = validate("e", ["a"], [["x"]] * 25, {"a": "int"}, {})
expect("validate cũ vẫn dừng ở 20 lỗi", len(old) == 21 and old[-1].startswith("..."), str(len(old)))

# --- 3. Bộ file mẫu SẠCH phải không có lỗi; bộ file CỐ Ý SAI phải bắt đúng ---
contract = yaml.safe_load(open(os.path.join(DATA, "contracts", "demo.yml"), encoding="utf-8"))
import load_files as lf  # noqa: E402  (cần trino; chỉ dùng read_table/read_peer)


def run(directory):
    ents = contract["entities"]
    out = {}
    for e, spec in ents.items():
        cols_, rows_ = lf.read_table(os.path.join(directory, spec["file"]), spec.get("sheet"))
        hard = qr.with_units(validate_detailed(e, cols_, rows_, spec.get("required", {}), spec.get("optional", {})), cols_, rows_, spec, contract["provider"])
        soft = [] if any(x["rule"] == "thieu_cot" for x in hard) else qr.check(
            e, cols_, rows_, spec, REF, contract["provider"], peers=lambda n: lf.read_peer(directory, ents.get(n)))
        out[e] = hard + soft
    return out


clean = run(os.path.join(DATA, "samples", "demo"))
expect("bộ mẫu sạch (samples/demo): 0 lỗi", all(not x for x in clean.values()), str({k: len(x) for k, x in clean.items()}))
bad = run(os.path.join(DATA, "samples", "demo_loi"))
cb = {e: Counter(x["rule"] for x in xs) for e, xs in bad.items()}
expect("demo_loi.forms: 1 trùng khóa + 2 lệch mã (đơn vị XX, kỳ fortnight)", cb["forms"]["trung_khoa"] == 1 and cb["forms"]["lech_ma"] == 2, str(cb["forms"]))
expect("demo_loi.sheets: trùng khóa, mã biểu lạ, trạng thái lạ, thiếu tỷ lệ người trình",
       cb["sheets"]["trung_khoa"] == 1 and cb["sheets"]["lech_ma"] == 2 and cb["sheets"]["thieu_ty_le"] == 1, str(cb["sheets"]))
expect("demo_loi.values: mã biểu không có trong file forms mới (DM-01-2 vẫn có, nên 0 lỗi)", not bad["values"], str(cb["values"]))
expect("đơn vị XX được gán cho dòng lỗi riêng của nó", any(x["unit_code"] == "XX" for x in bad["forms"]))

# --- 4. Báo cáo theo đơn vị ---
allv = []
for e, xs in bad.items():
    for x in xs:
        allv.append({"source": "demo", "entity": e, "file": contract["entities"][e]["file"], "sha256": "t", "line_no": x["line_no"],
                     "rule": x["rule"], "severity": x["severity"], "column_name": x["column"], "value": x["value"],
                     "detail": x["detail"], "unit_code": x["unit_code"], "unit_name": x["unit_name"]})
with tempfile.TemporaryDirectory() as tmp:
    made = bl.generate(openpyxl, allv, tmp, "demo")
    units = {m[0] for m in made}
    expect("báo cáo cho từng đơn vị có lỗi (DM, XX)", units == {"DM", "XX"}, str(units))
    for unit, _, n, rej, path, _sha in made:
        wb = openpyxl.load_workbook(path)
        expect(f"xlsx {unit} có sheet Tóm tắt + Chi tiết và {n} dòng chi tiết", wb.sheetnames == ["Tóm tắt", "Chi tiết"] and wb["Chi tiết"].max_row == n + 1,
               str((wb.sheetnames, wb["Chi tiết"].max_row, n)))
        expect(f"csv {unit} đi kèm", os.path.exists(path[:-5] + ".csv"))
    expect("có file tổng hợp", os.path.exists(os.path.join(tmp, "demo", "_tong-hop_demo.xlsx")))
    made2 = bl.generate(openpyxl, [x for x in allv if x["unit_code"] == "DM"], tmp, "demo")
    expect("đơn vị hết lỗi thì báo cáo cũ bị xóa (chỉ giữ bản mới nhất)", not os.path.isdir(os.path.join(tmp, "demo", "XX")) and len(made2) == 1)
    made3 = bl.generate(openpyxl, [], tmp, "demo")
    expect("không còn lỗi nào: không còn thư mục đơn vị", made3 == [] and not os.path.isdir(os.path.join(tmp, "demo", "DM")))

print(f"\n{'TẤT CẢ ĐẠT' if not FAILS else 'CÓ LỖI: ' + str(len(FAILS))}")
sys.exit(1 if FAILS else 0)
