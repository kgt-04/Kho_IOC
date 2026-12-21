#!/usr/bin/env python3
"""Tiến trình nạp cho run_crawl_flow.py (luồng đủ: raw -> silver dbt -> kiểm -> xóa). Đọc lệnh JSON từng dòng từ stdin, trả "KQ {...}".

  {"cmd":"load","db_id":..,"db_name":..,"folder":..}   nạp mọi bảng của 1 CSDL vào iceberg.raw.ext_analytics__* (GIỮ lại để dbt đọc)
  {"cmd":"count","ids":[id8..],"models":[..]}           đếm dòng silver của các CSDL đó
  {"cmd":"purge","ids":[id8..],"models":[..]}           xóa dòng silver của các CSDL đó (không giữ dữ liệu)
  {"cmd":"drop_raw","tables":[..]}                      xóa bảng raw đã nạp
  {"cmd":"drop_silver"}                                 xóa mọi bảng iceberg.crawl_silver
  {"cmd":"ping"} | {"cmd":"verify_clean"} | {"cmd":"clean_orphans"}   kiểm Trino / kiểm sót dữ liệu / xóa file S3 mồ côi
Cố ý KHÔNG ghi gov.ingest_log/recon_result (hàng chục nghìn lần ghi sẽ làm phình metadata Iceberg).
"""
import json
import re
import sys
from pathlib import Path

import crawl_flow_clean as clean
import lakehouse_writer as lake
from crawl_names import model_name, raw_table
from pii_content_scan import ColumnScan
from testcdc_loader import load_table


def ids_sql(ids):
    return ", ".join("'" + i.replace("'", "") + "'" for i in ids)


def handle(cur, cmd):
    kind = cmd["cmd"]
    if kind == "load":
        out = {"tables": [], "rows_file": 0, "rows_loaded": 0, "errors": [], "pii_suspects": {}}
        for path in sorted(Path(cmd["folder"]).glob("tables/*/rows.jsonl.gz")):
            name = raw_table(cmd["db_name"], cmd["db_id"], path.parent.name)
            try:
                scan = ColumnScan()
                a, b = load_table(cur, path, f'iceberg.raw."{name}"', keep=True, append=name in out["tables"], scan=scan)
                out["pii_suspects"].update({f"{path.parent.name}.{c}": v for c, v in scan.suspects().items()})
                if name not in out["tables"]:
                    out["tables"].append(name)
                out["rows_file"] += a
                out["rows_loaded"] += b
            except Exception as e:  # noqa: BLE001
                out["errors"].append(f"{path.parent.name}: {type(e).__name__}: {str(e)[:140]}")
        return out
    if kind in ("count", "purge"):
        total, missing, by_id = 0, [], {}
        for m in cmd["models"]:
            try:
                if kind == "count":
                    for i, c in lake.q(cur, f'select csdl_id, count(*) from iceberg.crawl_silver."{m}" where csdl_id in ({ids_sql(cmd["ids"])}) group by 1'):
                        total, by_id[i] = total + c, by_id.get(i, 0) + c
                else:
                    lake.q(cur, f'delete from iceberg.crawl_silver."{m}" where csdl_id in ({ids_sql(cmd["ids"])})')
            except Exception:  # noqa: BLE001 - model lỗi nên chưa có bảng
                missing.append(m)
        return {"rows": total, "missing": missing, "by_id": by_id}
    if kind == "drop_raw":
        for t in cmd["tables"]:
            lake.q(cur, f'drop table if exists iceberg.raw."{t}"')
        return {"dropped": len(cmd["tables"])}
    if kind == "drop_raw_orphans":   # bảng raw của lô bị ngắt giữa chừng (tên có id8 sau tên CSDL)
        names = [r[0] for r in lake.q(cur, "select table_name from iceberg.information_schema.tables where table_schema = 'raw' "
                                           "and table_name like 'ext\\_analytics\\_\\_%' escape '\\'")
                 if re.search(r"_[0-9a-f]{8}__", r[0])]
        for t in names:
            lake.q(cur, f'drop table if exists iceberg.raw."{t}"')
        return {"dropped": len(names)}
    if kind == "ping":                 # Trino còn trả lời không (kiểm trước mỗi lô)
        return {"ok": lake.q(cur, "select 1")[0][0] == 1}
    if kind == "verify_clean":         # còn bảng/file crawl nào sót không (kể cả file vật lý mồ côi trên S3)
        return clean.verify(cur, lake.q)
    if kind == "clean_orphans":        # xóa thư mục S3 không còn bảng nào trỏ tới
        return clean.clean(cur, lake.q)
    if kind == "drop_silver":
        names = [r[0] for r in lake.q(cur, "select table_name from iceberg.information_schema.tables where table_schema = 'crawl_silver'")]
        for t in names:
            lake.q(cur, f'drop table if exists iceberg.crawl_silver."{t}"')
        return {"dropped": len(names)}
    return {"errors": [f"lệnh lạ: {kind}"]}


def main():
    cur = lake.connect().cursor()
    lake.q(cur, "create schema if not exists iceberg.crawl_silver")
    for line in sys.stdin:
        try:
            result = handle(cur, json.loads(line))
        except Exception as e:  # noqa: BLE001
            result = {"errors": [f"{type(e).__name__}: {str(e)[:200]}"]}
        print("KQ " + json.dumps(result, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
