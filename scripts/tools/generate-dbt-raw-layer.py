#!/usr/bin/env python3
"""Sinh legacy/dbt_postgres/models/raw/_sources.yml và các model raw_<nguon>__<bang>.sql.

Nguồn sự thật cho "bảng nào được kéo vào raw" + "cột nào bị loại" nằm ở RAW_TABLES / EXCLUDE.
Cột bị loại phải khớp với đặc quyền trong infra/postgres/create-source-reader.sql (phòng thủ 2 lớp).
Chạy lại khi thêm bảng:  python3 scripts/tools/generate-dbt-raw-layer.py
"""
from pathlib import Path

RAW_DIR = Path(__file__).resolve().parents[2] / "legacy" / "dbt_postgres" / "models" / "raw"

ENGINE_TABLES = ["report_form", "report_sheet", "report_row", "report_cell",
                 "report_cell_change", "report_version"]
ENGINES = ["phuonglaocai", "xatranyen", "khcnbc", "snnmt", "syt"]

RAW_TABLES = {
    "public": [
        "AspNetUsers", "AspNetRoles", "AspNetUserRoles", "org_unit", "org_position", "org_title",
        "user_org_unit", "platform_tenant", "ioc_permission_group", "ioc_site", "ioc_xa",
        "report_form", "report_form_acl", "report_form_phien_ban", "report_han_nop", "report_sheet",
        "report_row", "report_cell", "report_cell_change", "report_version", "report_chuoi_duyet",
        "audit_record", "auth_session", "access_daily", "background_job_run",
        "dl_don_vi", "dl_chi_tieu", "dl_gia_tri", "dl_canh_bao", "dl_bo",
    ],
    **{e: ENGINE_TABLES for e in ENGINES},
    "tinh_uy": ["don_vi", "fact_data_model", "tu_bao_cao", "tu_chi_tieu", "tu_chi_tieu_loai_ky",
                "tu_giao_chi_tieu", "tu_ke_hoach", "tu_ky", "tu_lien_ket_stc", "tu_nhom",
                "tu_so_lieu", "tu_van_ban", "tu_van_ban_chi_tieu"],
    "skhcn": ["chi_tieu", "nhom", "phan_cong", "so_lieu", "ke_hoach"],
    "ioc_dean_xhcn": ["xh_tieu_chi", "xh_nhiem_vu", "xh_co_quan", "xh_ky", "xh_ke_hoach",
                      "xh_bao_cao", "xh_moc"],
    "ioc_dieu_hanh": ["danh_muc", "nhiem_vu", "phan_anh"],
    # Tài sản công + hạ tầng giao thông: nạp vật lý (không đi qua luồng biểu)
    "ioc_stc_bieu": ["tsc_tai_san", "tsc_bien_dong", "tsc_kiem_ke", "tsc_hao_mon_khau_hao",
                     "cd_cau", "cd_doan_tuyen", "cd_tuyen_duong"],
}

# Schema biểu phẳng: nhập TOÀN BỘ schema vào foreign table; raw chỉ giữ danh mục _bieu/_cot.
# Dữ liệu ô được unpivot bởi macro bieu_so_lieu_long (xem models/raw/raw_bieu_so_lieu__*.sql).
BIEU_KHO = ["stc", "phuonglaocai", "xatranyen", "khcnbc", "snnmt", "ttcntt", "syt"]

# Cột KHÔNG được sao chép vào DWH (nhạy cảm / không dùng)
EXCLUDE = {
    ("public", "AspNetUsers"): ["PasswordHash", "SecurityStamp", "ConcurrencyStamp", "cccd_protected",
                                "PhoneNumber", "Email", "NormalizedEmail", "avatar_url",
                                "cover_image_url", "search_text"],
    ("public", "auth_session"): ["refresh_hash", "previous_refresh_hash", "id_token_enc", "idp_sub",
                                 "idp_sid", "user_agent", "ip_address"],
}
EXCLUDE[("public", "AspNetRoles")] = ["ConcurrencyStamp"]  # token kỹ thuật (sổ PII)
EXCLUDE[("ioc_stc_bieu", "tsc_tai_san")] = ["thong_tin_chung_nguoi_quan_ly"]  # tên cá nhân
for _s in ["public"] + ENGINES:
    EXCLUDE[(_s, "report_version")] = ["snapshot"]


def write(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")


def main() -> None:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    for old in RAW_DIR.glob("raw_*.sql"):
        old.unlink()

    # Gộp: mỗi schema nguồn = đúng 1 khối source (tránh trùng tên src_*)
    sources: dict[str, dict] = {}
    for schema, tables in RAW_TABLES.items():
        sources[schema] = {"tables": list(tables), "import_all": False, "copy": list(tables)}
    for kho in BIEU_KHO:
        sch = f"ioc_{kho}_bieu"
        src = sources.setdefault(sch, {"tables": [], "import_all": True, "copy": []})
        src["import_all"] = True
        src["tables"] += ["_bieu", "_cot"]
        write(RAW_DIR / f"raw_bieu_so_lieu__{kho}.sql",
              "{{ config(materialized='table') }}\n"
              f"{{{{ bieu_so_lieu_long('{kho}') }}}}\n")

    src_lines = ["version: 2", "",
                 "# SINH TỰ ĐỘNG bởi scripts/tools/generate-dbt-raw-layer.py — đừng sửa tay.",
                 "# Foreign table (postgres_fdw) tạo bởi: dbt run-operation import_foreign_schemas", "",
                 "sources:"]
    for schema, cfg in sources.items():
        desc = "Biểu phẳng ĐÃ DUYỆT (nhập cả schema)" if cfg["import_all"] else f"Foreign tables -> ioc_laocai.{schema} (chỉ đọc)"
        src_lines += [f"  - name: src_{schema}", f"    schema: src_{schema}", f"    description: \"{desc}\""]
        if cfg["import_all"]:
            src_lines.append("    meta: {import_all: true}")
        src_lines += ["    quoting: {identifier: true}", "    tables:"]
        src_lines += [f"      - name: \"{t}\"" for t in cfg["tables"]]
        for t in cfg["copy"]:
            cols = EXCLUDE.get((schema, t), [])
            body = "{{ config(materialized='table') }}\n" \
                   f"{{{{ select_except(source('src_{schema}', '{t}'), {cols!r}) }}}}\n"
            write(RAW_DIR / f"raw_{schema}__{t.lower()}.sql", body)

    write(RAW_DIR / "raw_bieu_danh_muc.sql", """{{ config(materialized='table') }}
{# Danh mục biểu phẳng của mọi kho (ioc_<kho>_bieu._bieu). Cột thiếu ở kho nào (vd ttcntt) -> NULL. #}
{% for kho in var('kho_bieu') %}
{% set rel = source('src_ioc_' ~ kho ~ '_bieu', '_bieu') %}
{% set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list %}
select '{{ kho }}'::text as kho, b.bang, b.ma_bieu, b.ten, b.phong, b.loai_ky,
       {{ 'b.ky_goc' if 'ky_goc' in have else 'null::text' }} as ky_goc,
       {{ 'b.loai_ky_cho_phep' if 'loai_ky_cho_phep' in have else 'null::text' }} as loai_ky_cho_phep,
       current_timestamp as _loaded_at
from {{ rel }} b
{% if not loop.last %}union all{% endif %}
{% endfor %}
""")
    write(RAW_DIR / "raw_bieu_cot.sql", """{{ config(materialized='table') }}
{# Danh mục cột biểu phẳng (ioc_<kho>_bieu._cot): tên cột phẳng -> key gốc, nhãn header. Cột thiếu -> NULL. #}
{% for kho in var('kho_bieu') %}
{% set rel = source('src_ioc_' ~ kho ~ '_bieu', '_cot') %}
{% set have = adapter.get_columns_in_relation(rel) | map(attribute='name') | list %}
select '{{ kho }}'::text as kho, c.bang, c.cot,
       {{ 'c.key_goc' if 'key_goc' in have else 'null::text' }} as key_goc,
       c.nhan,
       {{ 'c.kieu' if 'kieu' in have else 'null::text' }} as kieu,
       c.thu_tu, current_timestamp as _loaded_at
from {{ rel }} c
{% if not loop.last %}union all{% endif %}
{% endfor %}
""")
    write(RAW_DIR / "_sources.yml", "\n".join(src_lines) + "\n")
    n = len(list(RAW_DIR.glob("raw_*.sql")))
    print(f"Đã sinh {n} model raw + _sources.yml")


if __name__ == "__main__":
    main()
