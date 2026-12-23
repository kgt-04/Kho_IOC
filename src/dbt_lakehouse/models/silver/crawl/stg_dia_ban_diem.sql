{{ config(tags=['crawl']) }}
-- Lớp điểm tọa độ chung cho bản đồ/dashboard "Địa bàn": gom trạm BTS, cửa hàng xăng dầu, cầu, tài nguyên du lịch, điểm nguy cơ sạt lở.
-- Dữ liệu nguồn nhập tay nên tọa độ rất bẩn, xử lý theo thứ tự:
--   1) đổi dấu phẩy thành dấu chấm, ép số;  2) tự đảo khi vĩ độ/kinh độ bị ghi ngược (xét theo khoảng giá trị của Lào Cai);
--   3) tọa độ phẳng VN2000 (mét, kinh tuyến trục 104°45', k=0,9999) đổi sang WGS84 bằng chuỗi Krüger nghịch (bỏ qua chênh lệch datum, sai số vài mét).
-- Điểm không có tọa độ hợp lệ bị loại. Cố ý KHÔNG đưa điểm từng cơ sở an toàn thực phẩm (tên cơ sở là tên hộ kinh doanh) và không lấy cột cá nhân.
with nguon as (
    select 'Trạm BTS' as loai, ten_tram as ten, xa_phuong, don_vi_quan_ly as thuoc_tinh, vi_do as a_raw, kinh_do as b_raw
    from {{ source('crawl_analytics', 'ext_sync__bts_mo__tbl_mo_trambts') }} where _deleted_at is null
    union all
    select 'Cửa hàng xăng dầu', ten_cua_hang, ten_phuong_xa, cast(null as varchar), vi_do, kinh_do
    from {{ source('crawl_analytics', 'ext_sync__xd_mo__tbl_mo_thongtin_cuahang_xangdau') }} where _deleted_at is null
    union all
    select 'Cầu', ten_cau, json_extract_scalar(try(json_parse(xa)), '$.ten'), tinh_trang_ten, vi_do, kinh_do
    from {{ source('crawl_analytics', 'ext_sync__cau_mo__tbl_mo_thongtin_cauham_duongbo') }} where _deleted_at is null
    union all
    select 'Tài nguyên du lịch', ten_tai_nguyen_du_lich, dia_ban, ten_kieu_tai_nguyen, vi_do, kinh_do
    from {{ source('crawl_analytics', 'ext_sync__tai_nguyen_dl__tk_ketquadieutratainguyendulich') }} where _deleted_at is null
    union all
    select 'Tài nguyên du lịch', ten_tai_nguyen_du_lich, cast(null as varchar), kieu_tai_nguyen, toa_do_x, toa_do_y
    from {{ source('crawl_analytics', 'ext_sync__thang_canh_mo__tbl_mo_danhlam_thangcanh') }} where _deleted_at is null
    union all
    select 'Điểm nguy cơ sạt lở', cast(null as varchar), xa_phuong, muc_do_nguy_co, toa_do_vi_tri_sat_lo_x, toa_do_vi_tri_sat_lo_y
    from {{ source('crawl_analytics', 'ext_sync__sat_lo_mo__tbl_mo_thongtin_khuvuc_nguyco_satlo_luquet') }} where _deleted_at is null
),
so as (
    select loai, ten, xa_phuong, thuoc_tinh,
        try_cast(replace(trim(cast(a_raw as varchar)), ',', '.') as double) as a,
        try_cast(replace(trim(cast(b_raw as varchar)), ',', '.') as double) as b
    from nguon
),
pl as (
    select *,
        case when a between 20.5 and 23.5 then a when b between 20.5 and 23.5 then b end as lat_g,
        case when a between 103.0 and 105.5 then a when b between 103.0 and 105.5 then b end as lon_g,
        case when a between 2200000 and 2600000 then a when b between 2200000 and 2600000 then b end as bac,
        case when a between 300000 and 700000 then a when b between 300000 and 700000 then b end as dong
    from so
),
tm as (
    select *,
        case when bac is not null and dong is not null then bac / (0.9999 * 6367449.145823415) end as xi,
        case when bac is not null and dong is not null then (dong - 500000) / (0.9999 * 6367449.145823415) end as eta
    from pl
),
t2 as (
    select *,
        xi - (0.000837732164082144 * sin(2 * xi) * cosh(2 * eta) + 5.906110863719917e-08 * sin(4 * xi) * cosh(4 * eta)
              + 1.6769911794379754e-10 * sin(6 * xi) * cosh(6 * eta)) as xi2,
        eta - (0.000837732164082144 * cos(2 * xi) * sinh(2 * eta) + 5.906110863719917e-08 * cos(4 * xi) * sinh(4 * eta)
               + 1.6769911794379754e-10 * cos(6 * xi) * sinh(6 * eta)) as eta2
    from tm
),
t3 as (select *, asin(sin(xi2) / cosh(eta2)) as chi from t2),
fin as (
    select loai, ten, xa_phuong, thuoc_tinh,
        case when lat_g is not null and lon_g is not null then lat_g
             when chi is not null then degrees(chi + 0.003356551448628875 * sin(2 * chi) + 6.571913193172695e-06 * sin(4 * chi)
                                              + 1.76774599620756e-08 * sin(6 * chi)) end as vi_do,
        case when lat_g is not null and lon_g is not null then lon_g
             when chi is not null then 104.75 + degrees(atan(sinh(eta2) / cos(xi2))) end as kinh_do
    from t3
)
select distinct loai, ten, xa_phuong, thuoc_tinh, round(vi_do, 6) as vi_do, round(kinh_do, 6) as kinh_do
from fin
where vi_do between 20.5 and 23.5 and kinh_do between 102.5 and 105.5
