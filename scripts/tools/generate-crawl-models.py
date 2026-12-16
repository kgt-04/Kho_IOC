#!/usr/bin/env python3
"""Sinh file model dbt cho MỌI loại bảng trên trang analytics (mỗi tên bảng một model gọi macro crawl_union).

  python3 scripts/tools/generate-crawl-models.py        # đọc data/crawl/tables.jsonl (scan_tables.py), ghi crawl_project/models/silver/
Chạy lại an toàn: ghi đè các file sinh, xóa file của tên bảng không còn. Chỉ ghi file có dấu hiệu "-- sinh tự động".
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "data_loader"))
from crawl_names import model_name, table_slug  # noqa: E402

OUT = ROOT / "src" / "dbt_lakehouse" / "crawl_project" / "models" / "silver"
MARK = "-- sinh tự động bởi scripts/tools/generate-crawl-models.py, đừng sửa tay\n"


def main():
    seen = {}
    for line in (ROOT / "data" / "crawl" / "tables.jsonl").read_text(encoding="utf-8").splitlines():
        r = json.loads(line)
        if "table" in r:
            seen.setdefault(table_slug(r["table"]), set()).add(r["table"])
    OUT.mkdir(parents=True, exist_ok=True)
    keep = set()
    for slug_, names in sorted(seen.items()):
        path = OUT / f"{model_name(slug_)}.sql"
        keep.add(path.name)
        path.write_text(MARK + f"-- gom bảng: {', '.join(sorted(names))[:200]}\n{{{{ crawl_union('{slug_}') }}}}\n", encoding="utf-8")
    for old in OUT.glob("an_*.sql"):
        if old.name not in keep and old.read_text(encoding="utf-8").startswith(MARK):
            old.unlink()
    print(f"đã sinh {len(keep)} model ({sum(len(v) > 1 for v in seen.values())} tên có nhiều cách viết hoa/thường gộp lại)")


if __name__ == "__main__":
    main()
