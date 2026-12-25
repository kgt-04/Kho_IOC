{{ config(alias='loi_db_chi_tiet') }}
-- Từng bản ghi lỗi của dữ liệu nguồn DB, kèm kho (đơn vị cung cấp), để biết sửa ở đâu. Báo cáo gửi kho: bao_loi_don_vi.py --db.
{# (kiểm tra, loại lỗi, model dq, biểu thức định danh bản ghi, biểu thức mô tả, biểu thức đếm theo kho) #}
{% set checks = [
  ('acl_mo_coi',                   'lech_ma', 'dq_acl_mo_coi',                   "ma_bieu || '|' || user_name || '|' || quyen", "'phân quyền trỏ tới biểu không tồn tại'", 'count(*)'),
  ('han_nop_mo_coi',               'lech_ma', 'dq_han_nop_mo_coi',               "ma_bieu || '|' || chu_ky",                    "'quy tắc hạn nộp trỏ tới biểu không tồn tại'", 'count(*)'),
  ('sheet_lech_bieu',              'lech_ma', 'dq_sheet_lech_bieu',              "sheet_key",                                   "'tờ khai trỏ tới biểu không có trong danh mục'", 'count(*)'),
  ('ma_trang_thai_la',             'lech_ma', 'dq_ma_trang_thai_la',             "sheet_key",                                   "'trạng thái ngoài danh mục: ' || trang_thai", 'count(*)'),
  ('ma_ky_lech',                   'lech_ma', 'dq_ma_ky_lech',                   "sheet_key",                                   "nguyen_nhan", 'count(*)'),
  ('loai_ky_ngoai_danh_muc',       'lech_ma', 'dq_loai_ky_ngoai_danh_muc',       "ma_bieu",                                     "nguyen_nhan", 'count(*)'),
  ('kho_ngoai_danh_muc',           'lech_ma', 'dq_kho_ngoai_danh_muc',           "bang",                                        "'mã kho không có trong danh mục: ' || cast(so_dong as varchar) || ' dòng'", 'sum(so_dong)'),
  ('bieu_trung_ma',                'trung',   'dq_bieu_trung_ma',                "kieu_trung || '|' || khoa",                   "'trùng ' || cast(so_ban_ghi as varchar) || ' bản ghi'", 'count(*)'),
  ('sheet_trung_khoa',             'trung',   'dq_sheet_trung_khoa',             "kieu_trung || '|' || khoa",                   "'trùng ' || cast(so_ban_ghi as varchar) || ' bản ghi'", 'count(*)'),
  ('acl_trung',                    'trung',   'dq_acl_trung',                    "ma_bieu || '|' || user_name || '|' || quyen", "'trùng ' || cast(so_ban_ghi as varchar) || ' bản ghi'", 'count(*)'),
  ('fct_trang_thai_trung',         'trung',   'dq_fct_trang_thai_trung',         "sheet_key",                                   "'trùng ' || cast(so_ban_ghi as varchar) || ' bản ghi'", 'count(*)'),
  ('bieu_thieu_truong',            'thieu',   'dq_bieu_thieu_truong',            "ma_bieu",                                     "'thiếu: ' || truong_thieu", 'count(*)'),
  ('sheet_thieu_truong',           'thieu',   'dq_sheet_thieu_truong',           "sheet_key",                                   "'thiếu: ' || truong_thieu", 'count(*)'),
  ('sheet_da_duyet_thieu_so_lieu', 'thieu',   'dq_sheet_da_duyet_thieu_so_lieu', "ma_bieu || '|' || ky",                        "nguyen_nhan", 'count(*)'),
  ('bieu_han_nop_khong_phat_sinh', 'thieu',   'dq_bieu_han_nop_khong_phat_sinh', "ma_bieu || '|' || chu_ky",                    "nguyen_nhan", 'count(*)'),
] %}{% for name, loai, model, doi_tuong, mo_ta, dem in checks %}
select cast('{{ name }}' as varchar) as kiem_tra, cast('{{ loai }}' as varchar) as loai_loi,
       coalesce(nullif(cast(kho as varchar), ''), 'KHONG-RO-DON-VI') as kho,
       cast({{ doi_tuong }} as varchar) as doi_tuong,
       cast({{ mo_ta }} as varchar) as mo_ta
from {{ ref(model) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}