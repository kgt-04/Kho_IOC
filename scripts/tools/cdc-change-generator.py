#!/usr/bin/env python3
"""Bộ sinh thay đổi cho sandbox CDC (pha 09) — đóng vai "ứng dụng" ghi vào ioc-cdc-sandbox.

Mỗi kịch bản chạy trong 1 giao dịch (psql --single-transaction) và in 1 dòng JSON kết quả:
  insert      thêm 1 biểu mới (form -> sheet -> rows -> cells) + N ô vào các dòng sẵn có
  update      sửa N ô (num_value/text_value) + vài sheet (status, updated_at_utc)
  delete      xóa N ô ngẫu nhiên + 1 biểu do kịch bản insert tạo (xóa dây chuyền sheet/row/cell)
  add-column  thêm cột report_form.cdc_ghi_chu (không DEFAULT) rồi ghi giá trị cho vài dòng + 1 dòng mới
  big-txn     1 giao dịch lớn: sửa N ô (mặc định 100 000) + xóa 1 sheet sẵn có (cascade row/cell)
  marker      sửa 1 dòng report_form với mã đánh dấu -> đo độ trễ đầu-cuối

Chỉ ghi SANDBOX (không bao giờ đụng ioc-laocai-pg18). Không cần thư viện ngoài: SQL gửi qua docker exec psql.
Dùng: python3 scripts/tools/cdc-change-generator.py <kịch bản> [--n N] [--seed S]
"""
import argparse
import json
import subprocess
import sys
import time
import uuid

SANDBOX = "ioc-cdc-sandbox"
DB = "ioc_cdc_sandbox"
TAG = "cdc_gen"  # mọi dữ liệu do bộ sinh tạo có tiền tố này -> dễ nhận biết


def psql(sql: str) -> str:
    """Chạy SQL trong 1 giao dịch; trả stdout (dạng -At). Lỗi -> thoát mã khác 0."""
    r = subprocess.run(
        ["docker", "exec", "-i", SANDBOX, "psql", "-U", "postgres", "-d", DB, "-v", "ON_ERROR_STOP=1",
         "--single-transaction", "-At", "-q"],
        input=sql, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"psql lỗi: {r.stderr.strip()}")
    return r.stdout.strip()


def counts_sql(label: str) -> str:
    # GET DIAGNOSTICS không dùng được ngoài plpgsql -> đếm bằng CTE trả về số dòng
    return f"select '{label}=' || count(*) from x;"


def sc_insert(n: int, seed: float) -> str:
    f, s, r = uuid.uuid4(), uuid.uuid4(), uuid.uuid4()
    code = f"{TAG}_{f.hex[:12]}"
    return f"""
select setseed({seed});
insert into report_form (id, code, display_code, name, dept_code, dept_name, group_code, group_name, period_type,
    base_period, is_free, sort_order, created_at_utc, updated_at_utc)
values ('{f}', '{code}', '{code}', 'Biểu thử CDC', 'CDC', 'Phòng thử CDC', 'CDC', 'Nhóm thử', 'NAM', '2026', false, 9999,
    now() at time zone 'utc', now() at time zone 'utc');
insert into report_sheet (id, form_id, period, current_version, status, source, row_version, created_at_utc, updated_at_utc)
values ('{s}', '{f}', '2026', 1, 'draft', '{TAG}', 1, now() at time zone 'utc', now() at time zone 'utc');
insert into report_row (id, sheet_id, version, ordinal, kind, level) values ('{r}', '{s}', 1, 1, 'data', 0);
insert into report_cell (id, row_id, col_key, num_value, text_value)
select gen_random_uuid(), '{r}', 'c' || g, round((random() * 1e6)::numeric, 6), 'ô ' || g from generate_series(1, 20) g;
with x as (
  insert into report_cell (id, row_id, col_key, num_value, text_value)
  select gen_random_uuid(), id, '{TAG}_' || substr(md5(random()::text), 1, 10), round((random() * 1000)::numeric, 6), null
  from (select id from report_row order by random() limit {n}) t
  returning 1)
{counts_sql('cells_inserted')}
"""


def sc_update(n: int, seed: float) -> str:
    return f"""
select setseed({seed});
with x as (
  update report_cell c set num_value = round((random() * 1e6)::numeric, 6), text_value = 'sửa ' || now()::text
  where c.id in (select id from report_cell order by random() limit {n}) returning 1)
{counts_sql('cells_updated')}
with x as (
  update report_sheet set status = 'submitted', updated_at_utc = now() at time zone 'utc', row_version = row_version + 1
  where id in (select id from report_sheet order by random() limit 5) returning 1)
{counts_sql('sheets_updated')}
"""


def sc_delete(n: int, seed: float) -> str:
    return f"""
select setseed({seed});
with x as (delete from report_cell where id in (select id from report_cell order by random() limit {n}) returning 1)
{counts_sql('cells_deleted')}
with x as (delete from report_form where id = (select id from report_form where code like '{TAG}%' order by created_at_utc limit 1)
           returning 1)
{counts_sql('forms_deleted_cascade')}
"""


def sc_add_column(n: int, seed: float) -> str:
    f = uuid.uuid4()
    code = f"{TAG}_{f.hex[:12]}"
    return f"""
select setseed({seed});
alter table report_form add column if not exists cdc_ghi_chu varchar(200);
with x as (update report_form set cdc_ghi_chu = 'ghi chú CDC ' || code, updated_at_utc = now() at time zone 'utc'
           where id in (select id from report_form order by random() limit {n}) returning 1)
{counts_sql('forms_updated_new_col')}
insert into report_form (id, code, display_code, name, dept_code, dept_name, group_code, group_name, period_type,
    base_period, is_free, sort_order, created_at_utc, updated_at_utc, cdc_ghi_chu)
values ('{f}', '{code}', '{code}', 'Biểu thử cột mới', 'CDC', 'Phòng thử CDC', 'CDC', 'Nhóm thử', 'NAM', '2026', false, 9998,
    now() at time zone 'utc', now() at time zone 'utc', 'dòng mới có cột mới');
select 'forms_inserted=1';
"""


def sc_big_txn(n: int, seed: float) -> str:
    return f"""
select setseed({seed});
with x as (update report_cell set num_value = coalesce(num_value, 0) + 1
           where id in (select id from report_cell order by id limit {n}) returning 1)
{counts_sql('cells_updated')}
with x as (delete from report_row where sheet_id = (
             select sheet_id from report_row group by sheet_id having count(*) between 50 and 500
             order by sheet_id limit 1) returning 1)
{counts_sql('rows_deleted_cascade')}
"""


def sc_marker(n: int, seed: float) -> str:
    return f"""
update report_form set lock_reason = '{TAG}_marker_{int(time.time() * 1000)}', updated_at_utc = now() at time zone 'utc'
where id = (select id from report_form order by id limit 1)
returning 'marker=' || lock_reason;
"""


SCENARIOS = {"insert": (sc_insert, 200), "update": (sc_update, 500), "delete": (sc_delete, 200),
             "add-column": (sc_add_column, 20), "big-txn": (sc_big_txn, 100_000), "marker": (sc_marker, 1)}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("scenario", choices=SCENARIOS)
    ap.add_argument("--n", type=int, help="số dòng tác động (mặc định theo kịch bản)")
    ap.add_argument("--seed", type=float, default=0.42)
    a = ap.parse_args()
    fn, default_n = SCENARIOS[a.scenario]
    t0 = time.time()
    out = psql(fn(a.n or default_n, a.seed))
    committed_ms = int(time.time() * 1000)
    stats = dict(line.split("=", 1) for line in out.splitlines() if "=" in line)
    print(json.dumps({"scenario": a.scenario, "stats": stats, "committed_at_ms": committed_ms,
                      "duration_s": round(time.time() - t0, 2)}, ensure_ascii=False))


if __name__ == "__main__":
    main()
