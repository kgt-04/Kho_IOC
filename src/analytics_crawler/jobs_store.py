"""Job + event log + kết quả từng CSDL. SQLite WAL riêng (data/jobs.sqlite),
tách khỏi crawl.sqlite để UI/log không tranh khoá với checkpoint của crawler."""
import json
import sqlite3
import threading
import time

import config

JOBS_DB = config.DATA_DIR / "jobs.sqlite"

SCHEMA = """
CREATE TABLE IF NOT EXISTS jobs(
  id TEXT PRIMARY KEY, kind TEXT, params TEXT, status TEXT, pid INTEGER,
  started REAL, finished REAL, updated REAL, total INTEGER DEFAULT 0,
  done INTEGER DEFAULT 0, counts TEXT DEFAULT '{}', current TEXT DEFAULT '[]', error TEXT);
CREATE TABLE IF NOT EXISTS events(
  id INTEGER PRIMARY KEY AUTOINCREMENT, ts REAL, job_id TEXT, level TEXT,
  step TEXT, db_id TEXT, msg TEXT);
CREATE INDEX IF NOT EXISTS ev_job ON events(job_id, id);
CREATE INDEX IF NOT EXISTS ev_db ON events(db_id, id);
CREATE TABLE IF NOT EXISTS results(
  db_id TEXT PRIMARY KEY, name TEXT, status TEXT, message TEXT,
  tables_n INTEGER, rows_ui INTEGER, rows_got INTEGER, job_id TEXT, ts REAL);
CREATE INDEX IF NOT EXISTS res_status ON results(status);
"""
JOB_FIELDS = {"kind", "params", "status", "pid", "started", "finished", "updated",
              "total", "done", "counts", "current", "error"}
LEVELS = {"DEBUG": 0, "INFO": 1, "WARNING": 2, "ERROR": 3, "CRITICAL": 3}


class JobsDb:
    def __init__(self, path=JOBS_DB):
        config.DATA_DIR.mkdir(parents=True, exist_ok=True)
        self.c = sqlite3.connect(path, timeout=30, check_same_thread=False)
        self.c.row_factory = sqlite3.Row
        self.c.execute("PRAGMA journal_mode=WAL")
        self.c.executescript(SCHEMA)
        self._lock = threading.Lock()

    def _w(self, sql, args=()):
        with self._lock:
            self.c.execute(sql, args)
            self.c.commit()

    def _r(self, sql, args=()):
        with self._lock:
            return [dict(r) for r in self.c.execute(sql, args).fetchall()]

    # ---- jobs
    def update_job(self, job_id, **f):
        """Upsert: tạo dòng job nếu chưa có, rồi cập nhật các trường (whitelist)."""
        f = {k: v for k, v in f.items() if k in JOB_FIELDS}
        with self._lock:
            self.c.execute("INSERT OR IGNORE INTO jobs(id) VALUES(?)", (job_id,))
            if f:
                sets = ",".join(f"{k}=?" for k in f)
                self.c.execute(f"UPDATE jobs SET {sets} WHERE id=?", (*f.values(), job_id))
            self.c.commit()

    def jobs(self, limit=50):
        return self._r("SELECT * FROM jobs ORDER BY started DESC, id DESC LIMIT ?", (limit,))

    def job(self, job_id):
        r = self._r("SELECT * FROM jobs WHERE id=?", (job_id,))
        return r[0] if r else None

    # ---- events
    def add_event(self, job_id, level, step, db_id, msg):
        self._w("INSERT INTO events(ts,job_id,level,step,db_id,msg) VALUES(?,?,?,?,?,?)",
                (time.time(), job_id, level, step, db_id, msg))

    def events(self, job_id=None, db_id=None, after=0, min_level="INFO", q=None, limit=500):
        where, args = ["id>?"], [after]
        if job_id:
            where.append("job_id=?"); args.append(job_id)
        if db_id:
            where.append("db_id=?"); args.append(db_id)
        lv = [k for k, v in LEVELS.items() if v >= LEVELS.get(min_level, 1)]
        where.append(f"level IN ({','.join('?' * len(lv))})"); args += lv
        if q:
            where.append("msg LIKE ?"); args.append(f"%{q}%")
        sql = f"SELECT * FROM events WHERE {' AND '.join(where)} ORDER BY id LIMIT ?"
        return self._r(sql, (*args, limit))

    # ---- results
    def save_result(self, res: dict, job_id=None):
        ts = res.get("tables") or []
        self._w("INSERT OR REPLACE INTO results VALUES(?,?,?,?,?,?,?,?,?)",
                (res["db_id"], res.get("name"), res["status"], res.get("message"), len(ts),
                 sum(t.get("rows_on_ui") or 0 for t in ts),
                 sum(t.get("rows_crawled") or 0 for t in ts), job_id, time.time()))

    def result(self, db_id):
        r = self._r("SELECT * FROM results WHERE db_id=?", (db_id,))
        return r[0] if r else None

    def results(self, status=None, q=None, limit=100, offset=0):
        where, args = ["1=1"], []
        if status:
            where.append("status=?"); args.append(status)
        if q:
            where.append("(name LIKE ? OR db_id LIKE ?)"); args += [f"%{q}%"] * 2
        return self._r(f"SELECT * FROM results WHERE {' AND '.join(where)} "
                       f"ORDER BY ts DESC LIMIT ? OFFSET ?", (*args, limit, offset))

    def results_by_ids(self, ids):
        if not ids:
            return {}
        rows = self._r(f"SELECT * FROM results WHERE db_id IN ({','.join('?' * len(ids))})", ids)
        return {r["db_id"]: r for r in rows}

    def result_stats(self):
        rows = self._r("SELECT status, COUNT(*) n, SUM(rows_got) rows_got, SUM(rows_ui) rows_ui "
                       "FROM results GROUP BY status")
        return {r["status"]: r for r in rows}

    def result_ts(self):
        return {r["db_id"]: r["ts"] for r in self._r("SELECT db_id, ts FROM results")}


def parse_json(s, default):
    try:
        return json.loads(s) if s else default
    except ValueError:
        return default
