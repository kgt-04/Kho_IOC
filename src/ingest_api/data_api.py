"""API dữ liệu cho bên ngoài lấy (BE/app) qua gateway: GET /data/v1/<bộ dữ liệu>/... (chỉ đọc, chỉ stdlib).

  /data/v1/<ds>/manifest                       phiên bản, danh sách bảng, số dòng, etag, cột
  /data/v1/<ds>/tables/<id>?format=ndjson|json|csv&limit=&offset=    dữ liệu HIỆN TẠI của bảng (ETag, 304 nếu không đổi)
  /data/v1/<ds>/changes?since=<version>        chỉ phần THAY ĐỔI sau phiên bản đó: {tables: {id: {added: [...], removed: [_row_id]}}}
Xác thực: Authorization: Bearer <mã> cấp ở cổng quản trị với nguồn `api:<ds>` (mã tải file lên KHÔNG đọc được API này và ngược lại).
Dữ liệu là bản xuất do analytics_sync ghi ở DATA_DIR/export/<ds>/ (đã bỏ cột liên hệ). Mọi lần gọi ghi nhật ký kèm mã.
"""
import csv
import io
import json
import os
import re
from urllib.parse import parse_qs, urlsplit

import file_store as store
import token_store

EXPORT = os.path.join(token_store.DATA, "export")
DATASET = re.compile(r"^[a-z0-9_]{1,40}$")
TABLE = re.compile(r"^[a-z0-9_.]{1,100}$")
MAX_LIMIT = 5000


def datasets() -> list:
    try:
        return sorted(d for d in os.listdir(EXPORT) if DATASET.match(d) and os.path.isfile(os.path.join(EXPORT, d, "manifest.json")))
    except OSError:
        return []


def _manifest(ds: str) -> dict:
    with open(os.path.join(EXPORT, ds, "manifest.json"), encoding="utf-8") as f:
        return json.load(f)


def _send(h, code, body, ctype="application/json", extra=None):
    data = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode()
    h.send_response(code)
    h.send_header("Content-Type", f"{ctype}; charset=utf-8")
    h.send_header("Content-Length", str(len(data)))
    h.send_header("Cache-Control", "private, no-cache")
    for k, v in (extra or {}).items():
        h.send_header(k, str(v))
    h.end_headers()
    h.wfile.write(data)


def _auth(h, ds):
    scheme, _, token = h.headers.get("Authorization", "").partition(" ")
    token_id, rec = token_store.lookup(token.strip()) if scheme == "Bearer" and token else (None, None)
    if not rec:
        return token_id, 401, "thiếu hoặc sai mã truy cập"
    if rec["revoked"]:
        return token_id, 403, "mã truy cập đã bị thu hồi"
    if rec["source"] != f"api:{ds}":
        return token_id, 403, f"mã này không có quyền với bộ dữ liệu '{ds}'"
    return token_id, None, None


def _rows(ds, tid):
    with open(os.path.join(EXPORT, ds, "tables", f"{tid}.ndjson"), encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def handle(h) -> None:
    url = urlsplit(h.path)
    parts = url.path.removeprefix("/data/v1").strip("/").split("/")
    q = {k: v[0] for k, v in parse_qs(url.query).items()}
    ds = parts[0] if parts and DATASET.match(parts[0]) else None
    if not ds or ds not in datasets():
        return _send(h, 404, {"status": "rejected", "reason": "không có bộ dữ liệu này"})
    token_id, code, reason = _auth(h, ds)
    meta = {"source": f"api:{ds}", "token_id": token_id, "action": url.path[:80]}
    if code:
        store.log(**meta, status="denied", reason=reason)
        return _send(h, code, {"status": "denied", "reason": reason})
    man, what = _manifest(ds), "/".join(parts[1:2])
    if what == "manifest" and len(parts) == 2:
        store.log(**meta, status="served")
        return _send(h, 200, man, extra={"X-Dataset-Version": man["version"]})
    if what == "tables" and len(parts) == 3 and TABLE.match(parts[2]) and parts[2] in man["tables"]:
        return table(h, ds, parts[2], man, q, meta)
    if what == "changes" and len(parts) == 2:
        return changes(h, ds, man, q, meta)
    _send(h, 404, {"status": "rejected", "reason": "không có đường dẫn này"})


def table(h, ds, tid, man, q, meta):
    info, etag = man["tables"][tid], '"' + man["tables"][tid]["etag"] + '"'
    if h.headers.get("If-None-Match") == etag and "limit" not in q and "offset" not in q:
        store.log(**meta, status="not_modified")
        return _send(h, 304, b"", extra={"ETag": etag})
    try:
        limit, offset = min(int(q.get("limit", MAX_LIMIT)), MAX_LIMIT), max(int(q.get("offset", 0)), 0)
    except ValueError:
        return _send(h, 400, {"status": "rejected", "reason": "limit/offset phải là số"})
    rows, fmt = _rows(ds, tid)[offset:offset + limit], q.get("format", "ndjson")
    extra = {"ETag": etag, "X-Dataset-Version": man["version"], "X-Table-Rows": info["rows"]}
    store.log(**meta, status="served", rows=len(rows))
    if fmt == "json":
        return _send(h, 200, {"table": tid, "version": info["version"], "total": info["rows"], "offset": offset, "rows": rows}, extra=extra)
    if fmt == "csv":
        cols = ["_row_id"] + [c["name"] for c in info["columns"]]
        out = io.StringIO()
        w = csv.writer(out)
        w.writerow(cols)
        for r in rows:
            w.writerow(["" if r.get(c) is None else r[c] for c in cols])
        return _send(h, 200, ("\ufeff" + out.getvalue()).encode("utf-8"), "text/csv", extra)
    if fmt != "ndjson":
        return _send(h, 400, {"status": "rejected", "reason": "format phải là ndjson, json hoặc csv"})
    _send(h, 200, "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows).encode(), "application/x-ndjson", extra)


def changes(h, ds, man, q, meta):
    try:
        since = int(q.get("since", ""))
    except ValueError:
        return _send(h, 400, {"status": "rejected", "reason": "cần ?since=<số phiên bản> (lấy từ manifest.version)"})
    out = {}
    for tid, info in man["tables"].items():
        if info["version"] <= since:
            continue
        d = os.path.join(EXPORT, ds, "changes", tid)
        vers = sorted(int(f[:-5]) for f in os.listdir(d) if f.endswith(".json")) if os.path.isdir(d) else []
        need = [v for v in vers if v > since]
        if not need:      # bảng đã đổi nhưng nhật ký thay đổi đã bị dọn: bên nhận phải tải lại cả bảng
            store.log(**meta, status="served", reason="full_reload")
            return _send(h, 410, {"status": "gone", "reason": f"phiên bản {since} quá cũ cho bảng {tid}: tải lại toàn bộ bảng", "full_reload": True, "version": man["version"]})
        added, removed = {}, set()
        for v in need:                                       # gộp các phiên bản theo thứ tự thành thay đổi ròng
            with open(os.path.join(d, f"{v}.json"), encoding="utf-8") as f:
                c = json.load(f)
            for rid in c["removed"]:
                if added.pop(rid, None) is None:             # vừa thêm trong khoảng này rồi bỏ: không còn gì để báo
                    removed.add(rid)
            for r in c["added"]:
                if r["_row_id"] in removed:                  # bị bỏ rồi thêm lại đúng nội dung cũ: coi như không đổi
                    removed.discard(r["_row_id"])
                else:
                    added[r["_row_id"]] = r
        out[tid] = {"version": info["version"], "added": list(added.values()), "removed": sorted(removed)}
    store.log(**meta, status="served", reason=f"changes since {since}: {len(out)} bảng")
    _send(h, 200, {"dataset": ds, "since": since, "version": man["version"], "tables": out}, extra={"X-Dataset-Version": man["version"]})
