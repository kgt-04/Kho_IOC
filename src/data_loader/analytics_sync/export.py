"""Bản XUẤT dữ liệu để bên ngoài lấy qua gateway (/data/v1/...), ghi ở DATA_DIR/export/<bộ dữ liệu>/. Ghi ngay lúc đồng bộ (đã có dòng trong tay),
chỉ khi bảng thật sự đổi, nên ingest-api chỉ việc phục vụ file tĩnh có ETag.

  manifest.json              {version, updated_at, tables: {id: {rows, version, changed_at, etag, source_table, columns}}}
  tables/<id>.ndjson         các dòng HIỆN TẠI (mỗi dòng một JSON, có _row_id = băm dòng; cột kỹ thuật không xuất)
  changes/<id>/<version>.json  {version, added: [dòng], removed: [_row_id]}  (giữ KEEP_VERSIONS phiên bản gần nhất)

Mặc định BỎ cột liên hệ (số điện thoại, email) vì API mở cho bên ngoài: `export.exclude_contact` trong watchlist.json.
"""
import json
import os
import re
import time
from pathlib import Path

from . import lakeio

ROOT = Path(os.environ.get("DATA_DIR", "/data")) / "export"
KEEP_VERSIONS = 60
CONTACT = re.compile(r"dien_thoai|sdt|email|thu_dien_tu")


def table_id(alias: str, lake_name: str) -> str:
    """xd_chinh.ct_cuahangxangdau từ iceberg.raw."ext_sync__xd_chinh__ct_cuahangxangdau"."""
    return f"{alias}." + lake_name.split(f"ext_sync__{alias}__")[1].rstrip('"')


def _write(path: Path, text: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def manifest(group: str) -> dict:
    try:
        return json.loads((ROOT / group / "manifest.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"version": 0, "updated_at": None, "tables": {}}


def publish(group: str, alias: str, source_table: str, lake_name: str, rows: list, hashes: list, added: set, removed: list, exclude_contact: bool = True):
    """Xuất bảng sau khi đã ghi lakehouse thành công. added: tập _row_id mới; removed: danh sách _row_id bị bỏ. Trả phiên bản mới của bộ dữ liệu."""
    cols = lakeio.columns(rows) if rows else {}
    keep = {k: v for k, v in cols.items() if not (exclude_contact and CONTACT.search(v))}
    recs = [{"_row_id": h, **{v: r.get(k) for k, v in keep.items()}} for r, h in zip(rows, hashes)]
    m, tid = manifest(group), table_id(alias, lake_name)
    m["version"] += 1
    body = "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in recs)
    d = ROOT / group
    _write(d / "tables" / f"{tid}.ndjson", body)
    _write(d / "changes" / tid / f"{m['version']}.json", json.dumps({"version": m["version"], "added": [r for r in recs if r["_row_id"] in added], "removed": removed}, ensure_ascii=False))
    for old in sorted((d / "changes" / tid).glob("*.json"), key=lambda p: int(p.stem))[:-KEEP_VERSIONS]:
        old.unlink()
    import hashlib
    m["updated_at"] = int(time.time())
    m["tables"][tid] = {"rows": len(recs), "version": m["version"], "changed_at": m["updated_at"], "etag": hashlib.sha256(body.encode()).hexdigest()[:16],
                        "source_table": source_table, "columns": [{"name": v, "original": k} for k, v in keep.items()], "contact_columns_excluded": sorted(set(cols.values()) - set(keep.values()))}
    _write(d / "manifest.json", json.dumps(m, ensure_ascii=False, indent=1))
    return m["version"]
