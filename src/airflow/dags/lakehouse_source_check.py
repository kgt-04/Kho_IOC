"""Kiểm tra nguồn trước khi nạp raw (task `kiem_tra_nguon`). Chỉ ĐỌC nguồn.

1. Mọi bảng nguồn của nhóm phải nhìn thấy được qua Trino (catalog src_ioc).
2. Số dòng bảng chính không tụt quá SOURCE_MAX_DROP_PCT % (mặc định 20) so với lần đối chiếu mới nhất
   (iceberg.gov.recon_result). Biểu phẳng: so số dòng danh mục _bieu/_cot từng kho với raw đang có.
Bảng chưa có mốc so sánh chỉ kiểm tra truy cập. Chạy như script bằng python công cụ (/opt/venv, có thư viện trino).
"""
import json
import os
import sys

MAIN_TABLES = {
    "public": ["report_form", "report_sheet", "report_cell", "org_unit", "aspnetusers"],
    "tinh_uy": ["tu_chi_tieu", "tu_so_lieu"],
    "skhcn": ["chi_tieu", "so_lieu"],
    "ioc_dieu_hanh": ["nhiem_vu", "phan_anh"],
    "ioc_dean_xhcn": ["xh_nhiem_vu", "xh_bao_cao"],
    "ioc_stc_bieu": ["tsc_tai_san", "tsc_bien_dong"],
}
REPORT_ENGINE_TABLES = ["report_form", "report_sheet", "report_cell"]
FLAT_CATALOGS = {"_bieu": "bieu__danh_muc", "_cot": "bieu__cot"}


def run_checks(spec: dict) -> list[str]:
    import trino

    conn = trino.dbapi.connect(
        host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")), user="dbt",
        http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
        verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
    cur = conn.cursor()

    def rows(sql: str) -> list:
        cur.execute(sql)
        return cur.fetchall()

    max_drop = float(os.getenv("SOURCE_MAX_DROP_PCT", "20"))
    errors: list[str] = []

    def compare(label: str, now: int, before: int | None) -> None:
        if before is None:
            print(f"ĐẠT (chưa có mốc): {label} = {now} dòng")
        elif before > 0 and now < before * (1 - max_drop / 100):
            msg = f"{label}: {now} dòng, lần trước {before} (tụt quá {max_drop:g}%)"
            if spec.get("allow_drop"):
                print(f"CẢNH BÁO (được phép bằng tham số): {msg}")
            else:
                errors.append(msg)
        else:
            print(f"ĐẠT: {label} = {now} dòng (lần trước {before})")

    # 1) truy cập được: mọi bảng nguồn của nhóm
    wanted: dict[str, set[str]] = {}
    for schema, table in spec["sources"]:
        wanted.setdefault(schema, set()).add(table)
    for kho in spec["flat_kho"]:
        wanted.setdefault(f"ioc_{kho}_bieu", set()).update(FLAT_CATALOGS)
    for schema, tables in sorted(wanted.items()):
        have = {r[0] for r in rows(f"select table_name from src_ioc.information_schema.tables where table_schema = '{schema}'")}
        if tables - have:
            errors.append(f"không thấy bảng nguồn {schema}: {sorted(tables - have)}")
        else:
            print(f"ĐẠT: src_ioc.{schema} thấy đủ {len(tables)} bảng")
    if errors:
        return errors

    # 2) số dòng bảng chính so với lần đối chiếu mới nhất
    for schema, tables in sorted({s: t for s, t in wanted.items() if not spec["flat_kho"]}.items()):
        main = [t for t in MAIN_TABLES.get(schema, REPORT_ENGINE_TABLES) if t in tables] or sorted(tables)[:2]
        for table in main:
            now = rows(f'select count(*) from src_ioc."{schema}"."{table}"')[0][0]
            prev = rows("select src_rows from iceberg.gov.recon_result "
                        f"""where target_table = '"iceberg"."raw"."{schema}__{table}"' order by checked_at desc limit 1""")
            compare(f"{schema}.{table}", now, prev[0][0] if prev else None)
    existing = {r[0] for r in rows("select table_name from iceberg.information_schema.tables where table_schema = 'raw'")}
    for kho in spec["flat_kho"]:
        for table, raw in FLAT_CATALOGS.items():
            now = rows(f'select count(*) from src_ioc."ioc_{kho}_bieu"."{table}"')[0][0]
            before = rows(f"select count(*) from iceberg.raw.{raw} where kho = '{kho}'")[0][0] if raw in existing else None
            compare(f"ioc_{kho}_bieu.{table}", now, before)
    return errors


if __name__ == "__main__":
    failed = run_checks(json.loads(sys.argv[1]))
    for e in failed:
        print(f"KHÔNG ĐẠT: {e}")
    sys.exit(1 if failed else 0)
