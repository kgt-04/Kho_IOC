"""Hàm dữ liệu cho UI (chỉ đọc crawl.sqlite ở chế độ ro). Không bao giờ trả token ra ngoài."""
import gzip
import json
import re
import shutil
import sqlite3
import time
from contextlib import closing
from itertools import islice

import config
import token_util

DB_ID_RE = re.compile(r"^[0-9a-fA-F-]{36}$")


class ApiError(Exception):
    def __init__(self, code, msg):
        super().__init__(msg)
        self.code, self.msg = code, msg


def crawl_ro():
    if not config.DB_PATH.exists():
        raise ApiError(404, "Chưa có data/crawl.sqlite — hãy chạy job đầu tiên")
    c = sqlite3.connect(f"file:{config.DB_PATH}?mode=ro", uri=True, timeout=10)
    c.row_factory = sqlite3.Row
    return c


def _q(sql, args=()):
    try:
        with closing(crawl_ro()) as c:
            return [dict(r) for r in c.execute(sql, args).fetchall()]
    except sqlite3.OperationalError as e:
        raise ApiError(503, f"crawl.sqlite đang bận: {e}")


def token_info():
    """Chỉ trả hạn dùng (đọc lại .env mỗi lần để thấy token mới)."""
    tok = token_util.read_env_token()
    if not tok:
        return {"present": False}
    c = token_util.jwt_claims(tok)
    if not c:
        return {"present": True, "valid": False, "error": "Token không đúng định dạng JWT"}
    exp = c.get("exp")
    auto = bool(token_util.read_env("CRAWL_REFRESH_TOKEN") and token_util.read_env("CRAWL_USERNAME"))
    return {"present": True, "valid": True, "exp": exp, "iat": c.get("iat"), "auto_refresh": auto,
            "remaining": int(exp - time.time()) if exp else None}


def overview(jobs):
    try:
        total = _q("SELECT COUNT(*) n FROM nodes WHERE kind='DATABASE'")[0]["n"]
        groups = _q("SELECT COUNT(*) n FROM nodes WHERE kind!='DATABASE'")[0]["n"]
        ck = {r["status"]: r["n"] for r in _q(
            "SELECT status, COUNT(*) n FROM task_state WHERE task='db' GROUP BY status")}
    except ApiError as e:
        if e.code != 404:   # chưa có crawl.sqlite (mới xoá dữ liệu / chưa chạy job)
            raise
        total = groups = 0
        ck = {}
    return {"total_dbs": total, "groups": groups, "checkpoint": ck,
            "results": jobs.result_stats(), "token": token_info(),
            "storage": {"mode": config.STORAGE_MODE, "rows_dir": str(config.ROWS_DIR),
                        "free_gb": round(shutil.disk_usage(config.DATA_DIR if config.DATA_DIR.exists() else ".").free / 1e9, 1),
                        "min_free_gb": config.MIN_FREE_GB, "max_data_gb": config.MAX_DATA_GB}}


def db_list(jobs, q="", status="", limit=50, offset=0):
    limit = max(1, min(limit, 200))
    if status:
        return {"items": jobs.results(status, q, limit, offset)}
    like = f"%{q}%"
    rows = _q("SELECT n.id db_id, n.name name, p.name parent FROM nodes n "
              "LEFT JOIN nodes p ON p.id=n.parent_id WHERE n.kind='DATABASE' "
              "AND (n.name LIKE ? OR n.id LIKE ?) ORDER BY n.name LIMIT ? OFFSET ?",
              (like, like, limit, offset))
    res = jobs.results_by_ids([r["db_id"] for r in rows])
    for r in rows:
        x = res.get(r["db_id"])
        r.update(status=x["status"] if x else None, message=x["message"] if x else None,
                 rows_got=x["rows_got"] if x else None)
    return {"items": rows}


def _read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def check_id(db_id):
    if not DB_ID_RE.match(db_id):
        raise ApiError(400, "db_id không hợp lệ")


def db_detail(jobs, db_id):
    check_id(db_id)
    base = config.RAW_DIR / "db" / db_id
    node = _q("SELECT n.id, n.name, p.name parent FROM nodes n LEFT JOIN nodes p ON p.id=n.parent_id "
              "WHERE n.id=?", (db_id,))
    if not node:
        raise ApiError(404, "Không có CSDL này trong cây")
    sizes = {}
    for f in (config.ROWS_DIR / "db" / db_id / "tables").glob("*/rows.jsonl*"):
        sizes[f.parent.name] = f.stat().st_size
    return {"node": node[0], "result": jobs.result(db_id), "summary": _read_json(base / "summary.json"),
            "info": _read_json(base / "info.json"), "file_sizes": sizes, "storage_mode": config.STORAGE_MODE,
            "events": jobs.events(db_id=db_id, min_level="INFO", limit=300)}


MAX_VIEW_ROWS, MAX_CELL = 200, 300
TABLE_RE = re.compile(r"^[\w.$-]{1,128}$")


def _clip(row):
    """Cắt ô quá dài (và object/array lồng nhau -> chuỗi) để payload nhỏ."""
    if not isinstance(row, dict):
        return row
    out = {}
    for k, v in row.items():
        if isinstance(v, (dict, list)):
            v = json.dumps(v, ensure_ascii=False)
        if isinstance(v, str) and len(v) > MAX_CELL:
            v = f"{v[:MAX_CELL]}… (+{len(v) - MAX_CELL} ký tự)"
        out[k] = v
    return out


def _stored_file(db_id, table):
    for base in (config.ROWS_DIR, config.RAW_DIR):
        for name in ("rows.jsonl", "rows.jsonl.gz"):
            f = base / "db" / db_id / "tables" / table / name
            if f.is_file():
                return f


def _live_client():
    from client import ApiClient
    tok = token_util.read_env_token()
    if not tok or token_util.is_expired(tok):
        raise ApiError(401, "Token trống hoặc đã hết hạn — bấm 'Đổi token' để cập nhật")
    c = ApiClient(token=tok)
    c.should_stop = lambda: True   # UI không được chờ token (khác job nền)
    return c


def _live(fn):
    c = _live_client()
    try:
        return fn(c)
    except ApiError:
        raise
    except Exception as e:  # noqa: BLE001
        if type(e).__name__ == "AuthError":
            raise ApiError(401, "Token bị từ chối (401) — cập nhật token mới")
        raise ApiError(502, f"Lỗi khi gọi site: {type(e).__name__}: {e}")
    finally:
        c.close()


def live_tables(db_id):
    """Danh sách bảng lấy trực tiếp từ site (không cần crawl, không ghi đĩa)."""
    check_id(db_id)
    body = {"keywords": None, "sorts": [], "active": None, "dataType": None}
    items = _live(lambda c: list(c.paged("tables", {"db_id": db_id}, body)))[:500]
    return {"items": [{"table": t["tableName"], "rows_on_ui": t.get("totalRecords"),
                       "dataType": t.get("dataType")} for t in items]}


def table_rows(db_id, table, offset=0, limit=50):
    """Xem dòng theo trang. Ưu tiên file đã lưu; không có thì lấy trực tiếp từ site (chỉ đọc)."""
    check_id(db_id)
    limit, offset = max(1, min(limit, MAX_VIEW_ROWS)), max(0, offset)
    base = config.RAW_DIR / "db" / db_id
    known = {t["table"]: t for t in (_read_json(base / "summary.json") or {}).get("tables", [])}
    f = _stored_file(db_id, table) if table in known else None
    if f:
        opener = gzip.open if f.suffix == ".gz" else open
        with opener(f, "rt", encoding="utf-8") as fh:
            rows = [_clip(json.loads(ln)) for ln in islice(fh, offset, offset + limit)]
        t = known[table]
        return {"source": "file", "rows": rows, "offset": offset, "limit": limit,
                "total": t.get("rows_crawled") if t.get("rows_crawled") is not None else t.get("rows_on_ui")}
    if not TABLE_RE.match(table):
        raise ApiError(400, "Tên bảng không hợp lệ")
    page = offset // limit
    body = {"dateRange": {"startTime": 0, "endTime": 0}, "pageable": {"pageNumber": page, "pageSize": limit}}
    data = _live(lambda c: c.call("table_rows", {"db_id": db_id, "table": table}, body))
    return {"source": "live", "rows": [_clip(r) for r in data.get("content", [])], "offset": page * limit,
            "limit": limit, "total": data.get("totalElements") or known.get(table, {}).get("rows_on_ui")}


def index_summaries(jobs):
    """Nạp summary.json chưa có trong bảng results (CSDL crawl bởi tiến trình không có job)."""
    seen = jobs.result_ts()
    n = 0
    for f in (config.RAW_DIR / "db").glob("*/summary.json"):
        if seen.get(f.parent.name, 0) < f.stat().st_mtime:
            s = _read_json(f)
            if s and s.get("db_id"):
                jobs.save_result(s, None)
                n += 1
    return n


def set_credentials(body: dict):
    """Cập nhật token / refresh token / username vào .env (mỗi trường tuỳ chọn, có kiểm tra)."""
    vals = {}
    if body.get("token"):
        t = str(body["token"]).strip()
        if not token_util.JWT_RE.match(t) or not token_util.jwt_claims(t) or token_util.is_expired(t):
            raise ValueError("Token không hợp lệ hoặc đã hết hạn")
        vals["CRAWL_TOKEN"] = t
    if body.get("refresh_token"):
        t = str(body["refresh_token"]).strip()
        if not token_util.REFRESH_RE.match(t):
            raise ValueError("refresh_token không hợp lệ")
        vals["CRAWL_REFRESH_TOKEN"] = t
    if body.get("username"):
        u = str(body["username"]).strip()
        if not token_util.USER_RE.match(u):
            raise ValueError("username không hợp lệ")
        vals["CRAWL_USERNAME"] = u
    if not vals:
        raise ValueError("Không có trường nào để cập nhật")
    token_util.write_env(vals)
    return token_info()
