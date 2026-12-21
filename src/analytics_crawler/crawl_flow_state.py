"""Đường dẫn và trạng thái của luồng crawl: đọc kết quả đã chạy (bản ghi cuối của mỗi CSDL/lô thắng) và in báo cáo."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "data" / "crawl_flow"
RESULT = WORK / "ket-qua.jsonl"
BATCHES = WORK / "ket-qua-lo.jsonl"
PII_SUSPECTS = WORK / "pii-nghi-ngo.jsonl"


def latest(path):
    rows = map(json.loads, path.read_text(encoding="utf-8").splitlines()) if path.exists() else []
    return list({(x.get("id") or x.get("batch")): x for x in rows}.values())


def append(path, row):
    with path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(row, ensure_ascii=False) + "\n")


def report():
    r, b = latest(RESULT), latest(BATCHES)
    ok = [x for x in r if x["ok"]]
    print(f"CSDL: {len(r)} đã chạy, {len(ok)} đạt, {len(r) - len(ok)} cần chạy lại | lô: {len(b)}")
    print(f"dòng nạp raw: {sum(x.get('rows_loaded', 0) for x in r):,} | dòng ở silver (đối chiếu): {sum(x.get('silver_rows', 0) for x in b):,}")
    print(f"model chạy: {sum(x.get('models_ok', 0) for x in b)} đạt, {sum(x.get('models_err', 0) for x in b)} lỗi")
    for x in [x for x in r if not x["ok"]][:8]:
        print(f"  CẦN CHẠY LẠI {x['name'][:45]}: {x['why'][:120]}")
    pii = latest(PII_SUSPECTS) if PII_SUSPECTS.exists() else []
    if pii:
        print(f"cột nghi chứa dữ liệu cá nhân (chưa bị lọc theo tên, cần người rà): {len(pii)} -> {PII_SUSPECTS.name}")
