"""Đối chiếu: số bản ghi/bảng ở danh sách bảng (UI) vs số dòng crawl thực tế; tổng CSDL vs cây."""
import csv
import sys

from storage import Store


def report(out="data/report.csv"):
    s = Store()
    rows = s.db.execute("""
        SELECT t.db_id, t.table_name, t.row_count,
               COALESCE(r.rows_fetched, 0), COALESCE(r.status, 'not_crawled')
        FROM db_tables t
        LEFT JOIN task_state r ON r.task='table_rows' AND r.key = t.db_id || '/' || t.table_name
    """).fetchall()
    bad = 0
    with open(out, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(["db_id", "table", "rows_on_ui", "rows_crawled", "status", "match"])
        for r in rows:
            match = (r[2] == r[3]) if r[4] == "done" else ""
            bad += (match is False)
            w.writerow([*r, match])
    q = lambda sql: s.db.execute(sql).fetchone()[0]
    n_tree = q("SELECT COUNT(*) FROM nodes WHERE kind='DATABASE'")
    n_done = q("SELECT COUNT(*) FROM task_state WHERE task='db' AND status='done'")
    n_fail = q("SELECT COUNT(*) FROM task_state WHERE status='failed'")
    print(f"CSDL trong cây: {n_tree} | đã crawl: {n_done} | lỗi: {n_fail} | "
          f"bảng: {len(rows)} | lệch số dòng: {bad} -> {out}")


if __name__ == "__main__":
    report(*sys.argv[1:])
