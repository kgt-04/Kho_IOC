"""Xoá dữ liệu đã crawl. CLI: python purge.py [--db ID] [--rows-only] --yes
Mặc định xoá TOÀN BỘ dữ liệu thô (data/raw + ROWS_DIR) và checkpoint; --rows-only chỉ xoá file dòng
(giữ schema/summary/checkpoint). --db giới hạn trong 1 CSDL."""
import argparse
import shutil

import config
from storage import Store
from web.api import check_id


def purge_db(db_id: str, rows_only: bool = False) -> int:
    """Xoá dữ liệu 1 CSDL; trả số byte giải phóng."""
    check_id(db_id)
    freed = 0
    for base in {config.RAW_DIR, config.ROWS_DIR}:
        d = base / "db" / db_id
        if not d.exists():
            continue
        targets = list(d.glob("tables/*/rows.jsonl*")) if rows_only else [d]
        for t in targets:
            freed += sum(f.stat().st_size for f in ([t] if t.is_file() else t.rglob("*")) if f.is_file())
            shutil.rmtree(t) if t.is_dir() else t.unlink()
    if not rows_only:
        s = Store()
        s.db.execute("DELETE FROM task_state WHERE key=? OR key LIKE ?", (db_id, f"{db_id}/%"))
        s.db.execute("DELETE FROM dbs WHERE db_id=?", (db_id,))
        s.db.execute("DELETE FROM db_tables WHERE db_id=?", (db_id,))
        s.db.commit()
    return freed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--db"); ap.add_argument("--rows-only", action="store_true")
    ap.add_argument("--yes", action="store_true", help="xác nhận xoá")
    a = ap.parse_args()
    if not a.yes:
        raise SystemExit("Thêm --yes để xác nhận xoá.")
    ids = [a.db] if a.db else [p.name for p in (config.RAW_DIR / "db").glob("*")]
    freed = sum(purge_db(i, a.rows_only) for i in ids)
    print(f"Đã xoá dữ liệu {len(ids)} CSDL, giải phóng {freed / 1e6:.1f}MB")


if __name__ == "__main__":
    main()
