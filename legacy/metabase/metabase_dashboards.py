"""Định nghĩa dashboard Metabase (SQL native trên schema gold). Dùng bởi provision-metabase.py.

Mỗi card: name, sql, display (scalar|bar|row|line|pie|table), w, h (lưới 24 cột), settings (tuỳ chọn).
Đọc schema `mart_*` qua Trino (user `bi` chỉ đọc được mart_*). SQL theo cú pháp Trino.
"""


def bar(dim, metric, stacked=None):
    s = {"graph.dimensions": dim if isinstance(dim, list) else [dim],
         "graph.metrics": metric if isinstance(metric, list) else [metric]}
    if stacked:
        s["stackable.stack_type"] = "stacked"
    return s


def card(name, sql, display="table", w=8, h=5, settings=None):
    return {"name": name, "sql": sql.strip(), "display": display, "w": w, "h": h, "settings": settings or {}}


def scalar(name, sql):
    return card(name, sql, "scalar", 4, 3)


DASHBOARDS = [
    {
        "name": "1. Tiến độ nhập – duyệt biểu",
        "cards": [
            scalar("Tổng tờ khai", "select count(*) as so from mart_tien_do_bieu.trang_thai_bieu"),
            scalar("Đã duyệt", "select count(*) as so from mart_tien_do_bieu.trang_thai_bieu where da_duyet"),
            scalar("Chờ duyệt", "select count(*) as so from mart_tien_do_bieu.trang_thai_bieu where cho_duyet"),
            scalar("Bị trả lại", "select count(*) as so from mart_tien_do_bieu.trang_thai_bieu where bi_tra_lai"),
            scalar("Đang nháp", "select count(*) as so from mart_tien_do_bieu.trang_thai_bieu where trang_thai = 'nhap'"),
            scalar("Tỷ lệ đã duyệt (%)",
                   "select round(100.0 * count(*) filter (where da_duyet) / count(*), 1) as pct from mart_tien_do_bieu.trang_thai_bieu"),
            card("Tờ khai theo trạng thái",
                 "select trang_thai, count(*) as so from mart_tien_do_bieu.trang_thai_bieu group by 1 order by 2 desc",
                 "pie", 8, 6),
            card("Trạng thái theo kho",
                 "select kho, trang_thai, count(*) as so from mart_tien_do_bieu.trang_thai_bieu group by 1, 2 order by 1",
                 "bar", 16, 6, bar(["kho", "trang_thai"], "so", True)),
            card("Số tờ khai được duyệt theo ngày",
                 "select cast(approved_at_utc as date) as ngay, count(*) as so from mart_tien_do_bieu.trang_thai_bieu "
                 "where approved_at_utc is not null group by 1 order by 1",
                 "line", 12, 6, bar("ngay", "so")),
            card("Giờ trung bình từ trình đến duyệt – theo phòng",
                 "select coalesce(ten_phong, 'Chưa rõ') as phong, round(avg(gio_tu_trinh_den_duyet), 1) as gio "
                 "from mart_tien_do_bieu.trang_thai_bieu where gio_tu_trinh_den_duyet > 0 group by 1 order by 2 desc",
                 "row", 12, 6, bar("phong", "gio")),
            card("Biểu đang chờ duyệt",
                 "select kho, ma_bieu, ten_bieu, ky, submitted_by as nguoi_trinh, submitted_at_utc as trinh_luc "
                 "from mart_tien_do_bieu.trang_thai_bieu where cho_duyet order by submitted_at_utc",
                 "table", 12, 6),
            card("Biểu bị trả lại",
                 "select kho, ma_bieu, ten_bieu, ky, returned_by as nguoi_tra, returned_at_utc as tra_luc "
                 "from mart_tien_do_bieu.trang_thai_bieu where bi_tra_lai order by returned_at_utc desc",
                 "table", 12, 6),
        ],
    },
    {
        "name": "2. Chất lượng dữ liệu (DQ)",
        "cards": [
            card("Kết quả các kiểm tra DQ",
                 "select kiem_tra, muc_do, so_dong_loi, tong_dong, "
                 "round(100.0 * so_dong_loi / nullif(tong_dong, 0), 1) as ty_le_loi_pct, chay_luc "
                 "from mart_chat_luong_du_lieu.ket_qua_tong_hop order by so_dong_loi desc", "table", 24, 4),
            card("Tỷ lệ lỗi theo kiểm tra (%)",
                 "select kiem_tra, round(100.0 * so_dong_loi / nullif(tong_dong, 0), 1) as ty_le_loi_pct "
                 "from mart_chat_luong_du_lieu.ket_qua_tong_hop order by 2 desc",
                 "row", 12, 6, bar("kiem_tra", "ty_le_loi_pct")),
            card("Độ phủ bảng phẳng theo kho (% biểu có số liệu đã duyệt dạng phẳng)",
                 "select kho, pct from mart_chat_luong_du_lieu.do_phu_bang_phang order by 2",
                 "row", 12, 6, bar("kho", "pct")),
            card("Phân quyền (ACL) trỏ tới biểu không tồn tại – theo kho",
                 "select kho, quyen, count(*) as so from mart_chat_luong_du_lieu.acl_mo_coi group by 1, 2 order by 3 desc",
                 "table", 8, 6),
            card("Quy tắc hạn nộp trỏ tới biểu không tồn tại – theo kho",
                 "select kho, count(*) as so, count(*) filter (where dang_bat) as dang_bat "
                 "from mart_chat_luong_du_lieu.han_nop_mo_coi group by 1 order by 2 desc", "table", 8, 6),
            card("Tờ khai đã duyệt nhưng thiếu số liệu phẳng",
                 "select kho, ma_bieu, ky, nguyen_nhan, approved_at_utc from mart_chat_luong_du_lieu.sheet_da_duyet_thieu_so_lieu "
                 "order by approved_at_utc desc", "table", 8, 6),
            card("Chi tiết hạn nộp mồ côi (mã biểu cần rà soát)",
                 "select kho, ma_bieu, chu_ky, dang_bat, hieu_luc_tu from mart_chat_luong_du_lieu.han_nop_mo_coi order by kho, ma_bieu",
                 "table", 24, 8),
            card("Dữ liệu nguồn DB: số lỗi theo kho (đơn vị cung cấp)",
                 "select kho, sum(so_loi) as so_loi from mart_chat_luong_du_lieu.loi_db_theo_kho group by 1 order by 2 desc",
                 "row", 12, 6, bar("kho", "so_loi")),
            card("Dữ liệu nguồn DB: số lỗi theo loại (trùng, thiếu, lệch mã)",
                 "select loai_loi, sum(so_loi) as so_loi from mart_chat_luong_du_lieu.loi_db_theo_kho group by 1 order by 2 desc",
                 "row", 12, 6, bar("loai_loi", "so_loi")),
            card("Dữ liệu nguồn DB: lỗi theo kho và phép kiểm tra",
                 "select kho, kiem_tra, loai_loi, so_loi from mart_chat_luong_du_lieu.loi_db_theo_kho where so_loi > 0 order by so_loi desc",
                 "table", 24, 8),
            card("File nguồn ngoài: lỗi theo đơn vị cung cấp (trùng khóa, thiếu, lệch mã, sai hợp đồng)",
                 "select nguon, ma_don_vi, ten_don_vi, thuc_the, tep, loai_loi, muc_do, so_loi, ghi_nhan_luc "
                 "from mart_chat_luong_du_lieu.loi_file_theo_don_vi order by muc_do, so_loi desc", "table", 24, 7),
            card("File nguồn ngoài: số lỗi theo loại",
                 "select loai_loi, sum(so_loi) as so_loi from mart_chat_luong_du_lieu.loi_file_theo_don_vi group by 1 order by 2 desc",
                 "row", 12, 6, bar("loai_loi", "so_loi")),
            card("File nguồn ngoài: số lỗi theo đơn vị",
                 "select ma_don_vi, sum(so_loi) as so_loi from mart_chat_luong_du_lieu.loi_file_theo_don_vi group by 1 order by 2 desc",
                 "row", 12, 6, bar("ma_don_vi", "so_loi")),
            card("File nguồn ngoài: chi tiết dòng lỗi cần đơn vị sửa",
                 "select ma_don_vi, tep, dong, cot, gia_tri, loai_loi, muc_do, mo_ta from mart_chat_luong_du_lieu.loi_file_chi_tiet "
                 "order by muc_do, ma_don_vi, tep, dong", "table", 24, 8),
        ],
    },
    {
        "name": "3. Chỉ tiêu Tỉnh ủy",
        "cards": [
            scalar("Số chỉ tiêu × kỳ", "select count(*) as so from mart_chi_tieu.tinh_uy"),
            scalar("Có giá trị đã duyệt", "select count(gia_tri) as so from mart_chi_tieu.tinh_uy"),
            scalar("Độ phủ số liệu (%)",
                   "select round(100.0 * count(gia_tri) / count(*), 2) as pct from mart_chi_tieu.tinh_uy"),
            scalar("Số chỉ tiêu (không tính kỳ)", "select count(distinct chi_tieu_ma) as so from mart_chi_tieu.tinh_uy"),
            card("Độ phủ số liệu theo khối (%)",
                 "select khoi, round(100.0 * count(gia_tri) / count(*), 2) as pct "
                 "from mart_chi_tieu.tinh_uy group by 1 order by 2 desc",
                 "row", 12, 6, bar("khoi", "pct")),
            card("Số chỉ tiêu có giá trị – theo đơn vị chủ trì (top 10)",
                 "select coalesce(don_vi_chu_tri, 'Chưa gán') as don_vi, count(gia_tri) as so "
                 "from mart_chi_tieu.tinh_uy group by 1 order by 2 desc limit 10",
                 "row", 12, 6, bar("don_vi", "so")),
            card("Số chỉ tiêu có giá trị theo kỳ gần nhất",
                 "select ky_ma, count(gia_tri) as so from mart_chi_tieu.tinh_uy where gia_tri is not null "
                 "group by 1 order by 1 desc limit 12", "bar", 12, 6, bar("ky_ma", "so")),
            card("Chỉ tiêu có cả kế hoạch và thực hiện (top 20 theo % đạt)",
                 "select stt, ten_chi_tieu, don_vi_tinh, ky_ma, ke_hoach_nam, gia_tri, ty_le_dat_ke_hoach_pct "
                 "from mart_chi_tieu.tinh_uy where ty_le_dat_ke_hoach_pct is not null "
                 "order by ty_le_dat_ke_hoach_pct desc limit 20", "table", 12, 6),
        ],
    },
    {
        "name": "4. Hoạt động hệ thống",
        "cards": [
            scalar("Người dùng (chưa xóa)", "select sum(so_nguoi_dung) as so from mart_hoat_dong.nguoi_dung_theo_nhom where not da_xoa"),
            scalar("Lượt đăng nhập", "select coalesce(sum(so_luot), 0) as so from mart_hoat_dong.hoat_dong_ngay where action = 'auth.login'"),
            scalar("Đăng nhập bị từ chối", "select coalesce(sum(so_luot), 0) as so from mart_hoat_dong.hoat_dong_ngay where action = 'auth.login_denied'"),
            scalar("Lượt nhập/trình/duyệt biểu", "select coalesce(sum(so_luot), 0) as so from mart_hoat_dong.hoat_dong_ngay where action in ('bieu.edit','bieu.submit','bieu.approve')"),
            card("Đăng nhập theo ngày",
                 "select ngay, sum(so_luot) as so from mart_hoat_dong.hoat_dong_ngay where action = 'auth.login' group by 1 order by 1",
                 "line", 12, 6, bar("ngay", "so")),
            card("Thao tác biểu theo ngày (nhập / trình / duyệt)",
                 "select ngay, action, sum(so_luot) as so from mart_hoat_dong.hoat_dong_ngay "
                 "where action in ('bieu.edit','bieu.submit','bieu.approve') group by 1, 2 order by 1",
                 "line", 12, 6, bar(["ngay", "action"], "so")),
            card("Hành động nghiệp vụ theo nhóm (không tính thao tác giao diện)",
                 "select nhom_hanh_dong, sum(so_luot) as so from mart_hoat_dong.hoat_dong_ngay "
                 "where not la_hanh_vi_giao_dien group by 1 order by 2 desc",
                 "row", 12, 6, bar("nhom_hanh_dong", "so")),
            card("Người dùng theo nhóm quyền",
                 "select coalesce(ma_nhom_quyen, 'Chưa gán') as nhom, sum(so_nguoi_dung) as so "
                 "from mart_hoat_dong.nguoi_dung_theo_nhom where not da_xoa group by 1 order by 2 desc",
                 "row", 12, 6, bar("nhom", "so")),
        ],
    },
    {
        "name": "5. Điều hành & Đề án XHCN",
        "cards": [
            scalar("Nhiệm vụ", "select count(*) as so from mart_dieu_hanh.nhiem_vu"),
            scalar("Nhiệm vụ quá hạn", "select count(*) as so from mart_dieu_hanh.nhiem_vu where qua_han"),
            scalar("Phản ánh", "select count(*) as so from mart_dieu_hanh.phan_anh"),
            scalar("Giờ xử lý phản ánh TB", "select round(avg(gio_xu_ly), 1) as gio from mart_dieu_hanh.phan_anh"),
            card("Nhiệm vụ theo trạng thái",
                 "select trang_thai, count(*) as so from mart_dieu_hanh.nhiem_vu group by 1 order by 2 desc",
                 "pie", 8, 6),
            card("Phản ánh theo lĩnh vực",
                 "select coalesce(linh_vuc, 'Khác') as linh_vuc, count(*) as so from mart_dieu_hanh.phan_anh group by 1 order by 2 desc",
                 "row", 16, 6, bar("linh_vuc", "so")),
            card("Phản ánh theo tổ dân phố (top 10)",
                 "select coalesce(to_dan_pho, 'Chưa rõ') as to_dan_pho, count(*) as so from mart_dieu_hanh.phan_anh "
                 "group by 1 order by 2 desc limit 10", "row", 12, 6, bar("to_dan_pho", "so")),
            card("Đề án XHCN – số báo cáo theo loại & trạng thái duyệt",
                 "select case loai when 'nv' then 'Nhiệm vụ' else 'Tiêu chí' end as loai, trang_thai_duyet, count(*) as so "
                 "from mart_dieu_hanh.de_an_xhcn group by 1, 2",
                 "bar", 12, 6, bar(["loai", "trang_thai_duyet"], "so", True)),
            card("Đề án XHCN – % tiến độ trung bình theo kỳ",
                 "select ky_ma, case loai when 'nv' then 'Nhiệm vụ' else 'Tiêu chí' end as loai, round(avg(pct)) as pct "
                 "from mart_dieu_hanh.de_an_xhcn group by 1, 2 order by 1",
                 "bar", 12, 6, bar(["ky_ma", "loai"], "pct")),
        ],
    },
    {
        "name": "6. Tài sản công",
        "cards": [
            scalar("Số tài sản", "select count(*) as so from mart_tai_san_cong.tai_san"),
            scalar("Nguyên giá (tỷ đồng)", "select round(sum(nguyen_gia) / 1e9, 1) as ty from mart_tai_san_cong.tai_san"),
            scalar("Giá trị còn lại (tỷ đồng)", "select round(sum(gia_tri_con_lai) / 1e9, 1) as ty from mart_tai_san_cong.tai_san"),
            scalar("Số đơn vị quản lý", "select count(distinct ten_don_vi) as so from mart_tai_san_cong.tai_san"),
            card("Nguyên giá theo loại tài sản (tỷ đồng, top 10)",
                 "select coalesce(ten_loai, 'Khác') as loai, round(sum(nguyen_gia) / 1e9, 1) as ty "
                 "from mart_tai_san_cong.tai_san group by 1 order by 2 desc nulls last limit 10",
                 "row", 12, 7, bar("loai", "ty")),
            card("Nguyên giá theo đơn vị (tỷ đồng, top 10)",
                 "select ten_don_vi, round(sum(nguyen_gia) / 1e9, 1) as ty from mart_tai_san_cong.tai_san "
                 "group by 1 order by 2 desc nulls last limit 10", "row", 12, 7, bar("ten_don_vi", "ty")),
            card("Tài sản ghi tăng theo năm",
                 "select year(ngay_ghi_tang) as nam, count(*) as so from mart_tai_san_cong.tai_san "
                 "where ngay_ghi_tang is not null group by 1 order by 1",
                 "bar", 12, 6, bar("nam", "so")),
            card("Tài sản giá trị cao nhất (top 10)",
                 "select ma_tai_san, ten_tai_san, ten_loai, ten_don_vi, nguyen_gia, gia_tri_con_lai "
                 "from mart_tai_san_cong.tai_san order by nguyen_gia desc nulls last limit 10", "table", 12, 6),
        ],
    },
    {
        # Pha 10a: poller -> Redpanda -> Iceberg -> dbt mart_moi_truong (lưu lạnh). Thời gian thực xem Grafana :3300.
        "name": "7. Môi trường – trạm quan trắc",
        "cards": [
            scalar("Số trạm", "select count(distinct ma_tram) as so from mart_moi_truong.gia_tri_moi_nhat"),
            scalar("Số chỉ số đo", "select count(distinct ma_chi_so) as so from mart_moi_truong.gia_tri_moi_nhat"),
            scalar("Phút từ lần đo gần nhất",
                   "select min(so_phut_tu_lan_do) as phut from mart_moi_truong.gia_tri_moi_nhat"),
            scalar("Tổng lần đo (kho lạnh)", "select sum(so_lan_do) as so from mart_moi_truong.theo_gio"),
            card("Giá trị mới nhất theo trạm × chỉ số",
                 "select ten_tram, ten_chi_so, gia_tri, don_vi, thoi_diem_do_vn "
                 "from mart_moi_truong.gia_tri_moi_nhat order by ten_tram, ma_chi_so", "table", 12, 7),
            card("Bụi PM2.5 / PM10 trung bình theo giờ (µg/m³)",
                 "select gio_vn, ma_chi_so, round(avg(gia_tri_tb), 1) as tb from mart_moi_truong.theo_gio "
                 "where ma_chi_so in ('PM2.5', 'PM10') group by 1, 2 order by 1",
                 "line", 12, 7, bar("gio_vn", "tb") | {"graph.dimensions": ["gio_vn", "ma_chi_so"]}),
            card("Tổng hợp theo giờ (48 giờ gần nhất có dữ liệu)",
                 "select gio_vn, ten_tram, ten_chi_so, round(gia_tri_tb, 2) as tb, gia_tri_min, gia_tri_max, so_lan_do "
                 "from mart_moi_truong.theo_gio "
                 "where gio_utc >= (select max(gio_utc) from mart_moi_truong.theo_gio) - interval '48' hour "
                 "order by gio_vn desc, ten_tram, ten_chi_so limit 500", "table", 24, 7),
        ],
    },
    {
        # Dữ liệu crawl chỉ đọc từ analytics.laocai.gov.vn (DAG nap_crawl_analytics -> mart_dia_ban)
        "name": "8. Địa bàn – chợ, cầu, an toàn thực phẩm, hạ tầng, tọa độ",
        "cards": [
            scalar("Điểm có tọa độ", "select count(*) as so from mart_dia_ban.diem"),
            scalar("Trạm BTS", "select sum(so_tram) as so from mart_dia_ban.bts"),
            scalar("Trạm BTS có 5G", "select sum(tram_5g) as so from mart_dia_ban.bts"),
            scalar("Cửa hàng xăng dầu", "select sum(so_cua_hang) as so from mart_dia_ban.xang_dau"),
            scalar("Điểm sạt lở nguy cơ rất cao", "select coalesce(sum(so_diem), 0) as so from mart_dia_ban.sat_lo where muc_do_nguy_co = 'Rất cao'"),
            scalar("Dân số (theo thôn, tổ dân phố)", "select sum(tong_dan_so) as so from mart_dia_ban.dan_cu"),
            card("Bản đồ điểm (kinh độ ngang, vĩ độ dọc)",
                 "select loai, concat(coalesce(ten, '(không tên)'), ' #', cast(row_number() over (order by loai, vi_do, kinh_do) as varchar)) as diem, "
                 "kinh_do, vi_do from mart_dia_ban.diem", "scatter", 24, 10,
                 {"scatter.series": "loai", "scatter.entity": "diem", "scatter.x": "kinh_do", "scatter.y": "vi_do"}),
            scalar("Thu ngân sách 2026 (tỷ đồng, tất cả cấp)", "select round(sum(thu_ty_dong), 1) as so from mart_dia_ban.thu_ngan_sach where nam = 2026"),
            scalar("Chi ngân sách 2026 (tỷ đồng, tổng NSĐP)", "select round(sum(chi_nsdp_ty), 1) as so from mart_dia_ban.chi_ngan_sach where nam = 2026 and ma_chi_tieu = '20'"),
            card("Thu ngân sách 2026 theo xã, phường (15 nơi nhiều nhất, tỷ đồng)",
                 "select xa_phuong, round(sum(thu_ty_dong), 1) as so from mart_dia_ban.thu_ngan_sach where nam = 2026 group by 1 order by 2 desc limit 15", "bar", 12, 7, bar("xa_phuong", "so")),
            card("Thu ngân sách theo cấp (tỷ đồng)",
                 "select cap_ngan_sach, round(sum(thu_ty_dong), 1) as so from mart_dia_ban.thu_ngan_sach where nam = 2026 and thu_ty_dong is not null group by 1 having sum(thu_ty_dong) > 0", "pie", 8, 6),
            card("Chi ngân sách 2026 theo chỉ tiêu cấp 1 (tỷ đồng)",
                 "select noi_dung_chi_tieu, round(sum(chi_nsdp_ty), 1) as so from mart_dia_ban.chi_ngan_sach where nam = 2026 and cap_chi_tieu = 1 group by 1 order by 2 desc limit 12", "bar", 12, 7, bar("noi_dung_chi_tieu", "so")),
            card("Trạm BTS theo nhà mạng", "select don_vi_quan_ly, sum(so_tram) as so from mart_dia_ban.bts group by 1", "pie", 8, 6),
            card("Điểm nguy cơ sạt lở theo mức độ", "select muc_do_nguy_co, sum(so_diem) as so from mart_dia_ban.sat_lo group by 1", "pie", 8, 6),
            card("Tài nguyên du lịch theo kiểu", "select kieu_tai_nguyen, sum(so_tai_nguyen) as so from mart_dia_ban.du_lich group by 1", "pie", 8, 6),
            card("Cửa hàng xăng dầu theo xã, phường (15 nơi nhiều nhất)",
                 "select xa_phuong, so_cua_hang as so from mart_dia_ban.xang_dau order by 2 desc limit 15", "bar", 12, 7, bar("xa_phuong", "so")),
            card("Dân số theo xã, phường (15 nơi đông nhất)",
                 "select xa_phuong, tong_dan_so as so from mart_dia_ban.dan_cu order by 2 desc limit 15", "bar", 12, 7, bar("xa_phuong", "so")),
            card("Xã, phường có nhiều điểm sạt lở nguy cơ cao và rất cao",
                 "select xa_phuong, sum(so_diem) as so_diem, sum(so_ho_anh_huong) as ho_anh_huong from mart_dia_ban.sat_lo "
                 "where muc_do_nguy_co in ('Cao', 'Rất cao') group by 1 order by 2 desc", "table", 12, 7),
            card("Trạm BTS có giấy kiểm định đã hoặc sắp hết hạn",
                 "select xa_phuong, don_vi_quan_ly, kiem_dinh_het_han, kiem_dinh_sap_het_han_90_ngay from mart_dia_ban.bts "
                 "where kiem_dinh_het_han > 0 or kiem_dinh_sap_het_han_90_ngay > 0 order by 3 desc, 4 desc", "table", 12, 7),
            scalar("Số chợ", "select count(*) as so from mart_dia_ban.cho"),
            scalar("Chợ chưa có PCCC", "select count(*) as so from mart_dia_ban.cho where he_thong_pccc = 'Chưa có'"),
            scalar("Số cầu", "select count(*) as so from mart_dia_ban.cau"),
            scalar("Cầu yếu và rất yếu", "select count(*) as so from mart_dia_ban.cau where lower(tinh_trang) like '%yếu%'"),
            scalar("Cơ sở thực phẩm", "select sum(so_co_so) as so from mart_dia_ban.attp"),
            scalar("GCN ATTP đã hết hạn", "select sum(gcn_het_han) as so from mart_dia_ban.attp"),
            card("Chợ theo hạng", "select hang_cho, count(*) as so from mart_dia_ban.cho group by 1", "pie", 8, 6),
            card("Cầu theo tình trạng", "select tinh_trang, count(*) as so from mart_dia_ban.cau group by 1", "pie", 8, 6),
            card("Cơ sở thực phẩm theo loại hình",
                 "select loai_hinh, sum(so_co_so) as so from mart_dia_ban.attp group by 1", "pie", 8, 6),
            card("Cầu yếu cần lưu ý",
                 "select ten_cau, ten_tuyen, ly_trinh, xa_phuong, tinh_trang, nam_xay_dung from mart_dia_ban.cau "
                 "where lower(tinh_trang) like '%yếu%' order by tinh_trang, ten_tuyen", "table", 12, 7),
            card("ATTP theo xã, phường: hết hạn và sắp hết hạn",
                 "select xa_phuong, sum(so_co_so) as co_so, sum(gcn_het_han) as het_han, "
                 "sum(gcn_sap_het_han_90_ngay) as sap_het_han from mart_dia_ban.attp group by 1 order by 3 desc, 2 desc",
                 "table", 12, 7),
        ],
    },
]

# Câu hỏi tra cứu có tham số (không nằm trong dashboard)
LOOKUP_CARDS = [
    {
        "name": "Tra cứu số liệu biểu đã duyệt (theo mã biểu + kỳ)",
        "sql": ("select thu_tu_dong, loai_dong, nhan_cot, coalesce(cast(gia_tri_so as varchar), gia_tri_chu) as gia_tri "
                "from mart_tien_do_bieu.so_lieu_da_duyet "
                "where ma_bieu = {{ma_bieu}} and ky = {{ky}} "
                "order by ma_dong, thu_tu_dong, thu_tu_cot limit 2000"),
        "display": "table",
        "tags": {"ma_bieu": ("Mã biểu", "NS-01-2"), "ky": ("Kỳ", "D2026-11-26")},
    },
    {
        "name": "Danh sách biểu và tình trạng bảng phẳng",
        "sql": ("select kho, ma_bieu, ten_bieu, ten_phong, loai_ky, has_bang_phang, da_khoa, da_ngung "
                "from mart_tien_do_bieu.danh_sach_bieu order by kho, ma_bieu"),
        "display": "table",
        "tags": {},
    },
]
