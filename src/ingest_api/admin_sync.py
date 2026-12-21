"""Tab Đồng bộ của cổng quản trị: đọc trạng thái/nhật ký do analytics_sync ghi (DATA_DIR/sync/state.sqlite, chỉ đọc) và nhận token mới.

Token lưu ở DATA_DIR/sync/token.json (0600) và KHÔNG bao giờ được trả ra ngoài; trang chỉ biết "còn bao nhiêu giờ".
"""
import base64
import json
import os
import re
import sqlite3
import time

import data_api
import file_store as store
import token_store

SYNC = os.path.join(token_store.DATA, "sync")
JWT = re.compile(r"^[\w-]+\.[\w-]+\.[\w-]+$")


def _exp(token: str):
    try:
        part = token.split(".")[1]
        return json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))).get("exp")
    except (IndexError, ValueError):
        return None


def token_info() -> dict:
    try:
        with open(os.path.join(SYNC, "token.json"), encoding="utf-8") as f:
            t = json.load(f)
    except (OSError, ValueError):
        t = {}
    exp = _exp(t.get("token", "")) if t.get("token") else None
    return {"co_token": bool(t.get("token")), "con_lai_gio": round((exp - time.time()) / 3600, 1) if exp else None,
            "co_refresh": bool(t.get("refresh_token") and t.get("username")), "luu_luc": t.get("saved_at"), "nguoi_luu": t.get("saved_by")}


def save_token(token: str, refresh: str, username: str, actor: str):
    token = (token or "").strip()
    if not JWT.match(token) or len(token) > 4000:
        return 400, {"status": "rejected", "reason": "token không đúng dạng JWT (3 phần cách nhau bằng dấu chấm)"}
    exp = _exp(token)
    if not exp or exp <= time.time():
        return 400, {"status": "rejected", "reason": "token đã hết hạn hoặc không đọc được hạn"}
    data = {}
    try:
        with open(os.path.join(SYNC, "token.json"), encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        pass
    data.update({"token": token, "saved_at": int(time.time()), "saved_by": actor})
    if refresh and username and re.match(r"^[\w.~+/=-]{8,4000}$", refresh.strip()) and re.match(r"^[\w.@-]{1,100}$", username.strip()):
        data.update({"refresh_token": refresh.strip(), "username": username.strip()})
    os.makedirs(SYNC, exist_ok=True)
    tmp = os.path.join(SYNC, "token.tmp")
    with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump(data, f)
    os.replace(tmp, os.path.join(SYNC, "token.json"))
    store.log(source="analytics_sync", token_id=None, status="sync_token_saved", reason=f"còn {round((exp - time.time()) / 3600, 1)} giờ", actor=actor)
    return 200, {"status": "saved", "con_lai_gio": round((exp - time.time()) / 3600, 1)}


def overview(limit: int = 150) -> dict:
    out = {"token": token_info(), "bang": [], "su_kien": [], "lan_chay": [], "tom_tat_24h": {}, "bo_du_lieu": []}
    for ds in data_api.datasets():
        m = data_api._manifest(ds)
        out["bo_du_lieu"].append({"ten": ds, "phien_ban": m["version"], "cap_nhat": m["updated_at"], "so_bang": len(m["tables"]), "so_dong": sum(t["rows"] for t in m["tables"].values())})
    try:
        db = sqlite3.connect(f"file:{os.path.join(SYNC, 'state.sqlite')}?mode=ro", uri=True, timeout=10)
        db.row_factory = sqlite3.Row
    except sqlite3.Error:
        return out
    changes = {}
    for r in db.execute("SELECT db_key, tbl, ts FROM events WHERE kind='changed' ORDER BY ts"):
        changes.setdefault((r["db_key"], r["tbl"]), []).append(r["ts"])
    for r in db.execute("SELECT * FROM table_state WHERE fingerprint != 'GONE' ORDER BY db_key, tbl"):
        ts = changes.get((r["db_key"], r["tbl"]), [])
        gaps = [(b - a) / 3600 for a, b in zip(ts, ts[1:])]
        out["bang"].append({"csdl": r["db_key"], "bang": r["tbl"], "dong": r["rows"], "kiem_cuoi": r["last_checked"], "doi_cuoi": r["last_changed"],
                            "khong_doi_lien_tiep": r["unchanged_checks"], "so_lan_doi": r["changes"], "gio_giua_2_lan_doi": round(sum(gaps) / len(gaps), 1) if gaps else None})
    out["lan_chay"] = [dict(r) for r in db.execute("SELECT run_id, mode, started, finished, status, checks, changes, note FROM runs ORDER BY started DESC LIMIT 12")]
    out["su_kien"] = [dict(r) for r in db.execute("SELECT ts, db_key, tbl, kind, msg FROM events WHERE kind NOT IN ('run_start') ORDER BY id DESC LIMIT ?", (limit,))]
    out["tom_tat_24h"] = {r[0]: r[1] for r in db.execute("SELECT kind, count(*) FROM events WHERE ts > ? GROUP BY kind", (int(time.time()) - 86400,))}
    return out
