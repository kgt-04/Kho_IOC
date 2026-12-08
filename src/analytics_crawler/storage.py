"""SQLite (thread-safe qua lock) lưu metadata + checkpoint; raw JSON ra file."""
import json
import sqlite3
import threading

import config

SCHEMA = """
CREATE TABLE IF NOT EXISTS nodes(
  id TEXT PRIMARY KEY, parent_id TEXT, name TEXT, kind TEXT, raw TEXT);
CREATE TABLE IF NOT EXISTS dbs(
  db_id TEXT PRIMARY KEY, name TEXT, total_records INTEGER, total_tables INTEGER, total_size INTEGER);
CREATE TABLE IF NOT EXISTS db_tables(
  db_id TEXT, table_name TEXT, row_count INTEGER, size_bytes INTEGER, raw TEXT,
  PRIMARY KEY(db_id, table_name));
CREATE TABLE IF NOT EXISTS task_state(
  task TEXT, key TEXT, status TEXT, error TEXT, rows_fetched INTEGER DEFAULT 0,
  PRIMARY KEY(task, key));
"""


class Store:
    def __init__(self):
        config.DATA_DIR.mkdir(parents=True, exist_ok=True)
        config.RAW_DIR.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(config.DB_PATH, check_same_thread=False, timeout=30)
        self.db.executescript(SCHEMA)
        self._lock = threading.Lock()

    def _exec(self, sql, args=()):
        with self._lock:
            self.db.execute(sql, args)
            self.db.commit()

    def save_raw(self, rel: str, obj):
        p = config.RAW_DIR / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps(obj, ensure_ascii=False, indent=1), encoding="utf-8")

    def upsert_node(self, id_, parent_id, name, kind, raw):
        self._exec("INSERT OR REPLACE INTO nodes VALUES(?,?,?,?,?)",
                   (str(id_), parent_id, name, kind, json.dumps(raw, ensure_ascii=False)))

    def upsert_db(self, db_id, name, total_records, total_tables, total_size):
        self._exec("INSERT OR REPLACE INTO dbs VALUES(?,?,?,?,?)",
                   (db_id, name, total_records, total_tables, total_size))

    def upsert_table(self, db_id, name, rows, size, raw):
        self._exec("INSERT OR REPLACE INTO db_tables VALUES(?,?,?,?,?)",
                   (db_id, name, rows, size, json.dumps(raw, ensure_ascii=False)))

    def is_done(self, task, key) -> bool:
        with self._lock:
            r = self.db.execute("SELECT status FROM task_state WHERE task=? AND key=?",
                                (task, key)).fetchone()
        return bool(r and r[0] == "done")

    def mark(self, task, key, status, error=None, rows=0):
        self._exec("INSERT OR REPLACE INTO task_state VALUES(?,?,?,?,?)",
                   (task, key, status, error, rows))
