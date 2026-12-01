{% set cols = ['kho', 'bang', 'ky', 'ma_dong', 'thu_tu_dong', 'loai_dong', 'cap', 'phien_ban', 'duyet_boi', 'duyet_luc', 'ngay_nhap_lieu', 'ngay_so_lieu', 'cot', 'gia_tri_chu', 'gia_tri_so', 'nhan_cot'] %}
-- CANONICAL (contract enforced): số liệu biểu ĐÃ DUYỆT dạng dài, 1 dòng = 1 ô (kho, bảng, kỳ, dòng, cột).
-- nhan_cot: nhãn cột do nguồn ngoài cung cấp (nguồn nội bộ NULL, nhãn lấy từ raw_bieu_cot).
with native as (
{% for kho in var('kho_bieu') %}
  select kho, bang, ky, ma_dong, thu_tu_dong, loai_dong, cap, phien_ban, duyet_boi, duyet_luc,
         ngay_nhap_lieu, ngay_so_lieu, cot, gia_tri_chu, gia_tri_so, cast(null as varchar) as nhan_cot
  from {{ ref('raw_bieu_so_lieu__' ~ kho) }}
  {% if not loop.last %}union all{% endif %}
{% endfor %}
)
select {{ cols | join(', ') }} from native
{% if var('ext_sources', []) %}union all
{{ union_ext('bieu_so_lieu', cols) }}{% endif %}
