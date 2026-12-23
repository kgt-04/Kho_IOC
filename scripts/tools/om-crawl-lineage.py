#!/usr/bin/env python3
"""Lineage (bảng + CỘT) cho dữ liệu crawl: raw.ext_analytics__<csdl>_<id8>__<bảng>  ->  crawl_silver.an_<bảng>. Idempotent.

  python3 scripts/tools/om-crawl-lineage.py [--dry-run]

Macro dbt `crawl_union` gom mọi bảng raw cùng đuôi "__<bảng>" thành MỘT bảng silver `an_<bảng>`, khớp cột theo tên (bỏ cột kỹ thuật
"_*" và cột cá nhân, thêm csdl_id/csdl/nap_luc). Vì quy tắc là theo tên nên suy ra lineage thẳng từ tên bảng và cột trong OM, không cần
biên dịch 1.707 model (tránh gọi Trino hàng nghìn lần). Cột silver nào có trong bảng raw thì nối cột đó; cột cá nhân đã bị bỏ nên không nối.
"""
import importlib
import sys

sys.dont_write_bytecode = True
base = importlib.import_module("om-column-lineage")   # dùng lại put_edge / DRY
om = base.om
RAW, SILVER = "ioc-trino.iceberg.raw", "ioc-trino.iceberg.crawl_silver"
SKIP = {"csdl_id", "csdl", "nap_luc"}   # cột do macro thêm, không có ở raw


def main():
    silver = {t["name"]: t for t in om.listing(f"/tables?databaseSchema={SILVER}&fields=columns")}
    raws = {}
    for t in om.listing(f"/tables?databaseSchema={RAW}&fields=columns"):
        parts = t["name"].split("__")
        if t["name"].startswith("ext_analytics__") and len(parts) == 3:
            raws.setdefault(parts[2], []).append(t)
    stats = {"giữ nguyên": 0, "cập nhật": 0, "mới": 0}
    pairs = no_raw = 0
    for name, dst in sorted(silver.items()):
        srcs = raws.get(name[3:] if name.startswith("an_") else name, [])
        if not srcs:
            no_raw += 1
            continue
        dcols = {c["name"].lower(): c["fullyQualifiedName"] for c in dst.get("columns", []) if c["name"].lower() not in SKIP}
        for src in srcs:
            scols = {c["name"].lower(): c["fullyQualifiedName"] for c in src.get("columns", [])}
            cols = [{"fromColumns": [scols[c]], "toColumn": dcols[c]} for c in sorted(dcols) if c in scols]
            pairs += len(cols)
            base.put_edge(src, dst, "table", "table", cols, stats, "Gom theo tên bảng từ các bảng raw của nhiều CSDL (macro crawl_union).")
    print(f"silver crawl: {len(silver)} bảng, không có raw tương ứng: {no_raw}; cặp cột: {pairs}; cạnh: {stats}" + (" (DRY RUN)" if base.DRY else ""))


if __name__ == "__main__":
    main()
