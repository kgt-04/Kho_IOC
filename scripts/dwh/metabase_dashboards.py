"""Định nghĩa dashboard Metabase (SQL native trên schema gold). Dùng bởi provision-metabase.py.

Mỗi card: name, sql, display (scalar|bar|row|line|pie|table), w, h (lưới 24 cột), settings (tuỳ chọn).
Chỉ truy vấn schema `gold` (role bi_reader không đọc được raw/silver).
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
            scalar("Tổng tờ khai", "select count(*) as so from gold.fct_trang_thai_bieu"),
            scalar("Đã duyệt", "select count(*) as so from gold.fct_trang_thai_bieu where da_duyet"),
            scalar("Chờ duyệt", "select count(*) as so from gold.fct_trang_thai_bieu where cho_duyet"),
            scalar("Bị trả lại", "select count(*) as so from gold.fct_trang_thai_bieu where bi_tra_lai"),
            scalar("Đang nháp", "select count(*) as so from gold.fct_trang_thai_bieu where trang_thai = 'nhap'"),
            scalar("Tỷ lệ đã duyệt (%)",
                   "select round(100.0 * count(*) filter (where da_duyet) / count(*), 1) as pct from gold.fct_trang_thai_bieu"),
            card("Tờ khai theo trạng thái",
                 "select trang_thai, count(*) as so from gold.fct_trang_thai_bieu group by 1 order by 2 desc",
                 "pie", 8, 6),
            card("Trạng thái theo kho",
                 "select kho, trang_thai, count(*) as so from gold.fct_trang_thai_bieu group by 1, 2 order by 1",
                 "bar", 16, 6, bar(["kho", "trang_thai"], "so", True)),
            card("Số tờ khai được duyệt theo ngày",
                 "select approved_at_utc::date as ngay, count(*) as so from gold.fct_trang_thai_bieu "
                 "where approved_at_utc is not null group by 1 order by 1",
                 "line", 12, 6, bar("ngay", "so")),
            card("Giờ trung bình từ trình đến duyệt – theo phòng",
                 "select coalesce(ten_phong, 'Chưa rõ') as phong, round(avg(gio_tu_trinh_den_duyet)::numeric, 1) as gio "
                 "from gold.fct_trang_thai_bieu where gio_tu_trinh_den_duyet > 0 group by 1 order by 2 desc",
                 "row", 12, 6, bar("phong", "gio")),
            card("Biểu đang chờ duyệt",
                 "select kho, ma_bieu, ten_bieu, ky, submitted_by as nguoi_trinh, submitted_at_utc as trinh_luc "
                 "from gold.fct_trang_thai_bieu where cho_duyet order by submitted_at_utc",
                 "table", 12, 6),
            card("Biểu bị trả lại",
                 "select kho, ma_bieu, ten_bieu, ky, returned_by as nguoi_tra, returned_at_utc as tra_luc "
                 "from gold.fct_trang_thai_bieu where bi_tra_lai order by returned_at_utc desc",
                 "table", 12, 6),
        ],
    },
    {
        "name": "2. Chất lượng dữ liệu (DQ)",
        "cards": [
            card("Kết quả các kiểm tra DQ",
                 "select kiem_tra, muc_do, so_dong_loi, tong_dong, "
                 "round(100.0 * so_dong_loi / nullif(tong_dong, 0), 1) as ty_le_loi_pct, chay_luc "
                 "from gold.dq_ket_qua_tong_hop order by so_dong_loi desc", "table", 24, 4),
            card("Tỷ lệ lỗi theo kiểm tra (%)",
                 "select kiem_tra, round(100.0 * so_dong_loi / nullif(tong_dong, 0), 1) as ty_le_loi_pct "
                 "from gold.dq_ket_qua_tong_hop order by 2 desc",
                 "row", 12, 6, bar("kiem_tra", "ty_le_loi_pct")),
            card("Độ phủ bảng phẳng theo kho (% biểu có số liệu đã duyệt dạng phẳng)",
                 "select kho, round(100.0 * count(*) filter (where has_bang_phang) / count(*), 1) as pct "
                 "from gold.dim_bieu group by 1 order by 2",
                 "row", 12, 6, bar("kho", "pct")),
            card("Phân quyền (ACL) trỏ tới biểu không tồn tại – theo kho",
                 "select kho, quyen, count(*) as so from gold.dq_acl_mo_coi group by 1, 2 order by 3 desc",
                 "table", 8, 6),
            card("Quy tắc hạn nộp trỏ tới biểu không tồn tại – theo kho",
                 "select kho, count(*) as so, count(*) filter (where dang_bat) as dang_bat "
                 "from gold.dq_han_nop_mo_coi group by 1 order by 2 desc", "table", 8, 6),
            card("Tờ khai đã duyệt nhưng thiếu số liệu phẳng",
                 "select kho, ma_bieu, ky, nguyen_nhan, approved_at_utc from gold.dq_sheet_da_duyet_thieu_so_lieu "
                 "order by approved_at_utc desc", "table", 8, 6),
            card("Chi tiết hạn nộp mồ côi (mã biểu cần rà soát)",
                 "select kho, ma_bieu, chu_ky, dang_bat, hieu_luc_tu from gold.dq_han_nop_mo_coi order by kho, ma_bieu",
                 "table", 24, 8),
        ],
    },
    {
        "name": "3. Chỉ tiêu Tỉnh ủy",
        "cards": [
            scalar("Số chỉ tiêu × kỳ", "select count(*) as so from gold.fct_chi_tieu_tinh_uy"),
            scalar("Có giá trị đã duyệt", "select count(gia_tri) as so from gold.fct_chi_tieu_tinh_uy"),
            scalar("Độ phủ số liệu (%)",
                   "select round(100.0 * count(gia_tri) / count(*), 2) as pct from gold.fct_chi_tieu_tinh_uy"),
            scalar("Số chỉ tiêu (không tính kỳ)", "select count(distinct chi_tieu_ma) as so from gold.fct_chi_tieu_tinh_uy"),
            card("Độ phủ số liệu theo khối (%)",
                 "select khoi, round(100.0 * count(gia_tri) / count(*), 2) as pct "
                 "from gold.fct_chi_tieu_tinh_uy group by 1 order by 2 desc",
                 "row", 12, 6, bar("khoi", "pct")),
            card("Số chỉ tiêu có giá trị – theo đơn vị chủ trì (top 10)",
                 "select coalesce(don_vi_chu_tri, 'Chưa gán') as don_vi, count(gia_tri) as so "
                 "from gold.fct_chi_tieu_tinh_uy group by 1 order by 2 desc limit 10",
                 "row", 12, 6, bar("don_vi", "so")),
            card("Số chỉ tiêu có giá trị theo kỳ gần nhất",
                 "select ky_ma, count(gia_tri) as so from gold.fct_chi_tieu_tinh_uy where gia_tri is not null "
                 "group by 1 order by 1 desc limit 12", "bar", 12, 6, bar("ky_ma", "so")),
            card("Chỉ tiêu có cả kế hoạch và thực hiện (top 20 theo % đạt)",
                 "select stt, ten_chi_tieu, don_vi_tinh, ky_ma, ke_hoach_nam, gia_tri, ty_le_dat_ke_hoach_pct "
                 "from gold.fct_chi_tieu_tinh_uy where ty_le_dat_ke_hoach_pct is not null "
                 "order by ty_le_dat_ke_hoach_pct desc limit 20", "table", 12, 6),
        ],
    },
    {
        "name": "4. Hoạt động hệ thống",
        "cards": [
            scalar("Người dùng (chưa xóa)", "select count(*) as so from gold.dim_nguoi_dung where not da_xoa"),
            scalar("Lượt đăng nhập", "select coalesce(sum(so_luot), 0) as so from gold.fct_hoat_dong_nguoi_dung where action = 'auth.login'"),
            scalar("Đăng nhập bị từ chối", "select coalesce(sum(so_luot), 0) as so from gold.fct_hoat_dong_nguoi_dung where action = 'auth.login_denied'"),
            scalar("Lượt nhập/trình/duyệt biểu", "select coalesce(sum(so_luot), 0) as so from gold.fct_hoat_dong_nguoi_dung where action in ('bieu.edit','bieu.submit','bieu.approve')"),
            card("Đăng nhập theo ngày",
                 "select ngay, sum(so_luot) as so from gold.fct_hoat_dong_nguoi_dung where action = 'auth.login' group by 1 order by 1",
                 "line", 12, 6, bar("ngay", "so")),
            card("Thao tác biểu theo ngày (nhập / trình / duyệt)",
                 "select ngay, action, sum(so_luot) as so from gold.fct_hoat_dong_nguoi_dung "
                 "where action in ('bieu.edit','bieu.submit','bieu.approve') group by 1, 2 order by 1",
                 "line", 12, 6, bar(["ngay", "action"], "so")),
            card("Hành động nghiệp vụ theo nhóm (không tính thao tác giao diện)",
                 "select nhom_hanh_dong, sum(so_luot) as so from gold.fct_hoat_dong_nguoi_dung "
                 "where not la_hanh_vi_giao_dien group by 1 order by 2 desc",
                 "row", 12, 6, bar("nhom_hanh_dong", "so")),
            card("Người dùng theo nhóm quyền",
                 "select coalesce(ma_nhom_quyen, 'Chưa gán') as nhom, count(*) as so from gold.dim_nguoi_dung "
                 "where not da_xoa group by 1 order by 2 desc",
                 "row", 12, 6, bar("nhom", "so")),
        ],
    },
    {
        "name": "5. Điều hành & Đề án XHCN",
        "cards": [
            scalar("Nhiệm vụ", "select count(*) as so from gold.fct_nhiem_vu"),
            scalar("Nhiệm vụ quá hạn", "select count(*) as so from gold.fct_nhiem_vu where qua_han"),
            scalar("Phản ánh", "select count(*) as so from gold.fct_phan_anh"),
            scalar("Giờ xử lý phản ánh TB", "select round(avg(gio_xu_ly)::numeric, 1) as gio from gold.fct_phan_anh"),
            card("Nhiệm vụ theo trạng thái",
                 "select trang_thai, count(*) as so from gold.fct_nhiem_vu group by 1 order by 2 desc",
                 "pie", 8, 6),
            card("Phản ánh theo lĩnh vực",
                 "select coalesce(linh_vuc, 'Khác') as linh_vuc, count(*) as so from gold.fct_phan_anh group by 1 order by 2 desc",
                 "row", 16, 6, bar("linh_vuc", "so")),
            card("Phản ánh theo tổ dân phố (top 10)",
                 "select coalesce(to_dan_pho, 'Chưa rõ') as to_dan_pho, count(*) as so from gold.fct_phan_anh "
                 "group by 1 order by 2 desc limit 10", "row", 12, 6, bar("to_dan_pho", "so")),
            card("Đề án XHCN – số báo cáo theo loại & trạng thái duyệt",
                 "select case loai when 'nv' then 'Nhiệm vụ' else 'Tiêu chí' end as loai, trang_thai_duyet, count(*) as so "
                 "from gold.fct_tien_do_de_an_xhcn group by 1, 2",
                 "bar", 12, 6, bar(["loai", "trang_thai_duyet"], "so", True)),
            card("Đề án XHCN – % tiến độ trung bình theo kỳ",
                 "select ky_ma, case loai when 'nv' then 'Nhiệm vụ' else 'Tiêu chí' end as loai, round(avg(pct)) as pct "
                 "from gold.fct_tien_do_de_an_xhcn group by 1, 2 order by 1",
                 "bar", 12, 6, bar(["ky_ma", "loai"], "pct")),
        ],
    },
    {
        "name": "6. Tài sản công",
        "cards": [
            scalar("Số tài sản", "select count(*) as so from gold.fct_tai_san_cong"),
            scalar("Nguyên giá (tỷ đồng)", "select round(sum(nguyen_gia) / 1e9, 1) as ty from gold.fct_tai_san_cong"),
            scalar("Giá trị còn lại (tỷ đồng)", "select round(sum(gia_tri_con_lai) / 1e9, 1) as ty from gold.fct_tai_san_cong"),
            scalar("Số đơn vị quản lý", "select count(distinct ten_don_vi) as so from gold.fct_tai_san_cong"),
            card("Nguyên giá theo loại tài sản (tỷ đồng, top 10)",
                 "select coalesce(ten_loai, 'Khác') as loai, round(sum(nguyen_gia) / 1e9, 1) as ty "
                 "from gold.fct_tai_san_cong group by 1 order by 2 desc nulls last limit 10",
                 "row", 12, 7, bar("loai", "ty")),
            card("Nguyên giá theo đơn vị (tỷ đồng, top 10)",
                 "select ten_don_vi, round(sum(nguyen_gia) / 1e9, 1) as ty from gold.fct_tai_san_cong "
                 "group by 1 order by 2 desc nulls last limit 10", "row", 12, 7, bar("ten_don_vi", "ty")),
            card("Tài sản ghi tăng theo năm",
                 "select extract(year from ngay_ghi_tang)::int as nam, count(*) as so from gold.fct_tai_san_cong "
                 "where ngay_ghi_tang is not null group by 1 order by 1",
                 "bar", 12, 6, bar("nam", "so")),
            card("Tài sản giá trị cao nhất (top 10)",
                 "select ma_tai_san, ten_tai_san, ten_loai, ten_don_vi, nguyen_gia, gia_tri_con_lai "
                 "from gold.fct_tai_san_cong order by nguyen_gia desc nulls last limit 10", "table", 12, 6),
        ],
    },
]

# Câu hỏi tra cứu có tham số (không nằm trong dashboard)
LOOKUP_CARDS = [
    {
        "name": "Tra cứu số liệu biểu đã duyệt (theo mã biểu + kỳ)",
        "sql": ("select thu_tu_dong, loai_dong, nhan_cot, coalesce(gia_tri_so::text, gia_tri_chu) as gia_tri "
                "from gold.fct_so_lieu_da_duyet "
                "where ma_bieu = {{ma_bieu}} and ky = {{ky}} "
                "order by ma_dong, thu_tu_dong, thu_tu_cot limit 2000"),
        "display": "table",
        "tags": {"ma_bieu": ("Mã biểu", "NS-01-2"), "ky": ("Kỳ", "D2026-11-26")},
    },
    {
        "name": "Danh sách biểu và tình trạng bảng phẳng",
        "sql": ("select kho, ma_bieu, ten_bieu, ten_phong, loai_ky, has_bang_phang, da_khoa, da_ngung "
                "from gold.dim_bieu order by kho, ma_bieu"),
        "display": "table",
        "tags": {},
    },
]
