"""Trạng thái và nhật ký đồng bộ: SQLite ở DATA_DIR/sync/state.sqlite (+ events.jsonl). Trang quản trị gateway đọc chính file này.

Mỗi lần kiểm đều ghi sự kiện, KỂ CẢ khi dữ liệu không đổi (yêu cầu: không đổi cũng phải có nhật ký).
kind: run_start, run_end, unchanged, changed, content_same, baseline, table_new, table_dropped, structure_changed, db_missing,
      db_resolved, token_expired, error, export, export_skipped.
"""
import json
import os
import sqlite3
import time
from pathlib import Path

DIR = Path(os.environ.get("DATA_DIR", "/data")) / "sync"
DB = DIR / "state.sqlite"
SCHEMA = """
CREATE TABLE IF NOT EXISTS runs(run_id TEXT PRIMARY KEY, mode TEXT, started INTEGER, finished INTEGER, status TEXT, checks INTEGER DEFAULT 0, changes INTEGER DEFAULT 0, note TEXT);
CREATE TABLE IF NOT EXISTS events(id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER, run_id TEXT, db_key TEXT, tbl TEXT, kind TEXT, msg TEXT, detail TEXT);
CREATE INDEX IF NOT EXISTS ev_ts ON events(ts);
CREATE TABLE IF NOT EXISTS table_state(db_key TEXT, tbl TEXT, fingerprint TEXT, content_hash TEXT, rows INTEGER, last_checked INTEGER, last_changed INTEGER,
  last_fetched INTEGER, unchanged_checks INTEGER DEFAULT 0, changes INTEGER DEFAULT 0, PRIMARY KEY(db_key, tbl));
CREATE TABLE IF NOT EXISTS lake_names(db_key TEXT, tbl TEXT, lake_name TEXT, PRIMARY KEY(db_key, tbl));
CREATE TABLE IF NOT EXISTS row_hashes(db_key TEXT, tbl TEXT, row_hash TEXT, first_seen INTEGER, deleted INTEGER DEFAULT 0, PRIMARY KEY(db_key, tbl, row_hash));
"""


def connect(readonly: bool = False) -> sqlite3.Connection:
    DIR.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(f"file:{DB}?mode=ro", uri=True, timeout=30) if readonly else sqlite3.connect(DB, timeout=30)
    db.row_factory = sqlite3.Row
    if not readonly:
        db.execute("PRAGMA journal_mode=WAL")
        db.executescript(SCHEMA)
    return db


class State:
    def __init__(self, run_id: str):
        self.db, self.run_id = connect(), run_id

    def log(self, kind: str, msg: str, db_key: str = "", tbl: str = "", **detail):
        row = (int(time.time()), self.run_id, db_key, tbl, kind, msg, json.dumps(detail, ensure_ascii=False))
        self.db.execute("INSERT INTO events(ts,run_id,db_key,tbl,kind,msg,detail) VALUES(?,?,?,?,?,?,?)", row)
        self.db.commit()
        with open(DIR / "events.jsonl", "a", encoding="utf-8") as f:
            f.write(json.dumps(dict(zip(("ts", "run_id", "db_key", "tbl", "kind", "msg", "detail"), row)), ensure_ascii=False) + "\n")

    def table(self, db_key, tbl):
        r = self.db.execute("SELECT * FROM table_state WHERE db_key=? AND tbl=?", (db_key, tbl)).fetchone()
        return dict(r) if r else None

    def tables(self, db_key):
        return {r["tbl"]: dict(r) for r in self.db.execute("SELECT * FROM table_state WHERE db_key=?", (db_key,))}

    def touch(self, db_key, tbl, **f):
        """Cập nhật/tạo trạng thái bảng; unchanged_checks=None nghĩa là tăng 1, 0 là đặt lại."""
        cur = self.table(db_key, tbl) or {"fingerprint": None, "content_hash": None, "rows": None, "last_changed": None, "last_fetched": None,
                                          "unchanged_checks": 0, "changes": 0}
        cur.update({k: v for k, v in f.items() if k != "unchanged_checks"})
        cur["unchanged_checks"] = cur["unchanged_checks"] + 1 if f.get("unchanged_checks", 0) is None else f.get("unchanged_checks", cur["unchanged_checks"])
        cur["last_checked"] = int(time.time())
        self.db.execute("INSERT OR REPLACE INTO table_state(db_key,tbl,fingerprint,content_hash,rows,last_checked,last_changed,last_fetched,unchanged_checks,changes) "
                        "VALUES(?,?,?,?,?,?,?,?,?,?)", (db_key, tbl, cur["fingerprint"], cur["content_hash"], cur["rows"], cur["last_checked"], cur["last_changed"],
                                                        cur["last_fetched"], cur["unchanged_checks"], cur["changes"]))
        self.db.commit()

    def lake_name(self, db_key, tbl, wanted: str) -> str:
        """Tên bảng lakehouse CỐ ĐỊNH cho mỗi bảng nguồn. Hai bảng nguồn chỉ khác hoa/thường (tk_XangDau và tk_xangdau) cùng ra một tên
        đã làm bảng này xóa nhầm dòng của bảng kia: bảng đến sau được thêm hậu tố băm của tên gốc, và tên đã gán không bao giờ đổi."""
        r = self.db.execute("SELECT lake_name FROM lake_names WHERE db_key=? AND tbl=?", (db_key, tbl)).fetchone()
        if r:
            return r[0]
        taken = {x[0] for x in self.db.execute("SELECT lake_name FROM lake_names WHERE db_key=?", (db_key,))}
        name = wanted if wanted not in taken else wanted[:-1] + "_" + __import__("hashlib").md5(tbl.encode()).hexdigest()[:4] + '"'
        self.db.execute("INSERT INTO lake_names VALUES(?,?,?)", (db_key, tbl, name))
        self.db.commit()
        return name

    def hashes(self, db_key, tbl) -> set:
        return {r[0] for r in self.db.execute("SELECT row_hash FROM row_hashes WHERE db_key=? AND tbl=? AND deleted=0", (db_key, tbl))}

    def apply_hashes(self, db_key, tbl, added, removed):
        now = int(time.time())
        self.db.executemany("INSERT OR REPLACE INTO row_hashes(db_key,tbl,row_hash,first_seen,deleted) VALUES(?,?,?,?,0)", [(db_key, tbl, h, now) for h in added])
        self.db.executemany("UPDATE row_hashes SET deleted=1 WHERE db_key=? AND tbl=? AND row_hash=?", [(db_key, tbl, h) for h in removed])
        self.db.commit()

    def run_start(self, mode):
        self.db.execute("INSERT OR REPLACE INTO runs(run_id,mode,started,status) VALUES(?,?,?,'running')", (self.run_id, mode, int(time.time())))
        self.db.commit()

    def run_end(self, status, checks, changes, note=""):
        self.db.execute("UPDATE runs SET finished=?, status=?, checks=?, changes=?, note=? WHERE run_id=?", (int(time.time()), status, checks, changes, note, self.run_id))
        self.db.commit()
