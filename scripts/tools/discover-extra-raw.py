#!/usr/bin/env python3
"""Khám phá phần nguồn ioc_laocai CHƯA vào lakehouse và sinh:
  - scripts/tools/lakehouse-extra-raw.json   : schema -> bảng cần nạp raw, cột bị loại (cá nhân/bí mật), schema biểu phẳng (kho), bảng cố ý bỏ qua + lý do
  - infra/postgres/grant-extra-schemas.sql   : GRANT SELECT theo CỘT cho dwh_reader (chỉ cột không bị loại), idempotent
Một bộ quy tắc duy nhất cho cả hai nên model dbt (select_except) và quyền luôn khớp nhau.
Chạy lại sau mỗi lần nạp dump mới:  python3 scripts/tools/discover-extra-raw.py   (chỉ ĐỌC Postgres nguồn)
Sau đó: psql ... -f infra/postgres/grant-extra-schemas.sql ; python3 scripts/tools/generate-dbt-lakehouse-raw.py
"""
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("legacy", ROOT / "scripts" / "tools" / "generate-dbt-raw-layer.py")
legacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(legacy)
RAW_TABLES, BIEU_KHO = legacy.RAW_TABLES, list(legacy.BIEU_KHO)

# Cột bị loại: định danh, liên hệ và bí mật của cá nhân (so khớp tên cột, chữ thường)
PII_COL = re.compile(
    r"cccd|cmnd|dinh_danh|so_dien_thoai|dien_thoai|(^|_)sdt($|_)|phone|mobile|email|thu_dien_tu|(^|_)fax($|_)|"
    r"ho_ten|ho_va_ten|hoten|full_?name|user_?name|ten_dang_nhap|(^|_)nguoi_|ten_chu|chu_(co_so|so_huu|dau_tu|ho|tai_khoan)|"
    r"password|passwd|hash|salt|secret|token|(^|_)otp($|_)|api_?key|private_key|credential|"
    r"ngay_sinh|so_nha|dia_chi_(thuong|tam)|so_tai_khoan|ip_address|user_agent|avatar|anh_dai_dien|(^|_)geoip", re.I)
# Bảng bỏ nguyên bảng (bí mật / phiên đăng nhập / bản sao lưu tạm / tệp nhị phân), kèm lý do
SKIP_TABLE = [
    (re.compile(r"(^|_)(token|tokens|secret|secrets|session|sessions|password|credential|credentials|otp|keyring|key_ring|data_protection|api_key|apikey|refresh)(_|$)", re.I), "bí mật hoặc phiên đăng nhập"),
    (re.compile(r"^_?bk_|_bk_|^_?bak_|(^|_)bak($|_)|_backup|_tmp($|_)|^tmp_|^temp_", re.I), "bảng sao lưu hoặc tạm"),
    (re.compile(r"^asxh_", re.I), "dữ liệu cá nhân công dân (an sinh xã hội)"),
    (re.compile(r"_tep$|^platform_file$|^tu_minh_chung$|^minh_chung$", re.I), "tệp đính kèm (nhị phân, không phải dữ liệu thống kê)"),
    (re.compile(r"^(platform_setting|platform_provisioning|provisioning_request|report_datasource|report_form_target|report_target_log|"
                r"org_unit_admin|xh_tai_khoan|ioc_user_home_page|ioc_user_site_xem_them|report_query_run|report_form_query)$", re.I),
     "cấu hình hệ thống, kết nối nguồn hoặc tài khoản (có thể chứa địa chỉ, khóa, thông tin đăng nhập)"),
    (re.compile(r"(^|_)(log|nhat_ky)$|^app_log$|^report_log$|_nhat_ky$", re.I), "nhật ký hoạt động (có thể chứa dữ liệu cá nhân trong nội dung)"),
    (re.compile(r"^(__efmigrationshistory|aspnetuserlogins|aspnetuserclaims|aspnetroleclaims|aspnetusertokens|aspnetusers)$", re.I), "kỹ thuật ASP.NET hoặc tài khoản người dùng"),
]
SKIP_SCHEMA = {"pg_catalog", "information_schema", "pg_toast"}


def q(sql: str) -> list[list[str]]:
    out = subprocess.run(["docker", "exec", "-e", "PGOPTIONS=-c default_transaction_read_only=on", "ioc-laocai-pg18", "psql", "-U", "postgres",
                          "-d", "ioc_laocai", "-At", "-F", "\t", "-c", sql], check=True, capture_output=True, text=True).stdout
    return [line.split("\t") for line in out.splitlines() if line]


def main() -> None:
    cols = {}
    for s, t, c, typ in q("""select c.table_schema, c.table_name, c.column_name, c.data_type from information_schema.columns c
        join pg_tables p on p.schemaname = c.table_schema and p.tablename = c.table_name
        where c.table_schema not in ('pg_catalog','information_schema','pg_toast') order by 1, 2, c.ordinal_position"""):
        cols.setdefault((s, t), []).append((c, typ))
    covered = {(s, t.lower()) for s, ts in RAW_TABLES.items() for t in ts}
    kho_schemas = {f"ioc_{k}_bieu" for k in BIEU_KHO}
    extra: dict[str, list[str]] = {}
    exclude: dict[str, list[str]] = {}
    skipped: list[dict] = []
    new_kho: set[str] = set()
    grants: dict[str, dict[str, list[str]]] = {}
    for (s, t), cl in cols.items():
        m = re.fullmatch(r"ioc_([a-z0-9]+)_bieu", s)
        if m and s not in kho_schemas and s != "ioc_dieu_hanh":
            new_kho.add(m.group(1))          # schema biểu phẳng mới: đi theo luồng bieu_phang (unpivot), không nạp từng bảng
            continue
        if s in kho_schemas or (s, t.lower()) in covered:
            continue
        reason = next((why for rx, why in SKIP_TABLE if rx.search(t)), None)
        if reason:
            skipped.append({"bang": f"{s}.{t}", "ly_do": reason})
            continue
        drop = [c for c, typ in cl if PII_COL.search(c) or typ == "bytea"]
        keep = [c for c, _ in cl if c not in drop]
        if not keep:
            skipped.append({"bang": f"{s}.{t}", "ly_do": "mọi cột đều là cá nhân hoặc nhị phân"})
            continue
        extra.setdefault(s, []).append(t)
        if drop:
            exclude[f"{s}.{t}"] = drop
        grants.setdefault(s, {})[t] = keep
    out = {"schemas": {s: sorted(ts) for s, ts in sorted(extra.items())}, "bieu_kho_moi": sorted(new_kho),
           "exclude": dict(sorted(exclude.items())), "bo_qua": sorted(skipped, key=lambda x: x["bang"])}
    (ROOT / "scripts" / "tools" / "lakehouse-extra-raw.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    sql = ["-- SINH TỰ ĐỘNG bởi scripts/tools/discover-extra-raw.py: quyền CHỈ ĐỌC theo CỘT cho dwh_reader trên phần nguồn mở rộng.",
           "-- Cột cá nhân, bí mật và nhị phân KHÔNG được cấp. Chạy: docker exec -i ioc-laocai-pg18 psql -U postgres -d ioc_laocai -v ON_ERROR_STOP=1 -f - < file này", "BEGIN;"]
    for s, tabs in sorted(grants.items()):
        sql.append(f'GRANT USAGE ON SCHEMA "{s}" TO dwh_reader;')
        for t, keep in sorted(tabs.items()):
            sql.append(f'GRANT SELECT ({", ".join(chr(34) + c + chr(34) for c in keep)}) ON "{s}"."{t}" TO dwh_reader;')
    for k in sorted(new_kho):
        sql.append(f'GRANT USAGE ON SCHEMA "ioc_{k}_bieu" TO dwh_reader;')
        sql.append(f'GRANT SELECT ON ALL TABLES IN SCHEMA "ioc_{k}_bieu" TO dwh_reader;')
    sql.append("COMMIT;")
    (ROOT / "infra" / "postgres" / "grant-extra-schemas.sql").write_text("\n".join(sql) + "\n", encoding="utf-8")
    print(f"schema mở rộng: {len(extra)} | bảng: {sum(len(v) for v in extra.values())} | bảng có cột bị loại: {len(exclude)} | "
          f"kho biểu phẳng mới: {sorted(new_kho)} | bỏ qua: {len(skipped)}")


if __name__ == "__main__":
    main()
