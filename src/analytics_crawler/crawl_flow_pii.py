"""Ghi các cột nghi chứa dữ liệu cá nhân (theo NỘI DUNG ô) mà bộ lọc theo tên cột chưa bắt: pii-nghi-ngo.jsonl, chỉ có tên và tỷ lệ."""
import re

import yaml
from crawl_flow_state import PII_SUSPECTS, ROOT, append, latest

PROJECT = ROOT / "src" / "dbt_lakehouse" / "crawl_project" / "dbt_project.yml"


def dropped_by_name(column: str, tokens) -> bool:
    """Cùng luật với macro crawl_is_pii: mẫu khớp theo từng đoạn tên cột."""
    parts = column.lower().split("_")
    return any(parts[i:i + len(t)] == t for t in (tok.split("_") for tok in tokens) for i in range(len(parts) - len(t) + 1))


def record(suspects: dict, family: str) -> int:
    """suspects: {"<bảng>.<cột>": {kind, hits, seen}}. Bỏ cột đã bị lọc theo tên và cột đã ghi; trả số cột mới."""
    tokens = yaml.safe_load(PROJECT.read_text(encoding="utf-8"))["vars"]["pii_tokens"]
    known = {x["id"] for x in latest(PII_SUSPECTS)}
    new = 0
    for key, v in suspects.items():
        column = re.sub(r"^.*?\.", "", key)
        if key in known or dropped_by_name(column, tokens):
            continue
        append(PII_SUSPECTS, {"id": key, "family": family, **v, "share": round(v["hits"] / v["seen"], 2)})
        new += 1
    return new
