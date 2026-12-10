"""1 CSDL: info + summary + danh sách bảng + schema + (tuỳ chọn) dòng. Chỉ đọc.
Mỗi bước ghi log có step/db_id để UI hiển thị (start, info, tables, schema, rows, result)."""
import gzip
import json
import logging
import time

import config
import disk_guard

log = logging.getLogger("database")


def _ev(db_id, step, msg, level=logging.INFO):
    log.log(level, msg, extra={"db_id": db_id, "step": step})


def crawl_database(client, store, db: dict, with_rows: bool = False, force: bool = False) -> dict:
    """Trả summary dict {status, message, tables...}. status SKIPPED nếu đã done và không --force."""
    db_id = db["id"]
    name = db.get("displayName") or db.get("name") or db_id
    if not force and store.is_done("db", db_id):
        return {"status": "SKIPPED", "db_id": db_id, "name": name}
    t0 = time.monotonic()
    _ev(db_id, "start", f"Bắt đầu: {name}")
    try:
        info = client.call("db_info", {"db_id": db_id})
        summary = client.call("db_summary", {"db_id": db_id})
        store.save_raw(f"db/{db_id}/info.json", {"info": info, "summary": summary})
        store.upsert_db(db_id, db.get("name"), info.get("totalRecords"),
                        summary.get("totalTables"), info.get("totalSize"))
        _ev(db_id, "info", f"info+summary: {summary.get('totalTables')} bảng, "
                           f"{summary.get('totalRecords')} dòng (theo UI), {info.get('totalSize')} byte")

        body = {"keywords": None, "sorts": [], "active": None, "dataType": None}
        tlist = list(client.paged("tables", {"db_id": db_id}, body))
        _ev(db_id, "tables", f"danh sách bảng: {len(tlist)} bảng")
        tables, failed = [], []
        for t in tlist:
            res = _crawl_table(client, store, db_id, t, with_rows)
            tables.append(res)
            if res.get("error"):
                failed.append(res["table"])

        result = _summarize(db_id, name, tables, failed, with_rows)
        store.save_raw(f"db/{db_id}/summary.json", result)
        store.mark("db", db_id, "failed" if failed else "done", error=", ".join(failed) or None)
        lvl = logging.INFO if result["status"] in ("OK", "EMPTY", "EMPTY_TABLES") else logging.WARNING
        _ev(db_id, "result", f"[{result['status']}] {result['message']} ({time.monotonic() - t0:.1f}s)", lvl)
        return result
    except Exception as e:  # noqa: BLE001
        if type(e).__name__ == "AuthError":
            raise
        log.error("CSDL %s lỗi: %s", name, e, extra={"db_id": db_id, "step": "error"}, exc_info=True)
        store.mark("db", db_id, "failed", error=str(e))
        return {"status": "ERROR", "db_id": db_id, "name": name, "message": str(e)}


def _crawl_table(client, store, db_id, t, with_rows) -> dict:
    tn = t["tableName"]
    store.upsert_table(db_id, tn, t.get("totalRecords"), t.get("tableSizeBytes"), t)
    res = {"table": tn, "rows_on_ui": t.get("totalRecords"), "rows_crawled": None}
    if t.get("dataType") != "STRUCTURED":  # phi cấu trúc: chỉ lấy metadata
        _ev(db_id, "schema", f"{tn}: dataType={t.get('dataType')} (không cấu trúc) -> chỉ lưu metadata")
        return res
    try:
        cols = list(client.paged("table_schema", {"db_id": db_id, "table": tn}, {}))
        store.save_raw(f"db/{db_id}/tables/{tn}/schema.json", cols)
        _ev(db_id, "schema", f"{tn}: {len(cols)} cột")
        if with_rows:
            t1 = time.monotonic()
            res["rows_crawled"] = _crawl_rows(client, db_id, tn, res["rows_on_ui"])
            store.mark("table_rows", f"{db_id}/{tn}", "done", rows=res["rows_crawled"])
            ok = res["rows_crawled"] == res["rows_on_ui"]
            _ev(db_id, "rows", f"{tn}: {res['rows_crawled']}/{res['rows_on_ui']} dòng "
                               f"({time.monotonic() - t1:.1f}s){'' if ok else ' — LỆCH số dòng'}",
                logging.INFO if ok else logging.WARNING)
    except Exception as e:  # noqa: BLE001
        if type(e).__name__ == "AuthError":
            raise
        res["error"] = str(e)
        log.error("bảng %s lỗi: %s", tn, e, extra={"db_id": db_id, "step": "table_error"})
    return res


def _summarize(db_id, name, tables, failed, with_rows) -> dict:
    total_ui = sum(t["rows_on_ui"] or 0 for t in tables)
    total_got = sum(t["rows_crawled"] or 0 for t in tables)
    if failed:
        status, msg = "PARTIAL", f"lỗi {len(failed)}/{len(tables)} bảng: {', '.join(failed)}"
    elif not tables:
        status, msg = "EMPTY", "CSDL không có bảng nào (chỉ lưu info)"
    elif total_ui == 0:
        status, msg = "EMPTY_TABLES", f"có {len(tables)} bảng nhưng 0 dòng dữ liệu"
    elif with_rows and total_got != total_ui:
        status, msg = "MISMATCH", f"lệch số dòng: giao diện {total_ui}, lấy được {total_got}"
    else:
        status, msg = "OK", f"{len(tables)} bảng, {total_ui} dòng" + ("" if with_rows else " (chưa lấy dòng)")
    return {"db_id": db_id, "name": name, "status": status, "message": msg, "tables": tables}


def rows_path(db_id, table):
    """Đường dẫn file dòng theo STORAGE_MODE (None nếu mode none)."""
    ext = {"full": "rows.jsonl", "gzip": "rows.jsonl.gz"}.get(config.STORAGE_MODE)
    return config.ROWS_DIR / f"db/{db_id}/tables/{table}/{ext}" if ext else None


def _crawl_rows(client, db_id, table, expected) -> int:
    """Stream từng trang; mode none chỉ đếm (không ghi đĩa) để vẫn đối chiếu được số dòng."""
    out, n = rows_path(db_id, table), 0
    body = {"dateRange": {"startTime": 0, "endTime": 0}}
    f = None
    if out:
        out.parent.mkdir(parents=True, exist_ok=True)
        f = (gzip.open(out, "wt", encoding="utf-8") if out.suffix == ".gz"
             else out.open("w", encoding="utf-8"))
    try:
        for row in client.paged("table_rows", {"db_id": db_id, "table": table}, body):
            if f:
                f.write(json.dumps(row, ensure_ascii=False) + "\n")
            n += 1
            if config.SAMPLE_ROWS and n >= config.SAMPLE_ROWS:
                break
            if n % 5000 == 0:
                _ev(db_id, "rows", f"{table}: đã lấy {n}/{expected} dòng...")
    finally:
        if f:
            f.close()
            disk_guard.add_written(out.stat().st_size)
    return n
