-- AUTO-GENERATED: ALL TABLE DDLs by schema (908 tables, ioc_laocai dump 26/11/2026)


-- ============================================================
-- SCHEMA: bao_cao_tm  (6 tables)
-- ============================================================

CREATE TABLE bao_cao_tm.bctm_bao_cao (
    id uuid NOT NULL,
    site character varying(32) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    hinh_thuc character varying(16) NOT NULL COLLATE pg_catalog."C",
    mau_id uuid,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    han date,
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    noi_dung text NOT NULL,
    so_chot jsonb,
    chot_luc_utc timestamp without time zone,
    y_kien character varying(2000),
    trinh_luc_utc timestamp without time zone,
    trinh_boi_ten character varying(256),
    ban_hanh_luc_utc timestamp without time zone,
    ban_hanh_boi_ten character varying(256),
    tep_word_id uuid,
    phien_ban integer NOT NULL,
    nguoi_tao_id uuid NOT NULL,
    nguoi_tao character varying(64) NOT NULL,
    nguoi_tao_ten character varying(256) NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone,
    CONSTRAINT ck_bctm_bao_cao_hinh_thuc CHECK (((hinh_thuc)::text = ANY ((ARRAY['mau'::character varying, 'de_cuong'::character varying])::text[]))),
    CONSTRAINT ck_bctm_bao_cao_site CHECK (((site)::text = ANY ((ARRAY['so-y-te'::character varying, 'khcn'::character varying, 'so-tai-chinh'::character varying])::text[]))),
    CONSTRAINT ck_bctm_bao_cao_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['soan'::character varying, 'cho_duyet'::character varying, 'da_ban_hanh'::character varying])::text[])))
);

CREATE TABLE bao_cao_tm.bctm_cai_dat (
    site character varying(32) NOT NULL COLLATE pg_catalog."C",
    bat boolean NOT NULL,
    pham_vi character varying(16) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_boi character varying(256),
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_bctm_cai_dat_pham_vi CHECK (((pham_vi)::text = ANY ((ARRAY['quan_tri'::character varying, 'tat_ca'::character varying])::text[]))),
    CONSTRAINT ck_bctm_cai_dat_site CHECK (((site)::text = ANY ((ARRAY['so-y-te'::character varying, 'khcn'::character varying, 'so-tai-chinh'::character varying])::text[])))
);

CREATE TABLE bao_cao_tm.bctm_mau (
    id uuid NOT NULL,
    site character varying(32) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    loai_ky character varying(8) COLLATE pg_catalog."C",
    mo_ta character varying(2000),
    noi_dung text NOT NULL,
    so_the integer NOT NULL,
    phien_ban integer NOT NULL,
    nguoi_tao_id uuid NOT NULL,
    nguoi_tao character varying(64) NOT NULL,
    nguoi_tao_ten character varying(256) NOT NULL,
    nguoi_sua_ten character varying(256),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone,
    CONSTRAINT ck_bctm_mau_loai_ky CHECK (((loai_ky IS NULL) OR ((loai_ky)::text = ANY ((ARRAY['thang'::character varying, 'quy'::character varying, 'nam'::character varying])::text[])))),
    CONSTRAINT ck_bctm_mau_site CHECK (((site)::text = ANY ((ARRAY['so-y-te'::character varying, 'khcn'::character varying, 'so-tai-chinh'::character varying])::text[])))
);

CREATE TABLE bao_cao_tm.bctm_muc (
    id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    ma character varying(32) NOT NULL,
    tieu_de character varying(500) NOT NULL,
    yeu_cau character varying(4000),
    cha_id uuid,
    thu_tu integer NOT NULL,
    chi_tieu_json jsonb NOT NULL,
    giao_phong_json jsonb NOT NULL,
    giao_tai_khoan_json jsonb NOT NULL,
    han date,
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    y_kien character varying(2000),
    noi_dung text NOT NULL,
    phien_ban integer NOT NULL,
    nguoi_sua_ten character varying(256),
    sua_luc_utc timestamp without time zone,
    CONSTRAINT ck_bctm_muc_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['chua_giao'::character varying, 'dang_viet'::character varying, 'da_gui'::character varying, 'can_bo_sung'::character varying, 'da_nhan'::character varying])::text[])))
);

CREATE TABLE bao_cao_tm.bctm_muc_tep (
    id uuid NOT NULL,
    muc_id uuid NOT NULL,
    tep_id uuid NOT NULL,
    ten character varying(255) NOT NULL,
    co bigint NOT NULL,
    nguoi_id uuid NOT NULL,
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE bao_cao_tm.bctm_phien_ban (
    id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    so integer NOT NULL,
    noi_dung text NOT NULL,
    ghi_chu character varying(500) NOT NULL,
    nguoi_id uuid NOT NULL,
    nguoi_ten character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL
);


-- ============================================================
-- SCHEMA: ioc_dean_xhcn  (16 tables)
-- ============================================================

CREATE TABLE ioc_dean_xhcn.de_an_bao_cao (
    ma_nv character varying(32) NOT NULL COLLATE pg_catalog."C",
    ngay character varying(10) NOT NULL,
    nguoi character varying(256) NOT NULL,
    kq character varying(4000) NOT NULL,
    sp character varying(4000) NOT NULL,
    kk character varying(4000) NOT NULL,
    kn character varying(4000) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_dean_xhcn.de_an_moc (
    ma_nv character varying(32) NOT NULL COLLATE pg_catalog."C",
    ma_moc character varying(48) NOT NULL COLLATE pg_catalog."C",
    pct integer,
    xong character varying(10),
    CONSTRAINT ck_de_an_moc_pct CHECK (((pct IS NULL) OR ((pct >= 0) AND (pct <= 100))))
);

CREATE TABLE ioc_dean_xhcn.de_an_nhat_ky (
    id uuid NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nv character varying(32) COLLATE pg_catalog."C",
    noi_dung character varying(5000) NOT NULL,
    CONSTRAINT ck_de_an_nhat_ky_loai CHECK (((loai)::text = ANY ((ARRAY['bao-cao'::character varying, 'y-kien'::character varying, 'nhap-tep'::character varying, 'dua-len'::character varying, 'phan-quyen'::character varying])::text[])))
);

CREATE TABLE ioc_dean_xhcn.de_an_phan_quyen (
    id uuid NOT NULL,
    loai_doi_tuong character varying(8) NOT NULL COLLATE pg_catalog."C",
    khoa_doi_tuong character varying(128) NOT NULL COLLATE pg_catalog."C",
    vai_tro character varying(16) NOT NULL COLLATE pg_catalog."C",
    pham_vi character varying(4000) NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL,
    CONSTRAINT ck_de_an_phan_quyen_loai CHECK (((loai_doi_tuong)::text = ANY ((ARRAY['user'::character varying, 'phong'::character varying, 'nhom'::character varying])::text[]))),
    CONSTRAINT ck_de_an_phan_quyen_vai_tro CHECK (((vai_tro)::text = ANY ((ARRAY['bao_cao'::character varying, 'chi_dao'::character varying, 'tong_hop'::character varying, 'quan_tri'::character varying])::text[])))
);

CREATE TABLE ioc_dean_xhcn.de_an_y_kien (
    id uuid NOT NULL,
    ma_nv character varying(32) NOT NULL COLLATE pg_catalog."C",
    nd character varying(4000) NOT NULL,
    nguoi character varying(256) NOT NULL,
    ngay character varying(10) NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    boi character varying(256) NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_bao_cao (
    id uuid NOT NULL,
    loai character varying(4) NOT NULL,
    ma character varying(16) NOT NULL,
    phan character varying(8) NOT NULL,
    ky_ma character varying(16) NOT NULL,
    pct integer NOT NULL,
    tien_do character varying(8) NOT NULL,
    ket_qua character varying(8000) NOT NULL,
    vuong_mac character varying(8000) NOT NULL,
    de_xuat character varying(8000) NOT NULL,
    tep text NOT NULL,
    duyet character varying(16) NOT NULL,
    nop_boi character varying(256) NOT NULL,
    nop_ten character varying(256) NOT NULL,
    nop_luc_utc timestamp without time zone NOT NULL,
    duyet_boi character varying(256),
    duyet_ten character varying(256),
    duyet_luc_utc timestamp without time zone,
    ly_do_tra character varying(4000),
    phien_ban integer NOT NULL,
    ngay_so_lieu date,
    CONSTRAINT ck_xh_bao_cao_duyet CHECK (((duyet)::text = ANY ((ARRAY['nhap'::character varying, 'cho'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying])::text[]))),
    CONSTRAINT ck_xh_bao_cao_loai CHECK (((loai)::text = ANY ((ARRAY['tc'::character varying, 'nv'::character varying])::text[])))
);

CREATE TABLE ioc_dean_xhcn.xh_bao_cao_lich_su (
    id uuid NOT NULL,
    loai character varying(4) NOT NULL,
    ma character varying(16) NOT NULL,
    phan character varying(8) NOT NULL,
    ky_ma character varying(16) NOT NULL,
    hanh_dong character varying(16) NOT NULL,
    noi_dung text NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_co_quan (
    ma character varying(16) NOT NULL,
    ten character varying(256) NOT NULL,
    ten_day_du character varying(256) NOT NULL,
    loai character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_don_doc (
    id uuid NOT NULL,
    ma_cq_nhan character varying(16) NOT NULL,
    loai character varying(4) NOT NULL,
    ma character varying(16) NOT NULL,
    phan character varying(8),
    ky_ma character varying(16) NOT NULL,
    noi_dung character varying(4000) NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    da_xem_luc_utc timestamp without time zone
);

CREATE TABLE ioc_dean_xhcn.xh_ke_hoach (
    id uuid NOT NULL,
    tt integer NOT NULL,
    dia_ban character varying(8) NOT NULL,
    nam integer NOT NULL,
    muc_tieu integer NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_ke_hoach_lich_su (
    id uuid NOT NULL,
    tt integer NOT NULL,
    dia_ban character varying(8) NOT NULL,
    noi_dung text NOT NULL,
    can_cu character varying(1000),
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_ky (
    ma character varying(16) NOT NULL,
    loai character varying(8) NOT NULL,
    nhan character varying(64) NOT NULL,
    bat_dau date NOT NULL,
    ket_thuc date NOT NULL,
    han_nhap date NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_moc (
    id uuid NOT NULL,
    ma_nv character varying(16) NOT NULL,
    thu_tu integer NOT NULL,
    khi character varying(256) NOT NULL,
    noi_dung character varying(4000) NOT NULL,
    han_ngay date
);

CREATE TABLE ioc_dean_xhcn.xh_nhiem_vu (
    ma character varying(16) NOT NULL,
    tt integer NOT NULL,
    phan character varying(4) NOT NULL,
    nhom character varying(8) NOT NULL,
    ten character varying(4000) NOT NULL,
    chu_tri character varying(1000) NOT NULL,
    ma_cq_chu_tri character varying(16),
    thu_truong character varying(1000) NOT NULL,
    phoi_hop character varying(4000) NOT NULL,
    thoi_han character varying(4000) NOT NULL,
    han_ngay date,
    san_pham character varying(4000) NOT NULL,
    lanh_dao character varying(1000) NOT NULL,
    giao character varying(8) NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_tai_khoan (
    ten_dang_nhap character varying(256) NOT NULL,
    ma_co_quan character varying(16) NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE ioc_dean_xhcn.xh_tieu_chi (
    tt integer NOT NULL,
    nhom character varying(8) NOT NULL,
    ten character varying(4000) NOT NULL,
    nam_chu character varying(256) NOT NULL,
    nam_dat_lc integer NOT NULL,
    nam_dat_ty integer NOT NULL,
    chu_tri character varying(1000) NOT NULL,
    ma_cq_chu_tri character varying(16),
    lanh_dao character varying(1000) NOT NULL
);


-- ============================================================
-- SCHEMA: ioc_dieu_hanh  (8 tables)
-- ============================================================

CREATE TABLE ioc_dieu_hanh.asxh_cau_hinh (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    du_lieu text NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(128)
);

CREATE TABLE ioc_dieu_hanh.asxh_dong (
    id uuid NOT NULL,
    tep_id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    stt integer NOT NULL,
    don_vi character varying(256) NOT NULL,
    don_vi_chuan character varying(256) NOT NULL,
    du_lieu text NOT NULL
);

CREATE TABLE ioc_dieu_hanh.asxh_tep (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    ma_tep character varying(64) NOT NULL COLLATE pg_catalog."C",
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    ten character varying(512) NOT NULL,
    ky character varying(32),
    ngay_nhap character varying(40),
    ngay_tep character varying(40),
    ngay_chot character varying(40),
    ngoai text NOT NULL,
    luu_y text NOT NULL,
    loi text NOT NULL,
    phu text NOT NULL,
    nguon character varying(16) NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(128),
    CONSTRAINT ck_asxh_tep_loai CHECK (((loai)::text = ANY ((ARRAY['btxh'::character varying, 'ncc'::character varying, 'bhyt'::character varying, 'chitra'::character varying, 'ngheo'::character varying, 'nhao'::character varying])::text[])))
);

CREATE TABLE ioc_dieu_hanh.cap_xa_thiet_lap (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    cau_hinh_nhom text,
    ngay_tinh character varying(10) NOT NULL,
    danh_muc text,
    cap_nhat_luc_utc timestamp without time zone,
    cap_nhat_boi character varying(128)
);

CREATE TABLE ioc_dieu_hanh.danh_muc (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    loai character varying(64) NOT NULL COLLATE pg_catalog."C",
    ma character varying(64) NOT NULL COLLATE pg_catalog."C",
    ten character varying(256) NOT NULL,
    khu_vuc character varying(128),
    thu_tu integer NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    nap_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_danh_muc_loai CHECK (((loai)::text = ANY (ARRAY[('to_dan_pho'::character varying)::text, ('linh_vuc_phan_anh'::character varying)::text, ('trang_thai_nhiem_vu'::character varying)::text]))),
    CONSTRAINT ck_danh_muc_nguon CHECK (((nguon)::text = ANY (ARRAY[('mau'::character varying)::text, ('cgov'::character varying)::text, ('congdanso'::character varying)::text])))
);

CREATE TABLE ioc_dieu_hanh.nhiem_vu (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    trich_yeu character varying(2000) NOT NULL,
    nguon_giao character varying(256) NOT NULL,
    don_vi_chu_tri character varying(256) NOT NULL,
    nguoi_chu_tri character varying(256),
    ngay_giao date NOT NULL,
    han_hoan_thanh date NOT NULL,
    ngay_hoan_thanh date,
    trang_thai character varying(32) NOT NULL COLLATE pg_catalog."C",
    nap_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(128),
    cap_nhat_luc_utc timestamp without time zone,
    ghi_chu character varying(2000),
    han_goc date,
    kenh_giao character varying(16),
    lich_su text,
    ngay_cap_nhat date,
    nguon_du_lieu character varying(16),
    nhom character varying(16),
    phan_tram integer,
    so_van_ban character varying(128),
    thuong_xuyen boolean DEFAULT false NOT NULL,
    tien_do character varying(512),
    CONSTRAINT ck_nhiem_vu_nguon CHECK (((nguon)::text = ANY ((ARRAY['mau'::character varying, 'cgov'::character varying, 'capxa'::character varying])::text[]))),
    CONSTRAINT ck_nhiem_vu_trang_thai CHECK (((trang_thai)::text = ANY (ARRAY[('hoan_thanh'::character varying)::text, ('dang_thuc_hien'::character varying)::text])))
);

CREATE TABLE ioc_dieu_hanh.nhiem_vu_tep (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    ma_nhiem_vu character varying(128) NOT NULL COLLATE pg_catalog."C",
    ma_tep character varying(64) NOT NULL COLLATE pg_catalog."C",
    ten character varying(512) NOT NULL,
    loai character varying(256) NOT NULL,
    kich_thuoc bigint NOT NULL,
    ngay character varying(10) NOT NULL,
    noi_dung bytea NOT NULL,
    tao_luc_utc timestamp without time zone NOT NULL,
    tao_boi character varying(128)
);

CREATE TABLE ioc_dieu_hanh.phan_anh (
    id uuid NOT NULL,
    ma_co_quan character varying(64) NOT NULL COLLATE pg_catalog."C",
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    ma character varying(64) NOT NULL COLLATE pg_catalog."C",
    ma_linh_vuc character varying(64) NOT NULL COLLATE pg_catalog."C",
    linh_vuc character varying(256) NOT NULL,
    ma_to_dan_pho character varying(64) NOT NULL COLLATE pg_catalog."C",
    to_dan_pho character varying(256) NOT NULL,
    khu_vuc character varying(128),
    phong_xu_ly character varying(256) NOT NULL,
    thoi_diem_tiep_nhan_utc timestamp without time zone NOT NULL,
    han_xu_ly_utc timestamp without time zone,
    thoi_diem_xu_ly_utc timestamp without time zone,
    trang_thai character varying(32) NOT NULL COLLATE pg_catalog."C",
    nap_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_phan_anh_nguon CHECK (((nguon)::text = ANY (ARRAY[('mau'::character varying)::text, ('congdanso'::character varying)::text]))),
    CONSTRAINT ck_phan_anh_trang_thai CHECK (((trang_thai)::text = ANY (ARRAY[('dang_xu_ly'::character varying)::text, ('da_xu_ly'::character varying)::text])))
);


-- ============================================================
-- SCHEMA: ioc_khcnbc_bieu  (88 tables)
-- ============================================================

CREATE TABLE ioc_khcnbc_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_khcnbc_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_khcnbc_bieu.khcn_pbgdpl (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_chu_de_tuyen_tr text,
    hinh_thuc_tuyen_truyen_p text,
    doi_tuong text,
    so_cuoc_luot_to_chuc numeric(28,6),
    so_luot_nguoi_tham_gia numeric(28,6),
    thoi_gian text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.khcn_pl01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_dau_tu text,
    don_vi_lap_bao_cao_de_xu text,
    thoi_gian_thuc_hien_du_k text,
    tong_muc_dau_tu_du_kien__tong_so numeric(28,6),
    tong_muc_dau_tu_du_kien__trong_do__von_dau_tu_cong_ngan__91a4e6 numeric(28,6),
    tong_muc_dau_tu_du_kien__trong_do__von_dau_tu_cong_ngan__19bb29 numeric(28,6),
    tong_muc_dau_tu_du_kien__trong_do__von_dau_tu_cong_ngan__492dde numeric(28,6),
    tong_muc_dau_tu_du_kien__trong_do__cac_nguon_von_hop_phap_k numeric(28,6),
    ke_hoach_von_nam_2026_da__tong_so numeric(28,6),
    ke_hoach_von_nam_2026_da__trong_do__ngan_sach_tw numeric(28,6),
    ke_hoach_von_nam_2026_da__trong_do__ngan_sach_tinh numeric(28,6),
    giai_ngan_kh_von_nam_202__tong_so numeric(28,6),
    giai_ngan_kh_von_nam_202__trong_do__ngan_sach_tw numeric(28,6),
    giai_ngan_kh_von_nam_202__trong_do__ngan_sach_tinh numeric(28,6),
    tien_do_thuc_hien_phe_du__to_trinh_cua_chu_dau_tu text,
    tien_do_thuc_hien_phe_du__bao_cao_tham_dinh_cua_so text,
    tien_do_thuc_hien_phe_du__quyet_dinh_phe_duyet_chu text,
    tinh_hinh_thuc_hien text
);

CREATE TABLE ioc_khcnbc_bieu.khcn_pl02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_nhiem_vu text,
    chu_dau_tu text,
    hinh_thuc_thuc_hien text,
    thoi_gian_thuc_hien text,
    nhu_cau_kinh_phi_du_kien__tong_cong numeric(28,6),
    nhu_cau_kinh_phi_du_kien__nsnn numeric(28,6),
    nhu_cau_kinh_phi_du_kien__nguon_von_hop_phap_khac numeric(28,6),
    du_toan_nsnn_giao_nam_20 numeric(28,6),
    so_uoc_giai_ngan_den_nga numeric(28,6),
    tien_do_thuc_hien text,
    cam_ket_thuc_hien text,
    kho_khan_vuong_mac text
);

CREATE TABLE ioc_khcnbc_bieu.khcn_pl03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_nhiem_vu text,
    hinh_thuc_thuc_hien text,
    thoi_gian_thuc_hien text,
    tong_du_kien_kinh_phi_gi numeric(28,6),
    nam_2026__tong_cong numeric(28,6),
    nam_2026__nsnn numeric(28,6),
    nam_2026__nguon_von_hop_phap_khac numeric(28,6),
    nam_2027__tong_cong numeric(28,6),
    nam_2027__nsnn numeric(28,6),
    nam_2027__nguon_von_hop_phap_khac numeric(28,6),
    nam_2028__tong_cong numeric(28,6),
    nam_2028__nsnn numeric(28,6),
    nam_2028__nguon_von_hop_phap_khac numeric(28,6),
    nam_2029__tong_cong numeric(28,6),
    nam_2029__nsnn numeric(28,6),
    nam_2029__nguon_von_hop_phap_khac numeric(28,6),
    nam_2030__tong_cong numeric(28,6),
    nam_2030__nsnn numeric(28,6),
    nam_2030__nguon_von_hop_phap_khac numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_011_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    co_quan_co_tham_quyen_co text,
    ngay_thang_nam_cong_nhan text,
    don_vi_chu_tri text,
    tac_gia text,
    tom_tat_noi_dung_chu_yeu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_011_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    loai_hinh_nhiem_vu text,
    khoa_hoc_tu_nhien numeric(28,6),
    khoa_hoc_ky_thuat_va_con numeric(28,6),
    khoa_hoc_nong_nghiep numeric(28,6),
    khoa_hoc_giao_duc_dao_ta numeric(28,6),
    khoa_hoc_xa_hoi numeric(28,6),
    khoa_hoc_nhan_van numeric(28,6),
    tong_so numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_011_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_san_pham_cong_trinh text,
    co_quan_chu_tri_xay_dung text,
    hieu_qua_kinh_te_xa_hoi text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    linh_vuc text,
    kinh_phi_dau_tu_ung_dung numeric(28,6),
    mot_so_cong_nghe_moi_con text,
    du_kien_phuong_an_phat_t__tu_nghien_cuu_phat_trien text,
    du_kien_phuong_an_phat_t__phoi_hop_nghien_cuu text,
    du_kien_phuong_an_phat_t__mua_nhan_chuyen_giao text,
    du_kien_phuong_an_phat_t__thong_qua_du_an_dau_tu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    linh_vuc text,
    tong_gia_tri_san_pham_di numeric(28,6),
    nang_suat_lao_dong_trieu numeric(28,6),
    kinh_phi_dau_tu_ung_dung numeric(28,6),
    so_lao_dong_nghien_cuu_u numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    doanh_nghiep_san_xuat_sa text,
    ma_so_thue text,
    kinh_phi_dau_tu_phat_tri__tu_doanh_nghiep numeric(28,6),
    kinh_phi_dau_tu_phat_tri__ho_tro_tu_ngan_sach numeric(28,6),
    kinh_phi_dau_tu_phat_tri__nguon_khac numeric(28,6),
    doanh_thu_trieu_dong numeric(28,6),
    tong_so_lao_dong_nguoi numeric(28,6),
    so_lao_dong_phat_trien_d numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_cong_nghe text,
    muc_dich_quy_mo_du_kien text,
    du_kien_phuong_an_phat_t__tu_nghien_cuu_phat_trien text,
    du_kien_phuong_an_phat_t__phoi_hop_nghien_cuu text,
    du_kien_phuong_an_phat_t__mua_nhan_chuyen_giao text,
    du_kien_phuong_an_phat_t__keu_goi_dau_tu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep text,
    ma_so_thue text,
    cong_nghe_duoc_nghien_cu text,
    kinh_phi_ung_dung_doi_mo numeric(28,6),
    doanh_thu_trieu_dong numeric(28,6),
    so_lao_dong_nghien_cuu_p numeric(28,6),
    tong_so_lao_dong_nguoi numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_012_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    don_vi_tinh text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_014 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    ten_van_ban_thoa_thuan_c text,
    ben_giao_cong_nghe_ten_d text,
    ben_nhan_cong_nghe_ten_d text,
    tong_gia_tri_cong_nghe_c numeric(28,6),
    hinh_thuc_chuyen_giao__du_an_dau_tu_danh_dau_x text,
    hinh_thuc_chuyen_giao__mua_ban_doc_lap_danh_dau text,
    hinh_thuc_chuyen_giao__hinh_thuc_khac_ghi_ten_h text,
    doi_tuong_cong_nghe_chuy text,
    linh_vuc_cong_nghe_chuye text,
    san_pham_cua_cong_nghe_c text,
    thoi_han_van_ban_thoa_th text,
    ben_nhan_la_doanh_nghiep text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_015_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    nhiem_vu_kh_cn text,
    su_dung_ngan_sach_nha_nu__cap_quoc_gia numeric(28,6),
    su_dung_ngan_sach_nha_nu__cap_bo numeric(28,6),
    su_dung_ngan_sach_nha_nu__cap_tinh numeric(28,6),
    su_dung_ngan_sach_nha_nu__cap_co_so numeric(28,6),
    khong_su_dung_ngan_sach numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_015_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    nhiem_vu text,
    su_dung_ngan_sach_nha_nu__nhiem_vu_kh_cn__nghien_cuu_co_ban numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_kh_cn__nghien_cuu_ung_dung numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_kh_cn__phat_trien_cong_nghe numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_kh_cn__phat_trien_gia_d9f541 numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_dmst__ung_dung_chuyen_84a10d numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_dmst__doi_moi_cong_ng_07456d numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_dmst__khoi_nghiep_sang_tao numeric(28,6),
    su_dung_ngan_sach_nha_nu__nhiem_vu_dmst__nhiem_vu_khac numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_kh_cn__nghien_cuu_co_ban numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_kh_cn__nghien_cuu_ung_dung numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_kh_cn__phat_trien_cong_nghe numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_kh_cn__phat_trien_giai_4b7bec numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_dmst__ung_dung_chuyen__c1d3d7 numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_dmst__doi_moi_cong_ngh_d74c22 numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_dmst__khoi_nghiep_sang_tao numeric(28,6),
    khong_su_dung_ngan_sach__nhiem_vu_dmst__nhiem_vu_khac numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_015_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    nguon_kinh_phi text,
    tong_kinh_phi numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_015_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    loai_nguon_tin_khoa_hoc text,
    su_dung_ngan_sach_nha_nu__mua_so_luong numeric(28,6),
    su_dung_ngan_sach_nha_nu__noi_sinh_so_luong numeric(28,6),
    khong_su_dung_ngan_sach__mua_so_luong numeric(28,6),
    khong_su_dung_ngan_sach__noi_sinh_so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_015_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so_du_lieu_khoa_h text,
    loai_co_so_du_lieu__thu_muc text,
    loai_co_so_du_lieu__tom_tat text,
    loai_co_so_du_lieu__toan_van text,
    tong_so_bieu_ghi numeric(28,6),
    cho_phep_khai_thac_truc__co text,
    cho_phep_khai_thac_truc__khong text,
    so_luot_khai_thac_su_dun numeric(28,6),
    ket_noi_den_he_thong_tho__co text,
    ket_noi_den_he_thong_tho__khong text,
    phuong_thuc_ket_noi text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_021_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_chuong_trinh_phat_tr text,
    tham_quyen_quyet_dinh_ph text,
    co_quan_de_nghi_tham_din text,
    nguon_von_thuc_hien_chuo text,
    gia_tri_chuong_trinh_tri numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_021_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    tham_quyen_quyet_dinh_ch text,
    du_an_co_nhap_khau_may_m__du_an_theo_luat_dau_tu numeric(28,6),
    du_an_co_nhap_khau_may_m__du_an_dau_tu_cong numeric(28,6),
    du_an_co_nhap_khau_may_m__du_an_ppp_doi_tac_cong_t numeric(28,6),
    loai_cong_nghe_cua_du_an__khuyen_khich_chuyen_giao__du_a_c74920 numeric(28,6),
    loai_cong_nghe_cua_du_an__khuyen_khich_chuyen_giao__du_a_a94bd2 numeric(28,6),
    loai_cong_nghe_cua_du_an__khuyen_khich_chuyen_giao__du_a_269559 numeric(28,6),
    loai_cong_nghe_cua_du_an__han_che_chuyen_giao_su_d__du_a_e8b383 numeric(28,6),
    loai_cong_nghe_cua_du_an__han_che_chuyen_giao_su_d__du_a_af96c5 numeric(28,6),
    loai_cong_nghe_cua_du_an__han_che_chuyen_giao_su_d__du_a_9db798 numeric(28,6),
    loai_cong_nghe_cua_du_an__nguy_co_tac_dong_xau_den__du_a_5c7cce numeric(28,6),
    loai_cong_nghe_cua_du_an__nguy_co_tac_dong_xau_den__du_a_e3b68f numeric(28,6),
    loai_cong_nghe_cua_du_an__nguy_co_tac_dong_xau_den__du_a_8cda16 numeric(28,6),
    du_an_bi_tu_choi_thuoc_d__du_an_theo_luat_dau_tu numeric(28,6),
    du_an_bi_tu_choi_thuoc_d__du_an_dau_tu_cong numeric(28,6),
    du_an_bi_tu_choi_thuoc_d__du_an_ppp_doi_tac_cong_t numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_023_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_nhiem_vu_khoa_hoc_va text,
    nganh_khoa_hoc_va_cong_n text,
    linh_vuc_ung_dung text,
    thong_tin_ve_to_chuc_ca__don_vi_chu_tri_thuc_hien text,
    thong_tin_ve_to_chuc_ca__don_vi_ung_dung_ket_qua text,
    thong_tin_ve_to_chuc_ca__dia_chi text,
    thoi_gian_thuc_hien_nhie text,
    dia_diem_thuc_hien_nhiem text,
    ket_qua_cap_giay_xac_nha__so_chung_nhan text,
    ket_qua_cap_giay_xac_nha__ngay_cap text,
    khong_cap_giay_xac_nhan text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_023_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_nhiem_vu_khoa_hoc_va text,
    nganh_khoa_hoc_va_cong_n text,
    linh_vuc_ung_dung text,
    thong_tin_ve_to_chuc_ca__don_vi_chu_tri_thuc_hien text,
    thong_tin_ve_to_chuc_ca__don_vi_ung_dung_ket_qua text,
    thong_tin_ve_to_chuc_ca__dia_chi text,
    thoi_gian_thuc_hien_nhie text,
    dia_diem_thuc_hien_nhiem text,
    ket_qua_cap_giay_xac_nha__so_chung_nhan text,
    ket_qua_cap_giay_xac_nha__ngay_cap text,
    khong_cap_giay_xac_nhan text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0510 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so_duoc_cap_giay text,
    ngay_cap_giay_chung_nhan text,
    so_ky_hieu_giay_chung_nh text,
    tinh_trang_hoat_dong_dan text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0511 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_nhiem_vu_khoa_hoc_co text,
    thong_tin_ve_to_chuc_de text,
    so_giay_xac_nhan_ngay_th text,
    danh_muc_ket_qua_hinh_th text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0512_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    chi_tieu text,
    so_luong_doanh_nghiep_du numeric(28,6),
    diem_trung_binh_trinh_do numeric(28,6),
    ty_le_doanh_nghiep_dat_m numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0512_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    diem_trung_binh numeric(28,6),
    nhan_xet_noi_bat_kho_kha text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0512_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ma_nganh_cxx text,
    ten_nganh_san_xuat text,
    so_doanh_nghiep_duoc_dan numeric(28,6),
    diem_trung_binh_ve_trinh numeric(28,6),
    doanh_nghiep_dat_muc_tru numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0513 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    nganh_linh_vuc_kinh_te_m text,
    tinh_trang_thuc_hien_dan text,
    so_luong_doanh_nghiep_th numeric(28,6),
    co_quan_don_vi_chu_tri_t text,
    ket_qua_noi_bat_dat_duoc text,
    tac_dong_buoc_dau_toi_ng text,
    kho_khan_vuong_mac_trong text,
    de_xuat_kien_nghi text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_0514 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    tieu_chi_chat_luong text,
    muc_do_dat_duoc text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_051_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    loai_hinh_to_chuc text,
    ket_qua_cap_giay_chung_n__cap_moi numeric(28,6),
    ket_qua_cap_giay_chung_n__sua_doi_bo_sung numeric(28,6),
    ket_qua_cap_giay_chung_n__giai_the_tuoc_quyen_thu numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_051_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    loai_hinh_to_chuc text,
    ket_qua_thanh_lap_don_vi__to_chuc_khoa_hoc_va_cong numeric(28,6),
    ket_qua_thanh_lap_don_vi__van_phong_dai_dien numeric(28,6),
    ket_qua_thanh_lap_don_vi__chi_nhanh numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_051_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    loai_hinh_to_chuc text,
    ket_qua_cap_giay_cong_nh__cap_moi numeric(28,6),
    ket_qua_cap_giay_cong_nh__thu_hoi_huy_bo_hieu_luc numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_052 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_053 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    loai_hinh_doanh_nghiep text,
    ket_qua_cap_giay_chung_n__cap_moi numeric(28,6),
    ket_qua_cap_giay_chung_n__sua_doi_bo_sung numeric(28,6),
    ket_qua_cap_giay_chung_n__thu_hoi_huy_bo_hieu_luc numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_054 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep_cong_ng text,
    nam_cap_giay_chung_nhan text,
    doanh_thu_ty_dong numeric(28,6),
    loi_nhuan_ty_dong numeric(28,6),
    doanh_thu_tu_san_pham_co numeric(28,6),
    tong_von_dau_tu_ty_dong numeric(28,6),
    so_lao_dong_nguoi numeric(28,6),
    gia_tri_xuat_khau_ty_don numeric(28,6),
    cong_nghe_su_dung_linh_v text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_055 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep text,
    ten_du_an_san_xuat_san_p text,
    linh_vuc_cong_nghe_cao_s text,
    ngay_cap_giay_chung_nhan text,
    tong_von_dau_tu_ty_dong numeric(28,6),
    quy_mo_lao_dong_nguoi numeric(28,6),
    tinh_hinh_hoat_dong_da_d text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_056 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep text,
    ten_du_an_san_xuat_san_p text,
    nam_cap_giay_chung_nhan text,
    doanh_thu_ty_dong numeric(28,6),
    loi_nhuan_ty_dong numeric(28,6),
    doanh_thu_tu_san_pham_co numeric(28,6),
    tong_von_dau_tu_ty_dong numeric(28,6),
    so_lao_dong_nguoi numeric(28,6),
    gia_tri_xuat_khau_ty_don numeric(28,6),
    cong_nghe_su_dung_linh_v text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_057 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_ca_nhan_duoc text,
    linh_vuc_ung_dung_cong_n text,
    noi_dung_hoat_dong_ung_d text,
    ngay_cap_giay_chung_nhan text,
    so_ky_hieu_giay_chung_nh text,
    tinh_trang_hoat_dong_dan text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_058 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_ca_nhan text,
    linh_vuc_ung_dung_cong_n text,
    noi_dung_hoat_dong_ung_d text,
    nam_cap_giay_chung_nhan text,
    doanh_thu_ty_dong numeric(28,6),
    loi_nhuan_ty_dong numeric(28,6),
    doanh_thu_tu_san_pham_co numeric(28,6),
    tong_von_dau_tu_ty_dong numeric(28,6),
    so_lao_dong_nguoi numeric(28,6),
    gia_tri_xuat_khau_ty_don numeric(28,6),
    cong_nghe_su_dung_giai_p text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_059 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_ca_nhan_duoc text,
    linh_vuc text,
    noi_dung_hoat_dong_nghie text,
    ngay_cap_giay_chung_nhan text,
    so_ky_hieu_giay_chung_nh text,
    tinh_trang_hoat_dong_dan text,
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_061 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_062 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    so_hieu_van_ban text,
    ten_van_ban text,
    co_quan_ban_hanh text,
    thoi_gian_ban_hanh text,
    thoi_han_hieu_luc text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_063_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    thong_tin text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_063_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep_du_an_d text,
    nganh_linh_vuc text,
    thoi_diem_dau_tu text,
    gia_tri_dau_tu_dong_viet numeric(28,6),
    ty_le_so_huu numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_063_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    chi_tieu_dong_viet_nam text,
    quy_nam_truoc numeric(28,6),
    ky_bao_cao numeric(28,6),
    luy_ke_tu_khi_thanh_lap numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_063_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    chi_tieu text,
    gia_tri_dong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_101_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_dao_tao_tuyen_t text,
    hinh_thuc_dao_tao_tuyen text,
    doi_tuong_chinh text,
    co_quan_to_chuc text,
    so_luot_nguoi numeric(28,6),
    thoi_gian text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_101_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    doi_tuong_shcn text,
    xac_lap_quyen_shcn_so_lu numeric(28,6),
    bao_ve_quyen_shcn__so_luot_huong_dan numeric(28,6),
    bao_ve_quyen_shcn__so_vu_duoc_huong_dan_va numeric(28,6),
    bao_ve_quyen_shcn__so_vu_duoc_giai_quyet numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_101_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    doi_tuong_quyen_shcn text,
    so_khoa_hoc_va_cong_nghe numeric(28,6),
    quan_ly_thi_truong numeric(28,6),
    cong_an numeric(28,6),
    hai_quan numeric(28,6),
    ubnd__ubnd_cap_tinh numeric(28,6),
    ubnd__ubnd_cap_huyen numeric(28,6),
    tong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_101_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    don_vi_tinh text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_101_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    don_vi text,
    tong_so_giai_phap_duoc_d numeric(28,6),
    tong_so_sang_kien_duoc_c numeric(28,6),
    tong_so_sang_kien_dang_d numeric(28,6),
    tong_so_tien_lam_loi_cua numeric(28,6),
    tong_so_tien_tra_thu_lao numeric(28,6),
    so_sang_kien_duoc_chuyen numeric(28,6),
    tong_so_tien_thu_duoc_tu numeric(28,6),
    tong_so_can_bo_duoc_nang numeric(28,6),
    pham_vi_anh_huong_cap_ti numeric(28,6),
    pham_vi_anh_huong_toan_q numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_111 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    thong_tu_quyet_dinh text,
    ngay_ban_hanh text,
    co_quan_ban_hanh text,
    ten_quy_chuan_ky_thuat text,
    ky_hieu_quy_chuan text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_112 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    so_tiep_nhan text,
    ten_to_chuc_ca_nhan_cong text,
    ten_san_pham_hang_hoa_di text,
    tieu_chuan text,
    quy_chuan_ky_thuat text,
    loai_hinh_danh_gia__dua_tren_ket_qua_tu_danh text,
    loai_hinh_danh_gia__dua_tren_ket_qua_chung_n text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_ca_nhan_da_d text,
    so_quyet_dinh_cap_giay_x text,
    ten_giai_thuong text,
    thoi_gian_to_chuc_xet_th text,
    so_luong_giai_thuong_da__to_chuc numeric(28,6),
    so_luong_giai_thuong_da__ca_nhan numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_131_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_thong_bao text,
    ngay_thong_bao text,
    ma_thong_bao text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_131_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_quan_to_chuc_nuoc text,
    noi_dung_cau_hoi text,
    noi_dung_tra_loi text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_131_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    hinh_thuc_tuyen_truyen text,
    noi_dung_tuyen_truyen text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_doanh_nghiep text,
    so_tiep_nhan_cong_bo text,
    so_giay_chung_nhan text,
    ngay_cap_giay_chung_nhan text,
    ten_hang_dong_goi_san_nh text,
    luong_danh_dinh_qn text,
    khoi_luong_bao_bi text,
    so_luong_san_xuat numeric(28,6),
    so_luong_nhap_khau numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_duoc_chi_din text,
    ten_phuong_tien_do_kiem text,
    so_luong_phuong_tien_do__tong numeric(28,6),
    so_luong_phuong_tien_do__dat numeric(28,6),
    so_luong_phuong_tien_do__khong_dat numeric(28,6),
    su_dap_ung_theo_quyet_di__ve_so_luong_phuong_tien text,
    su_dap_ung_theo_quyet_di__ve_thoi_gian_thuc_hien text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_phuong_tien_do text,
    ket_qua__so_co_so_duoc_kiem_tra numeric(28,6),
    ket_qua__so_phuong_tien_do_duoc_k numeric(28,6),
    ket_qua__so_co_so_vi_pham numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_phep_do text,
    ket_qua__so_co_so_duoc_kiem_tra numeric(28,6),
    ket_qua__so_phep_do_duoc_kiem_tra numeric(28,6),
    ket_qua__so_co_so_vi_pham numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_cua_hang_dong_goi_sa text,
    ket_qua__so_co_so_duoc_kiem_tra numeric(28,6),
    ket_qua__so_hang_dong_goi_san_duo numeric(28,6),
    ket_qua__so_co_so_vi_pham numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_bao_cao text,
    so_luong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_14_7 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_bao_cao text,
    don_vi_tinh text,
    so_luong_trong_ky_bao_ca numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_151_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    linh_vuc_san_pham_duoc_k text,
    tong_so_co_so_duoc_kiem numeric(28,6),
    so_lo_san_pham_duoc_kiem numeric(28,6),
    so_co_so_vi_pham numeric(28,6),
    so_co_so_bi_xu_ly numeric(28,6),
    so_san_pham_vi_pham_so_l numeric(28,6),
    ket_qua_xu_ly__tam_dung_san_xuat_luu_th numeric(28,6),
    ket_qua_xu_ly__xu_phat_vi_pham_hanh_chi__so_co_so_bi_xu_phat numeric(28,6),
    ket_qua_xu_ly__xu_phat_vi_pham_hanh_chi__so_tien_trieu_dong numeric(28,6),
    ket_qua_xu_ly__bien_phap_khac_phuc_hau text,
    ly_do_nhung_co_so_vi_pha text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_151_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    linh_vuc_hang_hoa_duoc_k text,
    tong_so_co_so_duoc_kiem numeric(28,6),
    so_lo_hang_hoa_duoc_kiem numeric(28,6),
    so_co_so_vi_pham numeric(28,6),
    so_co_so_bi_xu_ly numeric(28,6),
    so_hang_hoa_vi_pham_so_l numeric(28,6),
    ket_qua_xu_ly__tam_dung_san_xuat_luu_th numeric(28,6),
    ket_qua_xu_ly__xu_phat_vi_pham_hanh_chi__so_co_so_bi_xu_phat numeric(28,6),
    ket_qua_xu_ly__xu_phat_vi_pham_hanh_chi__so_tien_trieu_dong numeric(28,6),
    ket_qua_xu_ly__bien_phap_khac_phuc_hau text,
    ly_do_nhung_co_so_vi_pha text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_151_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_phan_nhom_hang_hoa text,
    linh_vuc_hang_hoa text,
    tong_so_hang_hoa_dang_ky__so_lo numeric(28,6),
    tong_so_hang_hoa_dang_ky__so_luong_khoi_luong_hang numeric(28,6),
    tong_so_hang_hoa_dang_ky__don_vi_tinh text,
    chat_luong__so_lo_dat numeric(28,6),
    chat_luong__so_lo_khong_dat numeric(28,6),
    chat_luong__so_lo_khong_hoan_thien_h numeric(28,6),
    chat_luong__so_lo_cho_ket_qua numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_151_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    co_so_duoc_kiem_tra_dinh__ten text,
    co_so_duoc_kiem_tra_dinh__dia_chi text,
    san_pham_hang_hoa_duoc_k__ten_hang_hoa text,
    san_pham_hang_hoa_duoc_k__linh_vuc_hang_hoa text,
    san_pham_hang_hoa_duoc_k__so_luong_khoi_luong numeric(28,6),
    san_pham_hang_hoa_duoc_k__don_vi_tinh text,
    so_hang_hoa_vi_pham__ve_chat_luong numeric(28,6),
    so_hang_hoa_vi_pham__ve_ho_so numeric(28,6),
    so_hang_hoa_vi_pham__khac numeric(28,6),
    bien_phap_xu_ly__nang_muc_bien_phap_quan text,
    bien_phap_xu_ly__tai_xuat_tai_che_danh_da text,
    bien_phap_xu_ly__tieu_huy_danh_dau_x text,
    bien_phap_xu_ly__chuyen_doi_muc_dich_su_d text,
    bien_phap_xu_ly__khac_danh_dau_x text,
    bien_phap_xu_ly__phat_tien_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_151_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so_duoc_ap_dung_b text,
    dia_chi text,
    ten_hang_hoa_nhom_phan_n text,
    thoi_han_mien text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_153 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_to_chuc_danh_gia_su text,
    so_quyet_dinh_chi_dinh_n text,
    hieu_luc_cua_quyet_dinh__chi_dinh_lan_dau text,
    hieu_luc_cua_quyet_dinh__thay_doi_bo_sung text,
    linh_vuc_duoc_chi_dinh_d__thu_nghiem text,
    linh_vuc_duoc_chi_dinh_d__chung_nhan text,
    linh_vuc_duoc_chi_dinh_d__giam_dinh text,
    linh_vuc_duoc_chi_dinh_d__kiem_dinh text,
    ten_so_hieu_quy_chuan_ky text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_161_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so text,
    so_giay_phep text,
    ngay_cap text,
    so_luong_nhan_vien_buc_x numeric(28,6),
    so_luong_thiet_bi_x_quan numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_161_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so text,
    dia_chi text,
    linh_vuc_hoat_dong_danh__y_te text,
    linh_vuc_hoat_dong_danh__cong_nghiep text,
    linh_vuc_hoat_dong_danh__khac text,
    hanh_vi_vi_pham_bi_xu_ly text,
    so_tien_da_xu_phat_trieu numeric(28,6),
    cac_diem_can_luu_y_ve_co text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_161_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_co_so text,
    dia_chi text,
    linh_vuc_hoat_dong_danh__y_te text,
    linh_vuc_hoat_dong_danh__cong_nghiep text,
    linh_vuc_hoat_dong_danh__khac text,
    hanh_vi_vi_pham_bi_xu_ly text,
    so_tien_da_xu_phat_trieu numeric(28,6),
    cac_diem_can_luu_y_ve_co text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_161_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_danh_gia text,
    thuc_hien_day_du__so_co_so numeric(28,6),
    thuc_hien_day_du__ty_le numeric(28,6),
    chua_thuc_hien_day_du__so_co_so numeric(28,6),
    chua_thuc_hien_day_du__ty_le numeric(28,6),
    chua_thuc_hien__so_co_so numeric(28,6),
    chua_thuc_hien__ty_le numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_162 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    y_hoc_hat_nhan_spect_spe numeric(28,6),
    xa_tri_co_60_linac_hdr_g numeric(28,6),
    dien_quang_x_quang_ct_ds numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_171 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    co_quan_ban_hanh text,
    loai_van_ban text,
    so_ky_hieu text,
    ngay_ban_hanh text,
    ten_trich_yeu text,
    linh_vuc text,
    noi_dung_ve_khoa_hoc_va text
);

CREATE TABLE ioc_khcnbc_bieu.tt47_172 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    linh_vuc text,
    so_cuoc_thanh_tra_kiem_t__tong_so numeric(28,6),
    so_cuoc_thanh_tra_kiem_t__thanh_lap_doan numeric(28,6),
    so_cuoc_thanh_tra_kiem_t__thanh_tra_doc_lap numeric(28,6),
    so_ca_nhan_duoc_thanh_tr__thanh_tra numeric(28,6),
    so_ca_nhan_duoc_thanh_tr__kiem_tra numeric(28,6),
    so_to_chuc_duoc_thanh_tr__thanh_tra numeric(28,6),
    so_to_chuc_duoc_thanh_tr__kiem_tra numeric(28,6),
    ket_qua__so_co_vi_pham__tong_so numeric(28,6),
    ket_qua__so_co_vi_pham__ca_nhan numeric(28,6),
    ket_qua__so_co_vi_pham__to_chuc numeric(28,6),
    ket_qua__so_quyet_dinh_xu_phat_ha__tong_so numeric(28,6),
    ket_qua__so_quyet_dinh_xu_phat_ha__ca_nhan numeric(28,6),
    ket_qua__so_quyet_dinh_xu_phat_ha__to_chuc numeric(28,6),
    ket_qua__so_tien_vi_pham__tong_so numeric(28,6),
    ket_qua__so_tien_vi_pham__ca_nhan numeric(28,6),
    ket_qua__so_tien_vi_pham__to_chuc numeric(28,6),
    ket_qua__so_tien_kien_nghi_thu_ho numeric(28,6),
    ket_qua__so_tien_xu_ly_tai_san_vi__tong_so numeric(28,6),
    ket_qua__so_tien_xu_ly_tai_san_vi__tich_thu_thanh_tien numeric(28,6),
    ket_qua__so_tien_xu_ly_tai_san_vi__tieu_huy_thanh_tien numeric(28,6),
    ket_qua__so_tien_xu_phat_vi_pham__tong_so numeric(28,6),
    ket_qua__so_tien_xu_phat_vi_pham__ca_nhan numeric(28,6),
    ket_qua__so_tien_xu_phat_vi_pham__to_chuc numeric(28,6),
    ket_qua__so_tien_da_thu_tu_ket_qu__tong_so numeric(28,6),
    ket_qua__so_tien_da_thu_tu_ket_qu__ca_nhan numeric(28,6),
    ket_qua__so_tien_da_thu_tu_ket_qu__to_chuc numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_181 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    kinh_phi_trung_uong_thon numeric(28,6),
    kinh_phi_do_ubnd_cap_tin numeric(28,6),
    kinh_phi_thuc_hien numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_183_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_hoat_dong text,
    so_luong numeric(28,6),
    kinh_phi_trieu_dong__phe_duyet numeric(28,6),
    kinh_phi_trieu_dong__thuc_hien numeric(28,6),
    ket_qua_so_luong__du_thao_co_che_chinh_sac numeric(28,6),
    ket_qua_so_luong__ket_qua_du_bao numeric(28,6),
    ket_qua_so_luong__quy_trinh_quy_pham numeric(28,6),
    ket_qua_so_luong__mo_hinh numeric(28,6),
    ket_qua_so_luong__phuong_phap_nghien_cuu numeric(28,6),
    ket_qua_so_luong__bai_bao numeric(28,6),
    ket_qua_so_luong__so_do_ban_do numeric(28,6),
    ket_qua_so_luong__co_so_du_lieu numeric(28,6),
    ket_qua_so_luong__cac_san_pham_khac numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_183_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_hoat_dong text,
    so_du_an numeric(28,6),
    kinh_phi_trieu_dong__phe_duyet numeric(28,6),
    kinh_phi_trieu_dong__thuc_hien numeric(28,6),
    ket_qua_so_luong__so_du_an_dang_van_hanh numeric(28,6),
    ket_qua_so_luong__so_du_an_da_tra_no_thay numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_191_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    don_vi_tinh text,
    ket_qua numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_191_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung text,
    so_luong_nguoi__dao_tao_trong_nuoc numeric(28,6),
    so_luong_nguoi__dao_tao_nuoc_ngoai numeric(28,6),
    tong_kinh_phi_dao_tao_bo numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_191_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    chuc_danh text,
    so_luong numeric(28,6),
    gioi_tinh__nam numeric(28,6),
    gioi_tinh__nu numeric(28,6),
    do_tuoi__35_tuoi numeric(28,6),
    do_tuoi__35_50_tuoi numeric(28,6),
    do_tuoi__50_tuoi numeric(28,6),
    trinh_do_chuyen_mon__tien_sy numeric(28,6),
    trinh_do_chuyen_mon__thac_sy numeric(28,6),
    trinh_do_chuyen_mon__dai_hoc numeric(28,6),
    trinh_do_chuyen_mon__cao_dang numeric(28,6),
    trinh_do_chuyen_mon__trung_cap numeric(28,6),
    trinh_do_tin_hoc__trung_cap_tro_len numeric(28,6),
    trinh_do_tin_hoc__chung_chi numeric(28,6),
    trinh_do_ngoai_ngu__dai_hoc_tro_len numeric(28,6),
    trinh_do_ngoai_ngu__chung_chi numeric(28,6),
    chung_chi_boi_duong_theo numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_192 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    tieu_chi text,
    to_chuc_khoa_hoc_va_cong__ubnd_cap_tinh numeric(28,6),
    to_chuc_khoa_hoc_va_cong__co_quan_chuyen_mon_cap_t numeric(28,6),
    to_chuc_khoa_hoc_va_cong__co_quan_chuyen_mon_cap_h numeric(28,6),
    to_chuc_khoa_hoc_va_cong__don_vi_su_nghiep_va_doan numeric(28,6),
    co_so_giao_duc_dai_hoc numeric(28,6)
);

CREATE TABLE ioc_khcnbc_bieu.tt47_194 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    ten_du_an text,
    quyet_dinh_dau_tu text,
    chu_dau_tu text,
    dia_diem_xay_dung text,
    thoi_gian_thuc_hien__khoi_cong text,
    thoi_gian_thuc_hien__hoan_thanh text,
    kinh_phi__tong_so_von_dau_tu_duoc numeric(28,6),
    kinh_phi__ngan_sach_nha_nuoc__trung_uong numeric(28,6),
    kinh_phi__ngan_sach_nha_nuoc__dia_phuong numeric(28,6),
    kinh_phi__ngan_sach_ngoai_nha_nuoc__nguon_trong_nuoc numeric(28,6),
    kinh_phi__ngan_sach_ngoai_nha_nuoc__nguon_nuoc_ngoai numeric(28,6),
    kinh_phi__kinh_phi_duoc_phan_bo_lu numeric(28,6),
    kinh_phi__ke_hoach_von_nam_bao_cao numeric(28,6),
    hang_muc_dau_tu text
);


-- ============================================================
-- SCHEMA: ioc_phuonglaocai_bieu  (236 tables)
-- ============================================================

CREATE TABLE ioc_phuonglaocai_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_phuonglaocai_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_phuonglaocai_bieu.asxh_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ho_ten text,
    ngay_sinh text,
    gioi_tinh text,
    dan_toc text,
    to_dan_pho text,
    dien_huong text,
    muc_huong numeric(28,6),
    truy_linh numeric(28,6),
    loai_truy_linh text,
    hinh_thuc_nhan text,
    ngan_hang text,
    nguoi_nhan_thay text,
    chu_tk_khac_ten text,
    so_quyet_dinh text,
    ngay_quyet_dinh text,
    thang_bat_dau text,
    dang_tat text,
    muc_do_kt text,
    so_dien_thoai text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.asxh_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    bien_dong text,
    ho_ten text,
    nam_sinh numeric(28,6),
    to_dan_pho text,
    dien_huong text,
    muc_huong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.asxh_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    khu_vuc text,
    so_luot numeric(28,6),
    so_nguoi numeric(28,6),
    tro_cap_thang numeric(28,6),
    truy_linh numeric(28,6),
    so_tang numeric(28,6),
    so_giam numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.asxh_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_tro_cap text,
    nhom text,
    kv1_luot numeric(28,6),
    kv1_kinh_phi numeric(28,6),
    kv2_luot numeric(28,6),
    kv2_kinh_phi numeric(28,6),
    kv3_luot numeric(28,6),
    kv3_kinh_phi numeric(28,6),
    kv4_luot numeric(28,6),
    kv4_kinh_phi numeric(28,6),
    kv5_luot numeric(28,6),
    kv5_kinh_phi numeric(28,6),
    kv6_luot numeric(28,6),
    kv6_kinh_phi numeric(28,6),
    tong_luot numeric(28,6),
    tong_kinh_phi numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.asxh_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi text,
    gia_tri numeric(28,6),
    ma text
);

CREATE TABLE ioc_phuonglaocai_bieu.b01a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_2 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_3 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_4 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_5 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_6 numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_tong_so_7 numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_chia_theo_ten numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_chia_theo_ten_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b01tcd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_cong_tong_so_luot_tiep_1 numeric(28,6),
    tong_cong_tong_so_nguoi_duoc_tiep_2 numeric(28,6),
    tong_cong_tong_so_vu_viec_3 numeric(28,6),
    tong_cong_tong_so_doan_dong_nguoi_4 numeric(28,6),
    tiep_thuong_xuyen_so_luot_tiep_5 numeric(28,6),
    tiep_thuong_xuyen_so_nguoi_duoc_tiep_6 numeric(28,6),
    tiep_thuong_xuyen_so_vu_viec_7 numeric(28,6),
    tiep_thuong_xuyen_trong_do_doan_dong_nguoi_so_do numeric(28,6),
    tiep_thuong_xuyen_trong_do_doan_dong_nguoi_so_ng numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_2 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_3 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_4 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_5 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_6 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_2 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_3 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_4 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_5 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_6 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b02xld (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_don_1 numeric(28,6),
    so_don_da_xu_ly_2 numeric(28,6),
    so_don_du_dieu_kien_xu_ly_3 numeric(28,6),
    so_don_thuoc_tham_quyen_4 numeric(28,6),
    so_vu_viec_thuoc_tham_quyen_5 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_tong_so_don_6 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_2 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_3 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_4 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_5 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_tong_so_don_12 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_th numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_th_2 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_2 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_3 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_4 numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_tong numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan_2 numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan_3 numeric(28,6),
    so_don_khong_thuoc_tham_quyen_tong_so_don_23 numeric(28,6),
    so_don_khong_thuoc_tham_quyen_phan_loai_theo_ket numeric(28,6),
    so_don_khong_thuoc_tham_quyen_phan_loai_theo_ket_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_tong_san_luong_luong_thuc_co_hat_2026 numeric(28,6),
    tong_san_luong_luong_thuc_co_hat numeric(28,6),
    cay_lua_sl_lua numeric(28,6),
    cay_lua_lua_dong_xuan_dt numeric(28,6),
    cay_lua_lua_dong_xuan_ns numeric(28,6),
    cay_lua_lua_dong_xuan_sl numeric(28,6),
    cay_lua_lua_mua_dt_gieo_cay numeric(28,6),
    cay_lua_lua_mua_dt_thu_hoach numeric(28,6),
    cay_lua_lua_mua_ns numeric(28,6),
    cay_lua_lua_mua_sl numeric(28,6),
    cay_ngo_sl_ngo numeric(28,6),
    cay_ngo_vu_dong_2025_dt numeric(28,6),
    cay_ngo_vu_dong_2025_ns numeric(28,6),
    cay_ngo_vu_dong_2025_sl numeric(28,6),
    cay_ngo_vu_xuan_dt numeric(28,6),
    cay_ngo_vu_xuan_ns numeric(28,6),
    cay_ngo_vu_xuan_sl numeric(28,6),
    cay_ngo_vu_mua_dt_gieo_trong numeric(28,6),
    cay_ngo_vu_mua_dt_thu_hoach numeric(28,6),
    cay_ngo_vu_mua_ns numeric(28,6),
    cay_ngo_vu_mua_sl numeric(28,6),
    san_luong_ltch_so_voi_ke_hoach numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b03a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_van_ban_quy_pham_phap_luat_vbqppl_phai_duoc_r numeric(28,6),
    so_van_ban_quy_pham_phap_luat_vbqppl_phai_duoc_r_2 numeric(28,6),
    ket_qua_xu_ly_vbqppl_sau_ra_soat_trong_ky_bao_ca numeric(28,6),
    ket_qua_xu_ly_vbqppl_sau_ra_soat_trong_ky_bao_ca_2 numeric(28,6),
    ket_qua_xu_ly_vbqppl_chua_xu_ly_xong_cua_cac_ky numeric(28,6),
    ket_qua_xu_ly_vbqppl_chua_xu_ly_xong_cua_cac_ky_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b04a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tuyen_truyen_vien_phap_luat_cap_xa_nguoi_tong numeric(28,6),
    so_tuyen_truyen_vien_phap_luat_cap_xa_nguoi_tron numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_4 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_thi_tim_hieu_phap_luat numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_thi_tim_hieu_phap_luat_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v text,
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_2 text,
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_4 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_2 text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_3 text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_4 text
);

CREATE TABLE ioc_phuonglaocai_bieu.b04gqtc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_don_to_cao_thuoc_tham_quyen_1 numeric(28,6),
    tong_so_vu_viec_2 numeric(28,6),
    phan_tich_ket_qua_dang_xem_xet_dieu_kien_thu_ly numeric(28,6),
    phan_tich_ket_qua_da_thu_ly_giai_quyet_4 numeric(28,6),
    phan_tich_ket_qua_khong_thu_ly_5 numeric(28,6),
    phan_tich_ket_qua_rut_don_dinh_chi_giai_quyet_6 numeric(28,6),
    tong_so_ket_luan_ban_hanh_trong_ky_7 numeric(28,6),
    to_cao_lan_dau_to_cao_dung_8 numeric(28,6),
    to_cao_lan_dau_to_cao_sai_9 numeric(28,6),
    to_cao_lan_dau_to_cao_co_dung_co_sai_10 numeric(28,6),
    to_cao_tiep_to_cao_tiep_dung_11 numeric(28,6),
    to_cao_tiep_to_cao_tiep_sai_12 numeric(28,6),
    to_cao_tiep_to_cao_tiep_co_dung_co_sai_13 numeric(28,6),
    kien_nghi_thu_hoi_cho_nha_nuoc_tien_trd_14 numeric(28,6),
    kien_nghi_thu_hoi_cho_nha_nuoc_dat_m2_15 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_tien_trd_16 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_dat_m2_17 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_so_to_chuc_duoc_tra numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_so_ca_nhan_duoc_tra numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_to_chuc_20 numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_ca_nhan_21 numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_trong_do_can_bo_cong numeric(28,6),
    chuyen_co_quan_dieu_tra_so_vu_23 numeric(28,6),
    chuyen_co_quan_dieu_tra_so_doi_tuong_24 numeric(28,6),
    chuyen_co_quan_dieu_tra_trong_do_can_bo_cong_chu numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b05b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt_a numeric(28,6),
    b text,
    so_to_hoa_giai_va_hoa_giai_vien_so_to_hoa_giai_t numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_2 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_3 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_4 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_5 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_6 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_7 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_2 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_3 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_4 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_tha numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_2 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_3 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_4 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_ty_le_hoa_giai_thanh_18 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_chua_giai_qu numeric(28,6),
    kinh_phi_ho_tro_cho_to_hoa_giai_hoa_giai_vien_do numeric(28,6),
    kinh_phi_ho_tro_cho_to_hoa_giai_hoa_giai_vien_do_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b06a_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_khai_sinh_truong_hop_tong_so_1 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_trong_do_nu_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_nguoi_nuoc_ngoai_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din_3 numeric(28,6),
    dang_ky_ket_hon_tong_so_cap_7 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_la_cong_dan_vie numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_la_cong_dan_vie_2 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_2 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_3 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_4 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_5 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b06a_ii (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_tong_so numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_2 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_3 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_4 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_5 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_6 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_7 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_8 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_9 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_10 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_lai_12 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_tong_so_1 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_lai_20 numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_moi_tong_so_cap_21 numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_moi_trong_do_ket_hon numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_lai_23 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b06c_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_nhan_cha_me_con_2 numeric(28,6),
    thay_doi_ho_tich_3 numeric(28,6),
    cai_chinh_ho_tich_4 numeric(28,6),
    bo_sung_thong_tin_ho_tich_5 numeric(28,6),
    xac_dinh_lai_dan_toc_6 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_2 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_3 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_4 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_5 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b06c_ii (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_giam_sat_viec_giam_ho_2 numeric(28,6),
    dang_ky_nhan_cha_me_con_3 numeric(28,6),
    thay_doi_ho_tich_4 numeric(28,6),
    cai_chinh_ho_tich_5 numeric(28,6),
    bo_sung_thong_tin_ho_tich_6 numeric(28,6),
    ghi_vao_so_cac_thay_doi_ho_tich_khac_7 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_ket_hon numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_ket_hon_2 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b08a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_1 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_2 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_3 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_4 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_5 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_6 numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n_2 numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n_3 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_thon text,
    ten_san_pham text,
    chu_the_thuc_hien text,
    kh_2026 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_tong_so_san_pham numeric(28,6),
    ket_qua_thuc_hien_nam_2026_duy_tri_hang_sao_da_d numeric(28,6),
    ket_qua_thuc_hien_nam_2026_duy_tri_hang_sao_da_d_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_phat_trien_san_pham_m numeric(28,6),
    so_voi_kh_giao numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.b09a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    chung_thuc_ban_sao_tu_ban_chinh_so_luong_ban_sao numeric(28,6),
    chung_thuc_ban_sao_tu_ban_chinh_so_luong_ban_sao_2 numeric(28,6),
    chung_thuc_ban_sao_tu_ban_chinh_phi_chung_thuc_b numeric(28,6),
    chung_thuc_chu_ky_trong_giay_to_van_ban_so_viec numeric(28,6),
    chung_thuc_chu_ky_trong_giay_to_van_ban_phi_chun numeric(28,6),
    chung_thuc_chu_ky_nguoi_dich_so_viec_chung_thuc numeric(28,6),
    chung_thuc_chu_ky_nguoi_dich_phi_chung_thuc_chu numeric(28,6),
    so_viec_chung_thuc_hop_dong_giao_dich_so_viec_ch numeric(28,6),
    so_viec_chung_thuc_hop_dong_giao_dich_phi_chung numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    nhom text,
    muc_thiet_hai text,
    loai text,
    giai_doan_quy_mo text,
    dvt text,
    khoi_luong numeric(28,6),
    don_gia_trieu_dong numeric(28,6),
    thanh_tien_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b14a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_giam_sat_viec_giam_ho_2 numeric(28,6),
    nhan_cha_me_con_3 numeric(28,6),
    thay_doi_ho_tich_4 numeric(28,6),
    cai_chinh_ho_tich_5 numeric(28,6),
    bo_sung_thong_tin_ho_tich_6 numeric(28,6),
    xac_dinh_lai_dan_toc_7 numeric(28,6),
    xac_nhan_thong_tin_ho_tich_8 numeric(28,6),
    cap_ban_sao_trich_luc_ho_tich_9 numeric(28,6),
    ghi_vao_so_cac_thay_doi_ho_tich_khac_10 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_2 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_3 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_4 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b16 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_xa text,
    du_uoc_th_nam_2026_ty_le_tham_gia_bhyt numeric(28,6),
    du_uoc_th_nam_2026_ty_le_gia_dinh_van_hoa numeric(28,6),
    du_uoc_th_nam_2026_ty_le_thon_van_hoa numeric(28,6),
    du_uoc_th_nam_2026_ty_le_lao_dong_qua_dao_tao numeric(28,6),
    du_uoc_th_nam_2026_ty_le_lao_dong_qua_dao_tao_co numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_tham_gia_bhyt numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_gia_dinh_van_hoa numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_thon_van_hoa numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_lao_dong_qua_dao_tao numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_lao_dong_qua_dao_tao_c numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b17 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_xa text,
    ke_hoach_ty_le_ho_gia_dinh_thuc_hien_phan_loai_c numeric(28,6),
    ke_hoach_ty_le_thu_gom_xu_ly_rac_thai_ran_sinh_h numeric(28,6),
    ket_qua_thuc_hien_nam_2026_ty_le_ho_gia_dinh_thu numeric(28,6),
    ket_qua_thuc_hien_nam_2026_ty_le_thu_gom_xu_ly_r numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_ty_le_ho_gia_dinh_th numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_ty_le_thu_gom_xu_ly numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b4_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    danh_muc_du_an text,
    quyet_dinh_dau_tu_so_ngay_thang_nam_ban_hanh text,
    quyet_dinh_dau_tu_tong_muc_dau_tu_tong_so numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_nstw numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_ns_ti numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_ns_xa numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_nguon numeric(28,6),
    luy_ke_von_tu_khoi_cong_toi_het_nam_2025 numeric(28,6),
    ke_hoach_von_giao_nam_2026_tong_so numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_nstw numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_ns_tinh numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_ngan_sach_xa numeric(28,6),
    giai_ngan_nam_2026_tong_so numeric(28,6),
    giai_ngan_nam_2026_trong_do_nstw numeric(28,6),
    giai_ngan_nam_2026_trong_do_ns_tinh numeric(28,6),
    giai_ngan_nam_2026_trong_do_ngan_sach_xa numeric(28,6),
    ty_le_giai_ngan numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.b4_3a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_thu text,
    du_toan_tinh_giao numeric(28,6),
    trong_do_ns_cap_tren_huong numeric(28,6),
    trong_do_thu_ngan_sach_xa numeric(28,6),
    du_toan_xa_giao numeric(28,6),
    trong_do_ns_cap_tren_huong_2 numeric(28,6),
    trong_do_thu_ngan_sach_xa_2 numeric(28,6),
    th_den_15_10_2026 numeric(28,6),
    trong_do_ngan_sach_tw numeric(28,6),
    trong_do_ns_tinh numeric(28,6),
    trong_do_ns_huyen numeric(28,6),
    trong_do_ngan_sach_xa numeric(28,6),
    so_kh_tinh_giao numeric(28,6),
    so_kh_xa_giao numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b4_3b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_don_vi text,
    du_toan_tinh_giao numeric(28,6),
    du_toan_xa_giao numeric(28,6),
    thuc_hien_den_ngay_15_10_2026 numeric(28,6),
    so_sach_du_toan_tinh_giao numeric(28,6),
    so_sach_du_toan_xa_giao numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.b5_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cho text,
    dia_chi text,
    dien_tich_hien_trang_dang_su_dung_m2 numeric(28,6),
    ty_le_dien_tich_chua_co_mo numeric(28,6),
    ho_so_phap_ly text,
    vi_tri_ranh_gioi_su_dung_dat text,
    nguoi_dung_ra_quan_ly_hoac_dau_thau_voi_xa_cu text,
    co_so_ha_tang_hien_co text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.b5_1b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cho text,
    dia_chi text,
    dien_tich_dang_su_dung_m numeric(28,6),
    so_ki_ot numeric(28,6),
    ho_kinh_doanh numeric(28,6),
    ho_so_phap_ly text,
    don_vi_quan_ly text,
    co_so_ha_tang_ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.b5_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_tuyen_duong text,
    ly_trinh_tu_km_diem_dau text,
    ly_trinh_den_km_diem_cuoi text,
    tong_chieu_dai_km numeric(28,6),
    be_rong_nen_duong_m numeric(28,6),
    be_rong_mat_duong_m numeric(28,6),
    ket_cau_mat_duong_km_btxm numeric(28,6),
    ket_cau_mat_duong_km_btn numeric(28,6),
    ket_cau_mat_duong_km_lang_nhua numeric(28,6),
    ket_cau_mat_duong_km_da_dam numeric(28,6),
    ket_cau_mat_duong_km_cap_phoi numeric(28,6),
    ket_cau_mat_duong_km_duong_dat numeric(28,6),
    cap_duong_duong_do_thi numeric(28,6),
    cap_duong_iii numeric(28,6),
    cap_duong_iv numeric(28,6),
    cap_duong_v numeric(28,6),
    cap_duong_vi numeric(28,6),
    cap_duong_duong_do_thi_2 numeric(28,6),
    cap_duong_a_gtnt numeric(28,6),
    cap_duong_b_gtnt numeric(28,6),
    cap_duong_cap_c_d_chua_vao_cap numeric(28,6),
    phan_loai_duong_tot numeric(28,6),
    phan_loai_duong_tb numeric(28,6),
    phan_loai_duong_xau numeric(28,6),
    phan_loai_duong_rat_xau numeric(28,6),
    phan_loai_duong_mo_ta_tom_tat_hien_trang numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_15 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_16 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_17 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_18 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_19 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_20 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_21 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_22 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_23 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_24 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bc_25 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text,
    ky_21ab70 text
);

CREATE TABLE ioc_phuonglaocai_bieu.bcgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    truong text,
    diem_truong numeric(28,6),
    lop numeric(28,6),
    cbql numeric(28,6),
    giao_vien numeric(28,6),
    nhan_vien numeric(28,6),
    hien_co numeric(28,6),
    duoc_giao numeric(28,6),
    thieu_so_bien_che numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.bhoc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    nam_hoc text,
    truong_thcs_so_1_tran_yen numeric(28,6),
    truong_thcs_so_2_tran_yen numeric(28,6),
    tong_so_hoc_sinh_bo_hoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.bhyt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    bhyt_tu_nguyen_ho_gia_dinh_da_het_han numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_het_han_26_10_25_11 numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_het_han_sau_25_11 numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_cong numeric(28,6),
    bhyt_dan_toc_thieu_so_da_het_han numeric(28,6),
    bhyt_dan_toc_thieu_so_het_han_26_10_25_11 numeric(28,6),
    bhyt_dan_toc_thieu_so_het_han_sau_25_11 numeric(28,6),
    bhyt_dan_toc_thieu_so_cong numeric(28,6),
    het_han_trong_30_ngay_2_loai numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    so_doi_tuong numeric(28,6),
    muc_tro_cap numeric(28,6),
    truy_linh numeric(28,6),
    tong_so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    thang_truoc numeric(28,6),
    tang numeric(28,6),
    giam numeric(28,6),
    so_phai_tt numeric(28,6),
    he_so numeric(28,6),
    muc_chuan numeric(28,6),
    muc_thang numeric(28,6),
    so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    thang_truoc numeric(28,6),
    tang numeric(28,6),
    giam numeric(28,6),
    so_phai_tt numeric(28,6),
    he_so numeric(28,6),
    muc_chuan numeric(28,6),
    muc_thang numeric(28,6),
    so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    so_doi_tuong numeric(28,6),
    muc_tien numeric(28,6),
    so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    so_doi_tuong numeric(28,6),
    muc_tien numeric(28,6),
    so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ho_ten text,
    ngay_sinh text,
    doi_tuong text,
    dia_chi text,
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    muc_tro_cap numeric(28,6),
    truy_linh numeric(28,6),
    tong_so_tien numeric(28,6),
    ghi_chu text,
    nkt_dbn text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ho_ten text,
    ngay_sinh text,
    doi_tuong text,
    dia_chi text,
    muc_tro_cap numeric(28,6),
    truy_linh numeric(28,6),
    tong_so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    ho_ten text,
    ngay_sinh text,
    doi_tuong text,
    dia_chi text,
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    muc_tro_cap numeric(28,6),
    truy_linh numeric(28,6),
    tong_so_tien numeric(28,6),
    so_quyet_dinh text,
    ngay_quyet_dinh text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    ma_xp text,
    ho_ten text,
    ngay_sinh text,
    doi_tuong text,
    dia_chi text,
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    so_tien numeric(28,6),
    ly_do text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    ho_ten text,
    ngay_sinh text,
    doi_tuong text,
    dia_chi text,
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    so_tien numeric(28,6),
    truy_linh numeric(28,6),
    tong_so numeric(28,6),
    so_quyet_dinh text,
    ngay_quyet_dinh text,
    noi_dung text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    hinh_thuc text,
    ho_ten_nguoi_chet text,
    doi_tuong text,
    ho_ten_nguoi_huong text,
    dia_chi text,
    so_quyet_dinh text,
    ngay_quyet_dinh text,
    so_tien numeric(28,6),
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ho_ten text,
    so_so_tro_cap text,
    so_phieu_linh text,
    so_tien numeric(28,6),
    so_thang numeric(28,6),
    tong_thuc_linh numeric(28,6),
    chu_tai_khoan text,
    so_tai_khoan text,
    ngan_hang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ho_ten text,
    doi_tuong text,
    dia_chi text,
    so_quyet_dinh text,
    ngay_quyet_dinh text,
    so_tien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    da_tam_ung numeric(28,6),
    da_chi_tra numeric(28,6),
    con_lai numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.btxh_15 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien text,
    so_doi_tuong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.cbcc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    don_vi text,
    so_co_mat numeric(28,6),
    bien_che_duoc_giao numeric(28,6),
    vi_tri_con_trong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.cbt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    truong_thon text,
    pho_truong_thon text,
    bi_thu_chi_bo text,
    truong_ban_ctmt text,
    to_truong_to_bao_ve_antt text,
    chi_hoi_truong_phu_nu text,
    chi_hoi_truong_nong_dan text,
    chi_hoi_truong_ccb text,
    bi_thu_chi_doan text,
    nhan_vien_y_te_thon text,
    phu_trach_loa_truyen_thanh text
);

CREATE TABLE ioc_phuonglaocai_bieu.cnt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai text,
    ten_cong_trinh_vi_tri text,
    chieu_dai_m numeric(28,6),
    chieu_rong_m numeric(28,6),
    ket_cau text,
    tinh_trang text
);

CREATE TABLE ioc_phuonglaocai_bieu.cqg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_truong text,
    muc_do_dat_chuan_2026 text,
    muc_do_dat_chuan_2027 text,
    muc_do_dat_chuan_2028 text,
    muc_do_dat_chuan_2029 text,
    du_kien_de_nghi_cong_nhan text,
    tham_quyen_quan_ly text,
    tieu_chuan_chua_dat_noi_dung_can_dau_tu text
);

CREATE TABLE ioc_phuonglaocai_bieu.csgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_truong_sau_sap_xep text,
    truong_chinh_phan_hieu text,
    thon_dat_co_so text,
    dia_ban text,
    co_so_truoc_sap_xep_tai_dia_diem text,
    ghi_chu_truong_moi_hinh_thanh_tu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ct_btxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ky_chi_tra text,
    so_luot numeric(28,6),
    so_nguoi numeric(28,6),
    tro_cap_thang numeric(28,6),
    truy_linh numeric(28,6),
    tong_chi_tra numeric(28,6),
    tang_nguoi numeric(28,6),
    giam_nguoi numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.db_hdnd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt_1 numeric(28,6),
    ho_va_ten_2 text,
    nam_sinh_3 numeric(28,6),
    gioi_tinh_4 text,
    dan_toc_5 text,
    don_vi_bau_cu_6 text,
    to_dai_bieu_7 text,
    chuc_danh_trong_to_8 text,
    ban_hdnd_9 text,
    nghe_nghiep_chuc_vu_khi_bau_cu_3_2026_10 text,
    chuyen_mon_nghiep_vu_11 text,
    ly_luan_chinh_tri_12 text,
    tai_cu_13 text
);

CREATE TABLE ioc_phuonglaocai_bieu.dc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc_xa_cu text,
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    quy_mo_ho_nguoi_ho numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.dddt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    so_nguoi numeric(28,6),
    ty_le numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.dg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    quyet_dinh_phe_duyet_ket_qua text,
    khu_dat text,
    so_thua numeric(28,6),
    dien_tich_m numeric(28,6),
    tien_trung_dau_gia_ty_dong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.diem (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    loai text,
    ten text,
    thon text,
    kinh_do numeric(28,6),
    vi_do numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.dmt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    ten text,
    khu_vuc_cu text,
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    dien_tich_ha numeric(28,6),
    khoang_cach_km numeric(28,6),
    dang_vien numeric(28,6),
    dtts numeric(28,6),
    thon_van_hoa numeric(28,6),
    thon_thong_minh numeric(28,6),
    thon_so numeric(28,6),
    kinh_do numeric(28,6),
    vi_do numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.dn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_hinh text,
    dang_hoat_dong numeric(28,6),
    trong_danh_sach numeric(28,6),
    ngung_giai_the_chua_hoat_dong text,
    co_cau_nganh_nghe text
);

CREATE TABLE ioc_phuonglaocai_bieu.dong_bo_log (
    id uuid NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    thao_tac character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) COLLATE pg_catalog."C",
    ket_qua character varying(16) NOT NULL COLLATE pg_catalog."C",
    ghi_chu character varying(1000),
    dia_chi_ip character varying(64)
);

CREATE TABLE ioc_phuonglaocai_bieu.dtl (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    dvt text,
    dot_1 numeric(28,6),
    dot_2 numeric(28,6),
    cong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.gcn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    so_lieu numeric(28,6),
    nguon text
);

CREATE TABLE ioc_phuonglaocai_bieu.gdvh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon_cu text,
    khu_vuc text,
    so_ho numeric(28,6),
    gia_dinh_van_hoa numeric(28,6),
    ty_le numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.gpmb (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ma text,
    du_an text,
    vi_tri text,
    dt_can_gpmb_ha numeric(28,6),
    da_gpmb_ha numeric(28,6),
    ty_le numeric(28,6),
    ho_anh_huong numeric(28,6),
    ho_da_chi_tra numeric(28,6),
    kinh_phi_da_chi_tra_ty_dong numeric(28,6),
    vuong_mac text,
    ket_qua text
);

CREATE TABLE ioc_phuonglaocai_bieu.gt_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_duong text,
    so_tuyen numeric(28,6),
    km_chieu_dai numeric(28,6),
    km_tot numeric(28,6),
    km_trung_binh numeric(28,6),
    km_xau_xuong_cap numeric(28,6),
    km_chua_dau_tu numeric(28,6),
    km_da_cung_hoa numeric(28,6),
    ty_le_cung_hoa numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.hdmbd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_thon text,
    khu_vuc text,
    tong_so_ho numeric(28,6),
    so_ho_co_hd_mua_ban_dien numeric(28,6),
    ty_le numeric(28,6),
    ty_le_ghi_o_mau_4 numeric(28,6),
    thon_thuoc_vung_mau_06 text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    mt_phuong_2026 text,
    mt_tinh_2026 text,
    mt_2027 text,
    co_quan text,
    ket_qua numeric(28,6),
    ket_qua_chu text,
    ky_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ioc_13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    lanh_dao text,
    chu_tri text,
    cv_van_phong text,
    cv_chuyen_mon text,
    tien_do text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.kh_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    muc_danh_gia text,
    tong_so numeric(28,6),
    thu_ngan_sach numeric(28,6),
    thuong_mai_dich_vu_ttcn numeric(28,6),
    nong_lam_thuy_san numeric(28,6),
    tai_nguyen_moi_truong numeric(28,6),
    y_te numeric(28,6),
    giao_duc_dao_tao numeric(28,6),
    van_hoa_tttt numeric(28,6),
    bhxh numeric(28,6),
    lao_dong_viec_lam_giam_ngheo numeric(28,6),
    don_thu_khieu_nai numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.kh_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    linh_vuc text,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    kh_tinh_giao numeric(28,6),
    kh_phuong_giao numeric(28,6),
    th_den_30_5 numeric(28,6),
    uoc_th_den_30_6 numeric(28,6),
    tl_kh_tinh_30_5 numeric(28,6),
    tl_kh_phuong_30_5 numeric(28,6),
    tl_kh_tinh_30_6 numeric(28,6),
    tl_kh_phuong_30_6 numeric(28,6),
    muc_dat text
);

CREATE TABLE ioc_phuonglaocai_bieu.kh_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    stt text,
    chi_tieu text,
    don_vi_tinh text,
    ke_hoach_tinh_giao numeric(28,6),
    ke_hoach_phuong_giao numeric(28,6),
    thuc_hien numeric(28,6),
    ty_le_ke_hoach numeric(28,6),
    danh_gia text,
    co_quan_phu_trach text,
    tien_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_an (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_bch (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    co_quan text,
    so_luong_theo_co_cau numeric(28,6),
    hien_co numeric(28,6),
    con_thieu numeric(28,6),
    nu numeric(28,6),
    chuc_danh_lanh_dao text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_bct (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    so_thanh_vien numeric(28,6),
    truong_ban text,
    hoi_nghi_sinh_hoat_9_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_bhyt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    nhan_khau_de_an_08 numeric(28,6),
    nguoi_co_the_bhyt numeric(28,6),
    ty_le_bao_phu numeric(28,6),
    the_het_han_trong_30_ngay_toi numeric(28,6),
    trong_do_tu_nguyen_ho_gia_dinh numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_btxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    huong_tro_cap_btxh_hang_thang_tong_so numeric(28,6),
    huong_tro_cap_btxh_hang_thang_nguoi_cao_tuoi numeric(28,6),
    huong_tro_cap_btxh_hang_thang_nguoi_khuyet_tat numeric(28,6),
    huong_tro_cap_btxh_hang_thang_tre_em_hcdb numeric(28,6),
    huong_tro_cap_btxh_hang_thang_doi_tuong_khac numeric(28,6),
    tong_so_nguoi_cao_tuoi numeric(28,6),
    nct_song_mot_minh numeric(28,6),
    kinh_phi_tro_cap_thang_10 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_bx (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten text,
    loai text,
    to_dan_pho text,
    suc_chua_cho numeric(28,6),
    tuyen_phuc_vu text,
    don_vi_quan_ly text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cau (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cong_trinh text,
    loai text,
    vi_tri_tuyen text,
    to_dan_pho text,
    chieu_dai_m numeric(28,6),
    tai_trong_tan numeric(28,6),
    nam_xay_dung numeric(28,6),
    hien_trang text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cbcc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    co_quan_don_vi text,
    bien_che_cong_chuc_duoc_giao numeric(28,6),
    cong_chuc_co_mat numeric(28,6),
    vi_tri_con_trong numeric(28,6),
    vien_chuc numeric(28,6),
    tong_cbccvc numeric(28,6),
    trinh_do_dai_hoc_tro_len numeric(28,6),
    trinh_do_thac_si_tro_len numeric(28,6),
    nu numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cbtdp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    dang_vien numeric(28,6),
    trong_do_chinh_thuc numeric(28,6),
    trong_do_du_bi numeric(28,6),
    ket_nap_moi_9_thang numeric(28,6),
    bi_thu_kiem_to_truong_tdp text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cds (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    to_cnscd_thanh_vien numeric(28,6),
    to_cnscd_luot_ho_tro_9_thang numeric(28,6),
    tai_khoan_thanh_toan_dan_so_tu_15_tuoi numeric(28,6),
    tai_khoan_thanh_toan_co_tai_khoan numeric(28,6),
    tai_khoan_thanh_toan_ty_le numeric(28,6),
    ha_tang_so_cap_quang text,
    ha_tang_so_vung_lom_song text,
    ha_tang_so_cum_loa numeric(28,6),
    tdp_so text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cho (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_co_so text,
    loai text,
    hang text,
    dia_chi text,
    to_dan_pho text,
    so_ho_kinh_doanh numeric(28,6),
    don_vi_quan_ly text,
    hien_trang text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cq (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_co_quan_don_vi text,
    cap_quan_ly text,
    loai_hinh text,
    dia_chi text,
    to_dan_pho text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cspv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ctqp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    cung_ky_2025 numeric(28,6),
    so_cung_ky numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_cttc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    so_nguoi_duoc_chi_tra numeric(28,6),
    tro_cap_hang_thang numeric(28,6),
    truy_linh numeric(28,6),
    tong_tien_chi_tra numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dann (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    nha_dau_tu_chu_dau_tu text,
    loai_du_an text,
    quy_mo_ha numeric(28,6),
    von_dang_ky_ty_dong numeric(28,6),
    tien_do text,
    vuong_mac text,
    to_dan_pho text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dbdv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    o_dich_vi_tri text,
    loai_dich text,
    to_dan_pho text,
    ngay_phat_hien text,
    so_con_tieu_huy numeric(28,6),
    trong_luong_kg numeric(28,6),
    kinh_phi_ho_tro_trieu_dong numeric(28,6),
    tinh_trang text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_dat text,
    ma text,
    kiem_ke_2024 numeric(28,6),
    thong_ke_2025 numeric(28,6),
    tang_giam numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    quy_dat text,
    to_dan_pho text,
    dien_tich_m numeric(28,6),
    so_lo numeric(28,6),
    gia_khoi_diem numeric(28,6),
    gia_trung numeric(28,6),
    tien_da_thu numeric(28,6),
    quyet_dinh_phe_duyet_ket_qua text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_diem (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    vi_tri text,
    loai text,
    to_dan_pho text,
    muc_do text,
    tinh_trang text,
    bien_phap_xu_ly text,
    ngay_phat_hien text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dl (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    cung_ky_2025 numeric(28,6),
    so_cung_ky numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dmtthc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    tthc_thuoc_tham_quyen numeric(28,6),
    dvc_truc_tuyen_toan_trinh numeric(28,6),
    dvc_truc_tuyen_mot_phan numeric(28,6),
    chi_cung_cap_thong_tin numeric(28,6),
    tthc_lien_thong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    doanh_nghiep_dang_hoat_dong numeric(28,6),
    doanh_nghiep_thanh_lap_moi_9_thang numeric(28,6),
    doanh_nghiep_giai_the_tam_ngung numeric(28,6),
    hop_tac_xa_dang_hoat_dong numeric(28,6),
    ho_kinh_doanh_dang_hoat_dong numeric(28,6),
    ho_kinh_doanh_dang_ky_moi_9_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dnc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    so_ho_de_an_08 numeric(28,6),
    cap_dien_ho_dung_dien_luoi numeric(28,6),
    cap_dien_ty_le numeric(28,6),
    cap_dien_tram_bien_ap numeric(28,6),
    cap_nuoc_ho_dung_nuoc_sach numeric(28,6),
    cap_nuoc_ty_le numeric(28,6),
    chieu_sang_tuyen_km numeric(28,6),
    chieu_sang_so_den numeric(28,6),
    diem_ngap_ung numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ds (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    so_tre_sinh numeric(28,6),
    trong_do_nam numeric(28,6),
    trong_do_nu numeric(28,6),
    ty_so_gioi_tinh_khi_sinh_nam_100_nu numeric(28,6),
    sinh_con_thu_3_tro_len numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dtc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    chu_dau_tu text,
    nguon_von text,
    tong_muc_dau_tu numeric(28,6),
    ke_hoach_von_2026 numeric(28,6),
    giai_ngan_den_30_9 numeric(28,6),
    ty_le_giai_ngan numeric(28,6),
    vuong_mac text,
    to_dan_pho text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_du (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_2026_den_30_9 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_dvvh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_hinh text,
    so_co_so numeric(28,6),
    luot_kiem_tra numeric(28,6),
    vi_pham_phat_hien numeric(28,6),
    da_xu_ly numeric(28,6),
    tien_phat_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gcn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    cap_lan_dau numeric(28,6),
    cap_doi_cap_lai numeric(28,6),
    dang_ky_bien_dong numeric(28,6),
    cong numeric(28,6),
    ho_so_ton_dong numeric(28,6),
    trong_do_qua_han numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    cap_hoc text,
    so_truong numeric(28,6),
    diem_truong numeric(28,6),
    so_lop numeric(28,6),
    hoc_sinh numeric(28,6),
    giao_vien numeric(28,6),
    chuan_quoc_gia_so_truong_dat numeric(28,6),
    chuan_quoc_gia_trong_do_muc_2 numeric(28,6),
    chuan_quoc_gia_ty_le numeric(28,6),
    lo_trinh_ke_hoach_dat_chuan_den_2030 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gdvh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    so_ho_de_an_08 numeric(28,6),
    ho_dat_gia_dinh_van_hoa numeric(28,6),
    ty_le numeric(28,6),
    tdp_van_hoa text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gpmb (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    du_an text,
    to_dan_pho text,
    ho_bi_anh_huong numeric(28,6),
    ho_da_ban_giao_mat_bang numeric(28,6),
    dien_tich_thu_hoi_ha numeric(28,6),
    kinh_phi_boi_thuong numeric(28,6),
    da_chi_tra numeric(28,6),
    lo_tai_dinh_cu_bo_tri numeric(28,6),
    ty_le_ho_da_ban_giao numeric(28,6),
    vuong_mac text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gpxd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    nha_o_rieng_le numeric(28,6),
    cong_trinh_khac numeric(28,6),
    cong numeric(28,6),
    trong_do_sua_chua_cai_tao numeric(28,6),
    kiem_tra_sau_cap_phep numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_gt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_tuyen text,
    diem_dau text,
    diem_cuoi text,
    chieu_dai_km numeric(28,6),
    cap_loai_duong text,
    ket_cau_mat text,
    be_rong_mat_m numeric(28,6),
    hien_trang text,
    don_vi_quan_ly text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hdnd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025_tu_01_7 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    luy_ke_tu_khi_thanh_lap numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hgcs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    to_hoa_giai numeric(28,6),
    hoa_giai_vien numeric(28,6),
    vu_viec_tiep_nhan numeric(28,6),
    vu_viec_hoa_giai_thanh numeric(28,6),
    vu_viec_khong_thanh numeric(28,6),
    vu_viec_dang_hoa_giai numeric(28,6),
    ty_le_thanh numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hkd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    theo_nganh_thuong_mai numeric(28,6),
    theo_nganh_an_uong_luu_tru numeric(28,6),
    theo_nganh_van_tai_logistics numeric(28,6),
    theo_nganh_nganh_khac numeric(28,6),
    tong_so_ho_kinh_doanh numeric(28,6),
    dang_ky_moi_9_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    so_ho_de_an_08 numeric(28,6),
    ho_ngheo_so_ho numeric(28,6),
    ho_ngheo_ty_le numeric(28,6),
    ho_can_ngheo_so_ho numeric(28,6),
    ho_can_ngheo_ty_le numeric(28,6),
    thoat_ngheo_2025 numeric(28,6),
    ho_tro_nha_o_2026_xay_moi numeric(28,6),
    ho_tro_nha_o_2026_sua_chua numeric(28,6),
    ho_tro_nha_o_2026_cong numeric(28,6),
    ho_tro_nha_o_2026_da_hoan_thanh numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hsth (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thu_tuc text,
    ma_ho_so text,
    linh_vuc text,
    don_vi_xu_ly text,
    so_ngay_tre numeric(28,6),
    ly_do text,
    van_ban_xin_loi text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ht (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    khai_sinh numeric(28,6),
    khai_tu numeric(28,6),
    ket_hon numeric(28,6),
    trong_do_ket_hon_co_yeu_to_nuoc_ngoai numeric(28,6),
    thay_doi_cai_chinh_bo_sung_ho_tich numeric(28,6),
    nuoi_con_nuoi numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_httt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_he_thong text,
    chuc_nang_chinh text,
    don_vi_quan_tri text,
    kha_nang_xuat_du_lieu text,
    dau_moi_ky_thuat_chuc_danh text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_hv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_chuc text,
    hoi_vien_doan_vien numeric(28,6),
    chi_hoi_chi_doan numeric(28,6),
    trong_do_chi_hoi_o_tdp numeric(28,6),
    ket_nap_moi_9_thang numeric(28,6),
    nguoi_dung_dau_chuc_danh text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_kqgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_hoc_2024_2025 numeric(28,6),
    nam_hoc_2025_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ktgs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_kttv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tram_dau_moi text,
    loai text,
    don_vi_quan_ly_cung_cap text,
    cach_ket_noi text,
    tan_suat_cap_nhat text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ktxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    thuc_hien_2025 numeric(28,6),
    ke_hoach_2026 numeric(28,6),
    thuc_hien_9_thang_2026 numeric(28,6),
    so_ke_hoach numeric(28,6),
    uoc_nam_2026 numeric(28,6),
    uoc_nam_so_ke_hoach numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ktxh_nnmt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    thuc_hien_2025 numeric(28,6),
    ke_hoach_2026 numeric(28,6),
    thuc_hien_9_thang_2026 numeric(28,6),
    so_ke_hoach numeric(28,6),
    uoc_nam_2026 numeric(28,6),
    uoc_nam_so_ke_hoach numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ktxh_vhxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    thuc_hien_2025 numeric(28,6),
    ke_hoach_2026 numeric(28,6),
    thuc_hien_9_thang_2026 numeric(28,6),
    so_ke_hoach numeric(28,6),
    uoc_nam_2026 numeric(28,6),
    uoc_nam_so_ke_hoach numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_lct (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    ngay text,
    gio text,
    chu_tri_chuc_danh text,
    thanh_phan text,
    dia_diem text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ld (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ke_hoach_2026 numeric(28,6),
    thuc_hien_9_thang_2026 numeric(28,6),
    so_ke_hoach numeric(28,6),
    cung_ky_2025 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_llpt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    don_vi_tinh text,
    cap_phuong numeric(28,6),
    cac_tdp numeric(28,6),
    don_vi_dong_dia_ban numeric(28,6),
    tong_cong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_nc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_diem_vi_tri text,
    loai text,
    muc_do text,
    to_dan_pho text,
    so_ho_trong_vung numeric(28,6),
    so_nguoi numeric(28,6),
    phuong_an_ung_pho text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ncc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    thuong_binh_nguoi_huong_chinh_sach_nhu_tb numeric(28,6),
    benh_binh numeric(28,6),
    than_nhan_liet_si numeric(28,6),
    nguoi_hdkc_nhiem_chat_doc_hoa_hoc numeric(28,6),
    doi_tuong_khac numeric(28,6),
    tong_so numeric(28,6),
    tro_cap_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ncd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tuyen text,
    ke_hoach_2026_km numeric(28,6),
    thuc_hien_den_30_9_km numeric(28,6),
    so_ke_hoach numeric(28,6),
    kinh_phi_trieu_dong numeric(28,6),
    nguon_von text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_nhd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    to_truong_tdp numeric(28,6),
    to_pho numeric(28,6),
    bi_thu_chi_bo numeric(28,6),
    truong_ban_ctmt numeric(28,6),
    cong numeric(28,6),
    phu_cap_ho_tro_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_nn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    van_hoa numeric(28,6),
    ban_phiet numeric(28,6),
    khu_vuc_khac numeric(28,6),
    toan_phuong numeric(28,6),
    cung_ky_2025 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_nqdu (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    so_ngay_van_ban text,
    loai_van_ban text,
    don_vi_thuc_hien text,
    han text,
    ket_qua text,
    trang_thai text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ns (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    du_toan_2026 numeric(28,6),
    thuc_hien_den_30_9_2026 numeric(28,6),
    so_du_toan numeric(28,6),
    cung_ky_2025 numeric(28,6),
    so_cung_ky numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_nv (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung_nhiem_vu text,
    ma_nhiem_vu text,
    so_ngay_van_ban_giao text,
    nguon_giao text,
    don_vi_chu_tri text,
    don_vi_phoi_hop text,
    han_hoan_thanh text,
    ngay_hoan_thanh text,
    trang_thai text,
    tien_do numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_onmt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_diem text,
    loai text,
    to_dan_pho text,
    dien_tich_ha numeric(28,6),
    muc_do text,
    ket_qua_quan_trac_hien_trang text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_pakn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    kenh_tiep_nhan text,
    tiep_nhan numeric(28,6),
    da_xu_ly_tra_loi numeric(28,6),
    dang_xu_ly numeric(28,6),
    trong_do_qua_han numeric(28,6),
    ty_le_da_xu_ly numeric(28,6),
    danh_gia_hai_long numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_paknds (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tom_tat_noi_dung text,
    ma_phan_anh text,
    ngay_nhan text,
    kenh text,
    linh_vuc text,
    to_dan_pho text,
    don_vi_xu_ly text,
    han_xu_ly text,
    ngay_tra_loi text,
    trang_thai text,
    muc_hai_long text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_qs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_quy (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_rac (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    rac_phat_sinh_tan_ngay numeric(28,6),
    thu_gom_tan_ngay numeric(28,6),
    ty_le_thu_gom numeric(28,6),
    diem_tap_ket numeric(28,6),
    tuyen_thu_gom numeric(28,6),
    don_vi_thu_gom text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_so (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    vneid_muc_2_dan_so_tu_14_tuoi numeric(28,6),
    vneid_muc_2_da_co_vneid_muc_2 numeric(28,6),
    tai_khoan_thanh_toan_dan_so_tu_15_tuoi numeric(28,6),
    tai_khoan_thanh_toan_co_tai_khoan_thanh_toan numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_sotan (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc text,
    ho_can_di_doi numeric(28,6),
    da_di_doi numeric(28,6),
    con_phai_di_doi numeric(28,6),
    diem_so_tan_tap_trung numeric(28,6),
    suc_chua_nguoi numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tccs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_hinh_to_chuc_dang text,
    so_to_chuc_dang numeric(28,6),
    dang_vien numeric(28,6),
    trong_do_chinh_thuc numeric(28,6),
    trong_do_du_bi numeric(28,6),
    ket_nap_moi_9_thang numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tcdt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    cung_ky_2025 numeric(28,6),
    so_cung_ky numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tcvh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cong_trinh text,
    loai text,
    xep_hang_dat_chuan text,
    to_dan_pho text,
    dien_tich_m numeric(28,6),
    hien_trang text,
    le_hoi_trong_nam text,
    vi_do numeric(28,6),
    kinh_do numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tdp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    to_dan_pho text,
    khu_vuc text,
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    dien_tich_ha numeric(28,6),
    ban_quan_ly_bi_thu_chi_bo text,
    ban_quan_ly_to_truong_tdp text,
    ban_quan_ly_truong_ban_ctmt text,
    sdt_cong_vu_to_truong text,
    nha_van_hoa text,
    vi_do_nha_van_hoa numeric(28,6),
    kinh_do_nha_van_hoa numeric(28,6),
    dac_diem_noi_bat text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ton_giao_tin_nguong text,
    co_so_tho_tu numeric(28,6),
    chuc_sac_chuc_viec numeric(28,6),
    tin_do numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_th (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    dot_trong_ky numeric(28,6),
    luy_ke_nam_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_thtt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    nam_2025 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tlbd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tai_lieu_ban_do text,
    ma_yeu_cau text,
    dinh_dang text,
    he_toa_do text,
    ty_le text,
    van_ban_phe_duyet_so_ngay text,
    nam_lap numeric(28,6),
    tinh_trang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tlbd_kt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tai_lieu_ban_do text,
    ma_yeu_cau text,
    dinh_dang text,
    he_toa_do text,
    ty_le text,
    van_ban_phe_duyet_so_ngay text,
    nam_lap numeric(28,6),
    tinh_trang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tlbd_vhxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    tai_lieu_ban_do text,
    ma_yeu_cau text,
    dinh_dang text,
    he_toa_do text,
    ty_le text,
    van_ban_phe_duyet_so_ngay text,
    nam_lap numeric(28,6),
    tinh_trang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tsc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_tai_san text,
    loai_tai_san text,
    nam_dua_vao_su_dung numeric(28,6),
    nguyen_gia numeric(28,6),
    gia_tri_con_lai numeric(28,6),
    hien_trang text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_tthc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    tiep_nhan numeric(28,6),
    da_giai_quyet_dung_truoc_han numeric(28,6),
    da_giai_quyet_tre_han numeric(28,6),
    da_giai_quyet_ty_le_dung_han numeric(28,6),
    dang_giai_quyet_cuoi_thang numeric(28,6),
    truc_tuyen_toan_trinh numeric(28,6),
    truc_tuyen_ty_le_toan_trinh numeric(28,6),
    thanh_toan_truc_tuyen numeric(28,6),
    ho_so_duoc_so_hoa numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_ttp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    don_vi_tinh text,
    gia_tri numeric(28,6),
    van_ban_nguon text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vb (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    van_ban_den numeric(28,6),
    van_ban_di numeric(28,6),
    dang_cho_xu_ly_cuoi_thang numeric(28,6),
    trong_do_qua_han_xu_ly numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam text,
    cung_ky_nam_truoc text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vp_kt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vpds (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung_vi_pham text,
    ngay_phat_hien text,
    loai text,
    to_dan_pho text,
    vi_tri_tuyen_pho text,
    hinh_thuc_xu_ly text,
    tien_phat numeric(28,6),
    trang_thai text,
    vi_do text,
    kinh_do text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vpth (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_vi_pham text,
    so_vu_phat_hien numeric(28,6),
    da_xu_ly numeric(28,6),
    con_ton numeric(28,6),
    tien_xu_phat_trieu_dong numeric(28,6),
    cung_ky_2025_vu numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.m_vt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    so_luong numeric(28,6),
    trong_do_tai_thon numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.m_yt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    thang_9_2026 numeric(28,6),
    c_9_thang_2026 numeric(28,6),
    cung_ky_2025 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.ncc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    nhom_doi_tuong text,
    luot_huong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.pc1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_nguy_co text,
    so_ho numeric(28,6),
    thon_co_nguy_co text
);

CREATE TABLE ioc_phuonglaocai_bieu.pc2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    muc_nuoc text,
    tong_ha numeric(28,6),
    lua_ha numeric(28,6),
    ngo_ha numeric(28,6),
    cay_cn_rau_mau_khac_ha numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pc3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    luc_luong text,
    so_nguoi numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.pcgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    noi_dung text,
    ket_qua_nam_2025 text,
    tinh_hinh_nam_2026 text,
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.phan_anh_da_xoa (
    id uuid NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    phien_ban_nguon_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE ioc_phuonglaocai_bieu.phan_anh_hien_truong (
    id uuid NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    ma character varying(64) COLLATE pg_catalog."C",
    tieu_de character varying(1000) NOT NULL,
    ma_linh_vuc character varying(64) COLLATE pg_catalog."C",
    linh_vuc character varying(256) NOT NULL,
    thon character varying(256),
    kenh_tiep_nhan character varying(128),
    don_vi_xu_ly character varying(256),
    ngay_tiep_nhan date NOT NULL,
    han_xu_ly date,
    ngay_hoan_thanh date,
    trang_thai character varying(32) NOT NULL COLLATE pg_catalog."C",
    trang_thai_nguon character varying(32) COLLATE pg_catalog."C",
    thoi_diem_doi_trang_thai_utc timestamp without time zone,
    dia_chi_su_viec character varying(500),
    vi_do double precision,
    kinh_do double precision,
    ban_do_u double precision,
    ban_do_v double precision,
    phien_ban_nguon_utc timestamp without time zone,
    nap_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_phan_anh_hien_truong_nguon CHECK (((nguon)::text = ANY ((ARRAY['mau'::character varying, 'congdanso'::character varying])::text[]))),
    CONSTRAINT ck_phan_anh_hien_truong_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['chua_giai_quyet'::character varying, 'dang_giai_quyet'::character varying, 'da_giai_quyet'::character varying, 'tu_choi'::character varying, 'chuyen_tiep'::character varying])::text[])))
);

CREATE TABLE ioc_phuonglaocai_bieu.pl01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_nhiem_vu text,
    don_vi_tinh text,
    ket_qua_den_nam_2025 numeric(28,6),
    chi_tieu_qd_2336_qd_ubnd_ngay_12_12_2025_cua_ubn numeric(28,6),
    chi_tieu_ke_hoach_so_28_kh_du_cua_dang_uy numeric(28,6),
    chi_tieu_nq_so_21_nq_hdnd_ngay_19_12_2026 numeric(28,6),
    chi_tieu_quyet_dinh_so_52_qd_ubnd_cua_ubnd_xa numeric(28,6),
    du_uoc_th_nam_2026 numeric(28,6),
    ke_hoach_th_nam_2027 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_kq_nam_202 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_qd_2336_cu numeric(28,6),
    so_voi_uth_nam_2026_so_voi_kh_so_28_cua_du numeric(28,6),
    so_voi_uth_nam_2026_so_voi_nq_so_21_cua_hdnd_xa numeric(28,6),
    so_voi_uth_nam_2026_so_voi_qd_so_52_cua_ubnd_xa numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl01_nnmt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_nhiem_vu text,
    don_vi_tinh text,
    ket_qua_den_nam_2025 numeric(28,6),
    chi_tieu_qd_2336_qd_ubnd_ngay_12_12_2025_cua_ubn numeric(28,6),
    chi_tieu_ke_hoach_so_28_kh_du_cua_dang_uy numeric(28,6),
    chi_tieu_nq_so_21_nq_hdnd_ngay_19_12_2026 numeric(28,6),
    chi_tieu_quyet_dinh_so_52_qd_ubnd_cua_ubnd_xa numeric(28,6),
    du_uoc_th_nam_2026 numeric(28,6),
    ke_hoach_th_nam_2027 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_kq_nam_202 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_qd_2336_cu numeric(28,6),
    so_voi_uth_nam_2026_so_voi_kh_so_28_cua_du numeric(28,6),
    so_voi_uth_nam_2026_so_voi_nq_so_21_cua_hdnd_xa numeric(28,6),
    so_voi_uth_nam_2026_so_voi_qd_so_52_cua_ubnd_xa numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl01_vhxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_nhiem_vu text,
    don_vi_tinh text,
    ket_qua_den_nam_2025 numeric(28,6),
    chi_tieu_qd_2336_qd_ubnd_ngay_12_12_2025_cua_ubn numeric(28,6),
    chi_tieu_ke_hoach_so_28_kh_du_cua_dang_uy numeric(28,6),
    chi_tieu_nq_so_21_nq_hdnd_ngay_19_12_2026 numeric(28,6),
    chi_tieu_quyet_dinh_so_52_qd_ubnd_cua_ubnd_xa numeric(28,6),
    du_uoc_th_nam_2026 numeric(28,6),
    ke_hoach_th_nam_2027 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_kq_nam_202 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_qd_2336_cu numeric(28,6),
    so_voi_uth_nam_2026_so_voi_kh_so_28_cua_du numeric(28,6),
    so_voi_uth_nam_2026_so_voi_nq_so_21_cua_hdnd_xa numeric(28,6),
    so_voi_uth_nam_2026_so_voi_qd_so_52_cua_ubnd_xa numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    kh_nam_2026 numeric(28,6),
    ket_qua_thuc_hien_2026 numeric(28,6),
    ty_le_thuc_hien numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_san_luong_khoai_lang numeric(28,6),
    kh_san_luong_san numeric(28,6),
    cay_khoai_lang_tong_ca_nam_dt numeric(28,6),
    cay_khoai_lang_tong_ca_nam_ns numeric(28,6),
    cay_khoai_lang_tong_ca_nam_sl numeric(28,6),
    cay_khoai_lang_vu_dong_2025_dt numeric(28,6),
    cay_khoai_lang_vu_dong_2025_ns numeric(28,6),
    cay_khoai_lang_vu_dong_2025_sl numeric(28,6),
    cay_khoai_lang_vu_xuan_dt numeric(28,6),
    cay_khoai_lang_vu_xuan_ns numeric(28,6),
    cay_khoai_lang_vu_xuan_sl numeric(28,6),
    cay_khoai_lang_vu_mua_dt_gieo_trong numeric(28,6),
    cay_khoai_lang_vu_mua_dt_thu_hoach numeric(28,6),
    cay_khoai_lang_vu_mua_ns numeric(28,6),
    cay_khoai_lang_vu_mua_sl numeric(28,6),
    cay_khoai_lang_san_luong_so_voi_kh numeric(28,6),
    cay_san_dt numeric(28,6),
    cay_san_ns numeric(28,6),
    cay_san_sl numeric(28,6),
    cay_san_san_luong_so_voi_kh numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_ca_nam_sl_rau numeric(28,6),
    kh_ca_nam_sl_dau_do numeric(28,6),
    kh_ca_nam_sl_lac numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_dt numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_ns numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_sl numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_dt numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_ns numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_sl numeric(28,6),
    cay_rau_cac_loai_vu_xuan_dt numeric(28,6),
    cay_rau_cac_loai_vu_xuan_ns numeric(28,6),
    cay_rau_cac_loai_vu_xuan_sl numeric(28,6),
    cay_rau_cac_loai_vu_mua_dt numeric(28,6),
    cay_rau_cac_loai_vu_mua_ns numeric(28,6),
    cay_rau_cac_loai_vu_mua_sl numeric(28,6),
    cay_rau_cac_loai_tong_san_luong_so_voi_kh numeric(28,6),
    dau_do_cac_loai_ca_nam_dt numeric(28,6),
    dau_do_cac_loai_ca_nam_ns numeric(28,6),
    dau_do_cac_loai_ca_nam_sl numeric(28,6),
    dau_do_cac_loai_vu_xuan_dt numeric(28,6),
    dau_do_cac_loai_vu_xuan_ns numeric(28,6),
    dau_do_cac_loai_vu_xuan_sl numeric(28,6),
    dau_do_cac_loai_vu_mua_dt numeric(28,6),
    dau_do_cac_loai_vu_mua_ns numeric(28,6),
    dau_do_cac_loai_vu_mua_sl numeric(28,6),
    dau_do_cac_loai_tong_san_luong_so_voi_kh numeric(28,6),
    cay_lac_ca_nam_dt numeric(28,6),
    cay_lac_ca_nam_ns numeric(28,6),
    cay_lac_ca_nam_sl numeric(28,6),
    cay_lac_vu_xuan_dt numeric(28,6),
    cay_lac_vu_xuan_ns numeric(28,6),
    cay_lac_vu_xuan_sl numeric(28,6),
    cay_lac_vu_mua_dt numeric(28,6),
    cay_lac_vu_mua_ns numeric(28,6),
    cay_lac_vu_mua_sl numeric(28,6),
    cay_lac_tong_san_luong_so_voi_kh numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_dau_nam_2026_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_hien_co_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay_2 numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay_3 numeric(28,6),
    ke_hoach_san_luong_la_dau_tan numeric(28,6),
    ke_hoach_san_luong_ken_tam_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_dau_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_hien_co_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t_2 numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t_3 numeric(28,6),
    ket_qua_thuc_hien_san_luong_la_dau_tan numeric(28,6),
    ket_qua_thuc_hien_san_luong_ken_tam_tan numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_tong_dien_t numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_dien_tich_t numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_dien_tich_t_2 numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_san_luong_k numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_san_luong_l numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_che_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_cho_thu_hoach_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_che_kien_thiet_co_ba numeric(28,6),
    ke_hoach_san_luong_che_bup_tuoi_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_che_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_cho_thu_hoa numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_che_kien_th numeric(28,6),
    ket_qua_thuc_hien_san_luong_che_bup_tuoi_tan numeric(28,6),
    san_luong_so_voi_ke_hoach numeric(28,6),
    kh_nam numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_phat_trien_cay_an_qua_ha_tong_dien_tich numeric(28,6),
    ke_hoach_phat_trien_cay_an_qua_ha_dien_tich_hien numeric(28,6),
    ke_hoach_phat_trien_cay_an_qua_ha_dien_tich_tron numeric(28,6),
    ke_hoach_san_luong_tan numeric(28,6),
    ke_hoach_dien_tich_chuyen_canh_tap_trung_ha_dien numeric(28,6),
    ke_hoach_dien_tich_chuyen_canh_tap_trung_ha_san numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_tong numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_dien numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_dien_2 numeric(28,6),
    ket_qua_thuc_hien_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_chuyen_canh_tap_trun numeric(28,6),
    ket_qua_thuc_hien_dien_tich_chuyen_canh_tap_trun_2 numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_trong_moi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_tap_trung_chuyen numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dan_gia_suc_chinh_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_trau_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_bo_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_lon_con numeric(28,6),
    ke_hoach_tong_dan_gia_cam_1000_con numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai_2 numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai_3 numeric(28,6),
    ket_qua_thuc_hien_tong_dan_gia_suc_chinh_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_trau_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_bo_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_lon_con numeric(28,6),
    ket_qua_thuc_hien_tong_dan_gia_cam_1000_con numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong_2 numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong_3 numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_tong_dan_gia_suc_chi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_thit_hoi_x numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_thit_hoi_x_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_dien_tich_nuoi_trong_thuy_san_tong_dien numeric(28,6),
    ke_hoach_dien_tich_nuoi_trong_thuy_san_trong_do numeric(28,6),
    ke_hoach_nuoi_ca_long_long numeric(28,6),
    ke_hoach_tong_san_luong_thuy_san_cac_loai_tan numeric(28,6),
    ket_qua_thuc_hien_nam_2026_dien_tich_nuoi_trong numeric(28,6),
    ket_qua_thuc_hien_nam_2026_dien_tich_nuoi_trong_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_nuoi_ca_long_long numeric(28,6),
    ket_qua_thuc_hien_nam_2026_tong_san_luong_thuy_s numeric(28,6),
    ket_qua_thuc_hien_san_luong_thuy_san_cac_loai_so numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_que_nam_2024_ha numeric(28,6),
    ke_hoach_dien_tich_tap_trung_chuyen_canh_ha numeric(28,6),
    ke_hoach_san_luong_vo_que_kho_tan numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_tong_s numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_trong numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_trong_2 numeric(28,6),
    ke_hoach_san_luong_que_huu_co_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_que_ha text,
    ket_qua_thuc_hien_dien_tich_tap_trung_chuyen_can numeric(28,6),
    ket_qua_thuc_hien_san_luong_vo_que_kho_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026 text,
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026_2 numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026_3 numeric(28,6),
    ket_qua_thuc_hien_san_luong_que_huu_co_tan numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_vo_que_kho numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_que_huu_co numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_cong_nhan numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_trong_rung_nam_2025_ha_tong_dien_tich numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_2 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_3 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_4 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_5 numeric(28,6),
    ke_hoach_san_luong_khai_thac_go_rung_trong_m3 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_tong numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_2 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_3 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_4 numeric(28,6),
    ke_hoach_ty_le_che_phu_cua_rung numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_2 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_3 text,
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_4 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_5 text,
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_6 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_san_luong_kh numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_2 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_3 text,
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_4 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_5 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_ty_le_che_ph numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_trong_rung numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_khai_thac numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_khoan_bao_ve_rung text,
    ket_qua_thuc_hien_so_voi_kh_ty_le_che_phu_cua_ru numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_nam_2026_cay_duoc_lieu_tong_dien_tich_c numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_trong_do_dien_ti numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_trong_do_dien_ti_2 numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_san_luong_tan numeric(28,6),
    ke_hoach_nam_2026_dien_tich_que_huu_co_dien_tich numeric(28,6),
    ke_hoach_nam_2026_dien_tich_que_huu_co_san_luong numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_tong_dien_tich_c numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_trong_do_dien_ti numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_trong_do_dien_ti_2 numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_dien_tich numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_san_luong numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_trong_moi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl15 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt_a numeric(28,6),
    dia_chi_thon_b text,
    tong_so_ho_dan_cu_du_kien_nam_2026_ho_1 numeric(28,6),
    chi_tieu_ke_hoach_giao_ty_le_ngheo_da_chieu_giam text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_ty_le_h text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_so_ho_n text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_tong_so text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_ty_le_h_2 text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ty text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_so text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ton text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ty_2 text,
    ket_qua_thuc_hien_nam_2026_ty_le_ngheo_da_chieu numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ty numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_so numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ton numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ty_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_3 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_4 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_5 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_6 numeric(28,6),
    ket_qua_thuc_hien_chi_tieu_ty_le_ngheo_da_chieu numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.pl_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt_a numeric(28,6),
    ten_thon_to_dan_pho_b text,
    so_ho_1 numeric(28,6),
    so_khau_2 numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_tong_so numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra_2 numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra_3 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_2 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_3 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_4 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_5 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_6 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_7 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_8 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_9 numeric(28,6),
    nhan_vien_y_te_16 numeric(28,6),
    co_do_thon_ban_17 numeric(28,6),
    ghi_chu_18 text
);

CREATE TABLE ioc_phuonglaocai_bieu.ptt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    thon_cu_hop_thanh text,
    dan_cu_ho numeric(28,6),
    dan_cu_nhan_khau numeric(28,6),
    dan_cu_nam numeric(28,6),
    dan_cu_nu numeric(28,6),
    nhom_tuoi_duoi_6 numeric(28,6),
    nhom_tuoi_6_duoi_18 numeric(28,6),
    nhom_tuoi_18_duoi_60 numeric(28,6),
    nhom_tuoi_tu_60 numeric(28,6),
    dien_tich_ha numeric(28,6),
    doi_tuong_chinh_sach_nct_tro_cap numeric(28,6),
    doi_tuong_chinh_sach_nguoi_khuyet_tat numeric(28,6),
    doi_tuong_chinh_sach_cham_soc_nuoi_duong numeric(28,6),
    doi_tuong_chinh_sach_nguoi_co_cong numeric(28,6),
    doi_tuong_chinh_sach_huu_tri_xa_hoi numeric(28,6),
    doi_tuong_chinh_sach_ho_ngheo numeric(28,6),
    doi_tuong_chinh_sach_ho_can_ngheo numeric(28,6),
    doi_tuong_chinh_sach_ho_muc_song_tb numeric(28,6),
    kenh_thong_tin_thanh_vien_nhom_zalo numeric(28,6),
    kenh_thong_tin_ho_dung_zalo numeric(28,6),
    kenh_thong_tin_cum_loa numeric(28,6),
    kenh_thong_tin_cum_loa_hoat_dong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.q960 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    dvt text,
    so_ho numeric(28,6),
    khoi_luong numeric(28,6),
    kinh_phi_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.qh30 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    chi_tieu_den_2030_ha numeric(28,6),
    hien_trang_31_12_2025_ha numeric(28,6),
    hien_trang_so_chi_tieu numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.thcs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    truong_thcs text,
    so_hs_lop_6_nam_hoc_2022_2023 numeric(28,6),
    du_xet_hoan_thanh_lop_9_tong_so numeric(28,6),
    du_xet_hoan_thanh_lop_9_nu numeric(28,6),
    du_xet_hoan_thanh_lop_9_dt numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_2 numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_3 numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_4 numeric(28,6),
    hong_xet_hoan_thanh_chuong_trinh_thcs numeric(28,6),
    ty_le_toan_khoa numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.tk25 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_dat text,
    ma text,
    dien_tich_ha numeric(28,6),
    co_cau numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.tt_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    nhom text,
    noi_dung text,
    gia_tri numeric(28,6),
    gia_tri_chu text,
    don_vi text
);

CREATE TABLE ioc_phuonglaocai_bieu.tthc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    so_ho_so_tiep_nhan_tong_so numeric(28,6),
    so_ho_so_tiep_nhan_truc_tuyen numeric(28,6),
    so_ho_so_tiep_nhan_truc_tuyen_2 numeric(28,6),
    so_ho_so_tiep_nhan_buu_chinh numeric(28,6),
    so_ho_so_tiep_nhan_truc_tiep numeric(28,6),
    so_ho_so_tiep_nhan_tu_ky_truoc numeric(28,6),
    so_ho_so_da_giai_quyet_tong_so numeric(28,6),
    so_ho_so_da_giai_quyet_truoc_han numeric(28,6),
    so_ho_so_da_giai_quyet numeric(28,6),
    so_ho_so_da_giai_quyet_dung_han numeric(28,6),
    so_ho_so_da_giai_quyet_2 numeric(28,6),
    so_ho_so_da_giai_quyet_qua_han numeric(28,6),
    so_ho_so_da_giai_quyet_3 numeric(28,6),
    so_ho_so_dang_giai_quyet_tong_so numeric(28,6),
    so_ho_so_dang_giai_quyet_trong_han numeric(28,6),
    so_ho_so_dang_giai_quyet numeric(28,6),
    so_ho_so_dang_giai_quyet_qua_han numeric(28,6),
    so_ho_so_dang_giai_quyet_2 numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.tthc_t1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    tong_so numeric(28,6),
    truc_tuyen numeric(28,6),
    truc_tiep numeric(28,6),
    tu_ky_truoc numeric(28,6),
    da_gq_tong numeric(28,6),
    da_gq_dung_han numeric(28,6),
    da_gq_qua_han numeric(28,6),
    dang_gq_tong numeric(28,6),
    dang_gq_trong_han numeric(28,6),
    dang_gq_qua_han numeric(28,6)
);

CREATE TABLE ioc_phuonglaocai_bieu.tthc_t2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    trong_tuan numeric(28,6),
    luy_ke numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.tthc_t3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    chi_tiet text
);

CREATE TABLE ioc_phuonglaocai_bieu.vhxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    chi_tieu text,
    don_vi_tinh text,
    so_lieu_bao_cao numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_phuonglaocai_bieu.vp_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_to_dan_pho_moi text,
    ma_tdp text,
    phuong_xa_cu text,
    to_cu_hop_thanh_so_ho_chuyen_sang text,
    so_to_cu_phan_to numeric(28,6),
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    doi_chieu_to_cu_cong_so_ho numeric(28,6),
    doi_chieu_to_cu_cong_nhan_khau numeric(28,6),
    nguoi_ho numeric(28,6),
    nha_van_hoa text
);


-- ============================================================
-- SCHEMA: ioc_snnmt_bieu  (41 tables)
-- ============================================================

CREATE TABLE ioc_snnmt_bieu."01_tkkk" (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu."01_tkth_t" (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_snnmt_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_snnmt_bieu.bc_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 text,
    c6 text,
    c7 text,
    c8 text
);

CREATE TABLE ioc_snnmt_bieu.bd_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6),
    c10 numeric(28,6),
    c11 numeric(28,6),
    c12 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 text,
    c5 text,
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 text,
    c5 text,
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.bd_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6),
    c10 numeric(28,6),
    c11 numeric(28,6),
    c12 numeric(28,6),
    c13 text
);

CREATE TABLE ioc_snnmt_bieu.bd_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 text,
    c6 text,
    c7 text,
    c8 text
);

CREATE TABLE ioc_snnmt_bieu.kp_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6),
    c10 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 text,
    c7 text
);

CREATE TABLE ioc_snnmt_bieu.kp_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text
);

CREATE TABLE ioc_snnmt_bieu.kp_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 text
);

CREATE TABLE ioc_snnmt_bieu.kp_02_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 text,
    c6 text
);

CREATE TABLE ioc_snnmt_bieu.kp_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6),
    c10 numeric(28,6),
    c11 numeric(28,6),
    c12 numeric(28,6),
    c13 numeric(28,6),
    c14 numeric(28,6),
    c15 numeric(28,6),
    c16 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 text,
    c4 text,
    c5 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 text,
    c5 text,
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 text,
    c5 text,
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.kp_13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6),
    c9 numeric(28,6),
    c10 numeric(28,6),
    c11 numeric(28,6),
    c12 numeric(28,6),
    c13 text
);

CREATE TABLE ioc_snnmt_bieu.kp_14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa text,
    c0 numeric(28,6),
    c1 numeric(28,6),
    c2 numeric(28,6),
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6),
    c7 numeric(28,6),
    c8 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.nn_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.nn_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.nn_04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.pb_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.pb_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6),
    c5 numeric(28,6),
    c6 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.tk_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);

CREATE TABLE ioc_snnmt_bieu.tn_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    c0 text,
    c1 text,
    c2 text,
    c3 numeric(28,6),
    c4 numeric(28,6)
);


-- ============================================================
-- SCHEMA: ioc_stc_bieu  (159 tables)
-- ============================================================

CREATE TABLE ioc_stc_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_stc_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_stc_bieu._don_vi (
    bang character varying(64) NOT NULL,
    don_vi character varying(255) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text
);

CREATE TABLE ioc_stc_bieu.cd_cau (
    id bigint NOT NULL,
    ma_cau text,
    ten_cau text,
    loai_cong_trinh text,
    tuyen_id bigint,
    ma_tuyen text,
    ten_tuyen text,
    loai_duong character varying(16),
    loai_duong_ten text,
    doan_id bigint,
    ma_doan text,
    cap_ky_thuat character varying(16),
    cap_ky_thuat_ten text,
    ket_cau_mat character varying(32),
    ket_cau_mat_ten text,
    ly_trinh_tim_km numeric(18,6),
    ly_trinh_tim_chu text,
    xa_phuong text,
    kinh_do numeric(12,6),
    vi_do numeric(12,6),
    don_vi_quan_ly_ten text,
    doi_tuong_vuot integer,
    doi_tuong_vuot_ten text,
    ten_doi_tuong_vuot text,
    loai_ket_cau integer,
    loai_ket_cau_ten text,
    cap_cong_trinh integer,
    cap_cong_trinh_ten text,
    chieu_dai_m numeric(18,4),
    chieu_rong_m numeric(18,4),
    be_rong_xe_chay_m numeric(18,4),
    so_lan integer,
    kho_gioi_han_tren_m numeric(18,4),
    tai_trong_thiet_ke integer,
    tai_trong_thiet_ke_ten text,
    han_che_tai_trong boolean,
    gioi_han_tong_tai_trong_tan numeric(18,4),
    gioi_han_tai_trong_truc_tan numeric(18,4),
    han_che_loai_xe text,
    tinh_trang_cau character varying(32),
    tinh_trang_cau_ten text,
    ngay_danh_gia_tinh_trang timestamp with time zone,
    dang_dung_khai_thac boolean,
    nam_xay_dung integer,
    nam_khai_thac integer,
    ngay_cap_nhat timestamp with time zone,
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.cd_doan_tuyen (
    id bigint NOT NULL,
    ma_doan text,
    tuyen_id bigint,
    ma_tuyen text,
    ly_trinh_dau_km numeric(18,6),
    ly_trinh_cuoi_km numeric(18,6),
    ly_trinh_dau_chu text,
    ly_trinh_cuoi_chu text,
    chieu_dai_km numeric(18,6),
    cap_ky_thuat character varying(16),
    cap_ky_thuat_ten text,
    ket_cau_mat character varying(32),
    ket_cau_mat_ten text,
    tinh_trang_mat_duong character varying(32),
    tinh_trang_mat_duong_ten text,
    ngay_danh_gia_tinh_trang timestamp with time zone,
    chieu_rong_mat_min_m numeric(18,4),
    chieu_rong_mat_max_m numeric(18,4),
    chieu_rong_nen_min_m numeric(18,4),
    chieu_rong_nen_max_m numeric(18,4),
    don_vi_quan_ly_ten text,
    ngay_cap_nhat timestamp with time zone,
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.cd_tuyen_duong (
    id bigint NOT NULL,
    ma_tuyen text,
    ten_tuyen text,
    loai_duong character varying(16),
    loai_duong_ten text,
    phan_loai_xa text,
    don_vi_quan_ly_ten text,
    diem_dau text,
    diem_cuoi text,
    chieu_dai_km numeric(18,6),
    nam_xay_dung integer,
    so_doan integer,
    ngay_cap_nhat timestamp with time zone,
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.dn_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    don_vi_tinh text,
    ket_qua_thuc_hien__so_lieu_doanh_nghiep_htx numeric(28,6),
    ket_qua_thuc_hien__trong_thang numeric(28,6),
    ket_qua_thuc_hien__luy_ke_tu_dau_nam numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dn_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ma_so_doanh_nghiep numeric(28,6),
    ten_doanh_nghiep text,
    dia_chi_tru_so_chinh text,
    ngay_thang_nam_cap_dang text,
    von_dieu_le_dang_ky_vnd numeric(28,6),
    von_dieu_le_gop_thuc_te numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dn_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_doanh_nghiep text,
    ty_le_von_nn_tai_dn numeric(28,6),
    noi_dung_sap_xep text,
    can_cu text,
    don_vi_chu_tri text,
    trang_thai text,
    tien_do_thuc_hien_den_ky text,
    kho_khan_vuong_mac text,
    de_xuat_bien_phap_thuc_h text
);

CREATE TABLE ioc_stc_bieu.dn_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt numeric(28,6),
    ten_quy text,
    du_nguon_dau_nam_truoc numeric(28,6),
    thuc_hien_nam_truoc__tong_nguon_von_phat_sinh__tong_so numeric(28,6),
    thuc_hien_nam_truoc__tong_nguon_von_phat_sinh__trong_do__77ff6f numeric(28,6),
    thuc_hien_nam_truoc__tong_so_su_dung_nguon_vo numeric(28,6),
    thuc_hien_nam_truoc__chenh_lech_nguon_trong_n numeric(28,6),
    du_nguon_dau_nam numeric(28,6),
    ke_hoach_nam__tong_nguon_von_phat_sinh__tong_so numeric(28,6),
    ke_hoach_nam__tong_nguon_von_phat_sinh__trong_do_ho_tro_tu_nsdp numeric(28,6),
    ke_hoach_nam__tong_so_da_su_dung_tu_da numeric(28,6),
    du_nguon_den_het_ky numeric(28,6),
    kho_khan_vuong_mac text,
    de_xuat_kien_nghi_thuc_h text
);

CREATE TABLE ioc_stc_bieu.dt_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    du_an text,
    tong_so numeric(28,6),
    trong_do__cap_moi numeric(28,6),
    trong_do__dieu_chinh numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_dau_tu text,
    nha_dau_tu text,
    quy_mo_dau_tu text,
    tong_von_dau_tu_ty_dong numeric(28,6),
    quyet_dinh_chap_thuan text
);

CREATE TABLE ioc_stc_bieu.dt_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thang text,
    du_an_cap_moi__nam_truoc__so_du_an numeric(28,6),
    du_an_cap_moi__nam_truoc__von_dau_tu_ty_dong numeric(28,6),
    du_an_cap_moi__nam__so_du_an numeric(28,6),
    du_an_cap_moi__nam__von_dau_tu_ty_dong numeric(28,6),
    du_an_cap_moi__so_sanh_nam_voi_nam_truoc__so_du_an numeric(28,6),
    du_an_cap_moi__so_sanh_nam_voi_nam_truoc__von_dau_tu_ty_dong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_01_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_dau_tu text,
    nha_dau_tu_duoc_chap_thu text,
    quyet_dinh_chap_thuan_di text
);

CREATE TABLE ioc_stc_bieu.dt_01_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_dau_tu text,
    nha_dau_tu text,
    van_ban_trinh_cua_so_tai text,
    thoi_han_giai_quyet__trong_han numeric(28,6),
    thoi_han_giai_quyet__qua_han numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.dt_01_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_dau_tu text,
    nha_dau_tu_duoc_chap_thu text,
    thoi_gian_tiep_nhan_ho_s text,
    tien_do_trien_khai__so_van_ban_de_nghi_phoi text,
    tien_do_trien_khai__tinh_hinh_thuc_hien text,
    tien_do_trien_khai__cac_don_vi_phoi_hop_tham text,
    tien_do_trien_khai__cac_don_vi_chua_co_y_kie text,
    thoi_han_du_kien_hoan_th text,
    thoi_han_thuc_hien__trong_han numeric(28,6),
    thoi_han_thuc_hien__qua_han numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.dt_01_7 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    linh_vuc text,
    du_an_da_phe_duyet_danh numeric(28,6),
    du_an_da_co_quyet_dinh_c numeric(28,6),
    du_an_da_tham_dinh_dang numeric(28,6),
    du_an_dang_thuc_hien_tha numeric(28,6),
    du_an_da_huong_dan_ndt_h numeric(28,6),
    du_an_chua_nop_ho_so_de numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_01_8 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    nha_dau_tu_duoc_chap_thu text,
    van_ban_gui_ho_so_cua_so text,
    ly_do_phai_hoan_thien_bo text,
    huong_giai_quyet_thao_go text
);

CREATE TABLE ioc_stc_bieu.dt_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    quyet_dinh_chap_thuan text,
    ten_to_chuc_kinh_te_thuc text,
    dia_diem_dau_tu text,
    quy_mo_dau_tu text,
    von_dau_tu_dang_ky__ty_dong numeric(28,6),
    von_dau_tu_dang_ky__tieu_usd numeric(28,6),
    von_thuc_hien_ty_dong__quy numeric(28,6),
    von_thuc_hien_ty_dong__luy_ke_den_thang_bao_cao numeric(28,6),
    von_chua_thuc_hien numeric(28,6),
    ghi_chu text,
    so_dien_thoai_lien_he text,
    ten_nguoi_lien_he text
);

CREATE TABLE ioc_stc_bieu.dt_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong numeric(28,6),
    so_du_an_duoc_kiem_tra_g numeric(28,6),
    so_du_an_duoc_kiem_tra_g_2 numeric(28,6),
    so_don_vi_bi_su_phat_vi__tong numeric(28,6),
    so_don_vi_bi_su_phat_vi__tong_so_don_vi_da_nop numeric(28,6),
    so_don_vi_bi_su_phat_vi__tong_so_don_vi_chua_nop numeric(28,6),
    tong_so__tong_so_phai_thu numeric(28,6),
    tong_so__tong_so_tien_da_thu numeric(28,6),
    tong_so__tong_so_tien_chua_thu numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.dt_03_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    du_an_duoc_kiem_tra text,
    ten_doanh_nghiep_duoc_ki text,
    ngay_thang_kiem_tra text,
    quyet_dinh_xu_phat_vphc text,
    so_tien_nop_phat_da_thu numeric(28,6),
    so_tien_nop_phat_chua_th numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_03_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    du_an_da_bao_cao text,
    ten_doanh_nghiep_nop_bao text,
    thoi_gian_nop_bao_cao text,
    kho_khan_vuong_mac text,
    bien_phap_thao_go_de_ngh text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_phuong_don_vi text,
    tong_so_du_an_ton_dong_k numeric(28,6),
    so_du_an_da_hoan_thanh_v numeric(28,6),
    so_du_an_dang_tiep_tuc_t numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_doanh_nghiep text,
    ten_du_an text,
    quyet_dinh_phe_duyet_chu text,
    tong_von_dau_tu_ty_dong numeric(28,6),
    dia_diem text,
    kho_khan_vuong_mac_ton_d text,
    co_quan_chu_tri_giai_quy text,
    don_vi_phoi_hop_xu_ly text,
    noi_dung_xu_ly text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_04_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn text,
    tong_von_dau_tu_ty_dong__ngoai_nsnn numeric(28,6),
    dia_diem_thuc_hien_theo text,
    noi_dung_kho_khan_vuong__noi_dung_kkvm text,
    noi_dung_kho_khan_vuong__phan_loai_kkvm_theo_linh text,
    tien_do_du_kien_hoan_tha text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_04_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn text,
    tong_von_dau_tu_ty_dong__ngoai_nsnn numeric(28,6),
    dia_diem_thuc_hien text,
    noi_dung_kho_khan_vuong__noi_dung_kkvm text,
    noi_dung_kho_khan_vuong__phan_loai_kkvm text,
    de_xuat_phuong_an_xu_ly__tu_kiem_tra text,
    de_xuat_phuong_an_xu_ly__kien_nghi_co_quan_co_tha text,
    du_kien_thoi_gian_hoan_t text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_04_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn text,
    tong_von_dau_tu_ty_dong__ngoai_nsnn numeric(28,6),
    dia_diem_thuc_hien text,
    noi_dung_kho_khan_vuong text,
    dieu_kien_ap_dung_co_che text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.dt_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    so_da numeric(28,6),
    ten_du_an text,
    chu_dau_tu text,
    dia_chi_lien_he_cua_nha text,
    so_chu_truong_dau_tu text,
    quy_mo text,
    dia_diem_thuc_hien_du_an text,
    so_von_dang_ky_ty_dong numeric(28,6),
    ly_do_thu_hoi_chu_truong text,
    so_van_ban_thu_hoi text
);

CREATE TABLE ioc_stc_bieu.dt_05_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an_dau_tu text,
    thong_tin_ve_nha_dau_tu__ten_nha_dau_tu text,
    thong_tin_ve_nha_dau_tu__dia_chi text,
    thong_tin_ve_du_an_duoc__so_qdctdt_giay_cndt_ngay text,
    thong_tin_ve_du_an_duoc__quy_mo_du_an text,
    thong_tin_ve_du_an_duoc__dia_diem_thuc_hien_du_an text,
    thong_tin_ve_du_an_duoc__dia_diem_thuc_hien_du_an_2 text,
    thong_tin_ve_du_an_duoc__dien_tich_du_kien_su_dun text,
    thong_tin_ve_du_an_duoc__tong_von_dau_tu__ty_dong numeric(28,6),
    thong_tin_ve_du_an_duoc__tong_von_dau_tu__trieu_usd text,
    thong_tin_ve_du_an_duoc__tien_do_thuc_hien text,
    thong_tin_ve_du_an_duoc__thoi_gian_hoat_dong_cua text,
    tinh_hinh_trien_khai_thu text,
    tinh_trang_du_an text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    du_an_de_nghi_xac_dinh_g text,
    tong_so_du_an numeric(28,6),
    gia_tri_dong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    hinh_thuc_thue_dat_giao text,
    loai_dat text,
    dien_tich_m2 text,
    gia_dat_cu_the_dong_m2 text,
    gia_tri_dong numeric(28,6),
    ket_qua_tham_dinh_cua_ho__so_du_an numeric(28,6),
    ket_qua_tham_dinh_cua_ho__ngay_thang_nam_hoi_dong text,
    ket_qua_tham_dinh_cua_ho__thong_bao_ket_qua_tham_d text,
    trinh_phe_duyet_gia_dat__so_du_an numeric(28,6),
    trinh_phe_duyet_gia_dat__so_ngay_thang_nam_to_tri text,
    quyet_dinh_phe_duyet_gia__so_du_an numeric(28,6),
    quyet_dinh_phe_duyet_gia__so_ngay_thang_nam_quyet text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    to_trinh_so_nong_nghiep text,
    hinh_thuc_thue_dat_giao text,
    loai_dat text,
    dien_tich_m2 numeric(28,6),
    gia_dat_cu_the_dong_m2 text,
    gia_tri_dong numeric(28,6),
    hoi_dong_hop_ngay_thang text,
    tien_do text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_01_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    to_trinh_so_nong_nghiep text,
    hinh_thuc_thue_dat_giao text,
    loai_dat text,
    dien_tich_m2 numeric(28,6),
    gia_dat_cu_the_dong_m2 text,
    gia_tri_dong numeric(28,6),
    ly_do_chua_thuc_hien text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_01_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    to_trinh_so_nong_nghiep text,
    hinh_thuc_thue_dat_giao text,
    loai_dat text,
    dien_tich_m2 text,
    gia_dat_cu_the_dong_m2 text,
    gia_tri_dong numeric(28,6),
    ly_do_tra_lai text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    tong_so_co_so_nha_dat numeric(28,6),
    da_phe_duyet_phuong_an_x numeric(28,6),
    da_hoan_thanh_xu_ly numeric(28,6),
    chua_hoan_thanh_xu_ly numeric(28,6),
    chua_phe_duyet_phuong_an numeric(28,6),
    so_co_so_da_hoan_thanh_x__tong_so_co_so_nha_dat_da numeric(28,6),
    trong_do__da_hoan_thanh_xu_ly_khai__da_hoan_thanh_phuong_an numeric(28,6),
    trong_do__da_hoan_thanh_xu_ly_khai__da_hoan_thanh_dau_thau_c numeric(28,6),
    trong_do__da_hoan_thanh_xu_ly_khai numeric(28,6),
    so_co_so_nha_dat_chua_xu numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.gcs_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    don_vi_dia_chi_nha_dat text,
    tong_so_co_so_nha_dat_do__so_luong__tong_so_co_so_nha_dat_do numeric(28,6),
    tong_so_co_so_nha_dat_do__so_luong__co_so_nha_dat_doi_du_do numeric(28,6),
    tong_so_co_so_nha_dat_do__so_luong__co_so_nha_dat_doi_du_tru numeric(28,6),
    da_hoan_thanh_viec_xu_ly__tong_so_co_so_nha_dat_da numeric(28,6),
    da_hoan_thanh_viec_xu_ly__da_hoan_thanh_xu_ly_khai numeric(28,6),
    da_hoan_thanh_viec_xu_ly__da_co_quyet_dinh_phe_duy numeric(28,6),
    so_chua_xu_ly_theo_phuon__so_co_so_nha_dat_chua_xu numeric(28,6),
    so_chua_xu_ly_theo_phuon__ban_giao_cho_don_vi_khac numeric(28,6),
    so_chua_xu_ly_theo_phuon__chuyen_doi_cong_nang_su numeric(28,6),
    so_chua_xu_ly_theo_phuon__dau_gia_dau_thau_cho_thu numeric(28,6),
    so_chua_xu_ly_theo_phuon__quan_ly_theo_hien_trang numeric(28,6),
    ghi_chu text,
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly__0b144d numeric(28,6),
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly__63e9ce numeric(28,6),
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly_khai numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.gcs_02_2b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    don_vi_dia_chi_nha_dat text,
    tong_so_co_so_nha_dat_do numeric(28,6),
    so_co_so_nha_dat_da_hoan numeric(28,6),
    so_co_so_nha_dat_chua_ho__tong_so_sap_xep numeric(28,6),
    so_co_so_nha_dat_chua_ho__trong_do__da_co_phuong_an_chua_hoa numeric(28,6),
    so_co_so_nha_dat_chua_ho__trong_do__so_co_so_nha_dat_chua_xu numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    don_vi_dia_chi_nha_dat text,
    tong_so_co_so_nha_dat_do__so_luong__tong_so_co_so_nha_dat_do numeric(28,6),
    tong_so_co_so_nha_dat_do__so_luong__co_so_nha_dat_doi_du_do numeric(28,6),
    tong_so_co_so_nha_dat_do__so_luong__co_so_nha_dat_doi_du_tru numeric(28,6),
    tong_so_co_so_nha_dat_do__nha_dat_m2__dien_tich_dat numeric(28,6),
    tong_so_co_so_nha_dat_do__nha_dat_m2__dien_tich_xay_dung numeric(28,6),
    tong_so_co_so_nha_dat_do__nha_dat_m2__dien_tich_su_dung numeric(28,6),
    tong_so_co_so_nha_dat_do__gia_tri_nha_dong__theo_so_sach text,
    tong_so_co_so_nha_dat_do__gia_tri_nha_dong__theo_gia_tri_9abd00 numeric(28,6),
    da_hoan_thanh_viec_xu_ly__tong_so_co_so_nha_dat_da numeric(28,6),
    da_hoan_thanh_viec_xu_ly__da_hoan_thanh_xu_ly_khai numeric(28,6),
    da_hoan_thanh_viec_xu_ly__da_co_quyet_dinh_phe_duy numeric(28,6),
    da_hoan_thanh_viec_xu_ly__thoi_diem_hoan_thanh_van text,
    da_hoan_thanh_viec_xu_ly__phuong_an_xu_ly text,
    so_chua_xu_ly_theo_phuon__so_co_so_nha_dat_chua_xu numeric(28,6),
    so_chua_xu_ly_theo_phuon__ban_giao_cho_don_vi_khac numeric(28,6),
    so_chua_xu_ly_theo_phuon__chuyen_doi_cong_nang_su numeric(28,6),
    so_chua_xu_ly_theo_phuon__dau_gia_dau_thau_cho_thu numeric(28,6),
    so_chua_xu_ly_theo_phuon__quan_ly_theo_hien_trang numeric(28,6),
    phuong_an_xu_ly text,
    ghi_chu text,
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly__0b144d numeric(28,6),
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly__63e9ce numeric(28,6),
    da_hoan_thanh_viec_xu_ly__trong_do__da_hoan_thanh_xu_ly_khai numeric(28,6),
    tong_so_co_so_nha_dat_do__gia_tri_dong__theo_gia_tri_con_lai_30 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.gcs_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    tong_so_du_an numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_03_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_xay_dung text,
    thoi_gian_khoi_cong_hoan text,
    phe_duyet_quyet_toan_von__so_quyet_dinh text,
    phe_duyet_quyet_toan_von__ngay_thang_nam text,
    phe_duyet_quyet_toan_von__chu_dau_tu text,
    phe_duyet_quyet_toan_von__gia_tri_quyet_toan_duoc__tong_so numeric(28,6),
    phe_duyet_quyet_toan_von__gia_tri_quyet_toan_duoc__trong_65952c numeric(28,6),
    phe_duyet_quyet_toan_von__gia_tri_quyet_toan_duoc__trong_1ec611 numeric(28,6),
    gia_tri_tai_san_theo_quy numeric(28,6),
    gia_tri_tai_san_ban_giao numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_03_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_xay_dung text,
    thoi_gian_khoi_cong_hoan text,
    du_an_da_hoan_thanh_ban__tong_so_du_an_da_hoan_th text,
    du_an_da_hoan_thanh_ban__gia_tri_quyet_toan_duoc__tong_so text,
    du_an_da_hoan_thanh_ban__gia_tri_quyet_toan_duoc__trong__d8d27a text,
    du_an_da_hoan_thanh_ban__gia_tri_quyet_toan_duoc__trong__e079ff text,
    du_an_da_hoan_thanh_ban__gia_tri_tai_san_theo_quy text,
    du_an_da_hoan_thanh_ban__gia_tri_tai_san_ban_giao text,
    du_an_da_hoan_thanh_ban__tai_lieu_minh_chung__van_ban_ch_e771ba text,
    du_an_da_hoan_thanh_ban__tai_lieu_minh_chung__bien_ban_ban_giao text,
    du_an_chua_hoan_thanh_ba__tong_so_du_an_chua_hoan text,
    du_an_chua_hoan_thanh_ba__ly_do_chua_hoan_thanh text,
    du_an_chua_hoan_thanh_ba__giai_phap_hoan_thanh text,
    ghi_chu text,
    chu_dau_tu text,
    du_an_khong_tao_nen_tai text
);

CREATE TABLE ioc_stc_bieu.gcs_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    tong_so numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    van_ban_de_nghi_cua_co_q__so_luong_ho_so numeric(28,6),
    van_ban_de_nghi_cua_co_q__van_ban_de_nghi text,
    van_ban_de_nghi_cua_co_q__ngay_thang_nam text,
    van_ban_de_nghi_cua_co_q__co_quan_don_vi_trinh text,
    tham_dinh_hoac_tham_muu__so_luong_ho_so numeric(28,6),
    tham_dinh_hoac_tham_muu__van_ban_de_nghi text,
    tham_dinh_hoac_tham_muu__ngay_thang_nam text,
    tham_dinh_hoac_tham_muu__da_xu_ly numeric(28,6),
    tham_dinh_hoac_tham_muu__dang_xu_ly numeric(28,6),
    tham_dinh_hoac_tham_muu__chuyen_vien_duoc_giao_nh text,
    phe_duyet_hoac_y_kien_cu__so_quyet_dinh_thong_bao text,
    phe_duyet_hoac_y_kien_cu__ngay_thang_nam text,
    phe_duyet_hoac_y_kien_cu__da_xu_ly numeric(28,6),
    phe_duyet_hoac_y_kien_cu__chua_xu_ly numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_04_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    van_ban_de_nghi_cua_co_q__van_ban_de_nghi text,
    van_ban_de_nghi_cua_co_q__ngay_thang_nam text,
    van_ban_de_nghi_cua_co_q__co_quan_don_vi_trinh text,
    y_kien_cua_so_tai_chinh__van_ban_gui_co_quan_don text,
    y_kien_cua_so_tai_chinh__ngay_thang_nam text,
    y_kien_cua_so_tai_chinh__ly_do_chua_du_dieu_kien text,
    y_kien_cua_so_tai_chinh__chuyen_vien_duoc_giao_nh text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.gcs_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_co_quan_don_vi_xa_ph text,
    dinh_muc_su_dung_xe_o_to__tong_so_luong_xe_toi_da numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_phuc_vu_cong_tac__d1b604 numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_phuc_vu_cong_tac__ae85fa numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_phuc_vu_cong_tac__901a7a numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_chuyen_dung__tong_so numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_chuyen_dung__tron_7f21c7 numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_chuyen_dung__tron_35a26d numeric(28,6),
    dinh_muc_su_dung_xe_o_to__trong_do__xe_chuyen_dung__tron_035150 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__nam_dua_vao_su_dung text,
    so_xe_o_to_hien_co_cua_c__bien_so_xe text,
    so_xe_o_to_hien_co_cua_c__nhan_hieu_so_loai text,
    so_xe_o_to_hien_co_cua_c__tong_so_xe_hien_co_den_3 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__5afc09 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__71778c numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__811b3d numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__f38159 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__d62ad4 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__fe02a8 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_phuc_vu_cong_tac__a2d5f5 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_chuyen_dung__tong_0f4f55 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_chuyen_dung__tron_77d41b numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_chuyen_dung__tron_8b6cb7 numeric(28,6),
    so_xe_o_to_hien_co_cua_c__trong_do__xe_chuyen_dung__tron_3162bc numeric(28,6),
    thieu_thua_so_dinh_muc__tong_so_xe numeric(28,6),
    thieu_thua_so_dinh_muc__trong_do__xe_phuc_vu_cong_tac_chun numeric(28,6),
    thieu_thua_so_dinh_muc__trong_do__xe_chuyen_dung numeric(28,6),
    ghi_chu text,
    can_bo_duoc_phan_cong_th text
);

CREATE TABLE ioc_stc_bieu.gcs_05_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    xa_phuong text,
    don_vi text,
    bien_che text,
    may_tinh_01_bo_hoac_01_c__dinh_muc text,
    may_tinh_01_bo_hoac_01_c__tong_so_hien_co numeric(28,6),
    may_tinh_01_bo_hoac_01_c__trong_do__may_tinh numeric(28,6),
    may_tinh_01_bo_hoac_01_c__trong_do__may_tinh_xach_tay numeric(28,6),
    may_tinh_01_bo_hoac_01_c__thua_thieu_so_voi_dinh_m numeric(28,6),
    may_in_01_chiec_03_bien__dinh_muc numeric(28,6),
    may_in_01_chiec_03_bien__tong_so_hien_co numeric(28,6),
    may_in_01_chiec_03_bien__thua_thieu_so_voi_dinh_m text,
    may_scan_01_chiec_15_bie__dinh_muc text,
    may_scan_01_chiec_15_bie__tong_so_hien_co numeric(28,6),
    may_scan_01_chiec_15_bie__thua_thieu_so_voi_dinh_m text,
    may_photocopy_01_chiec_1__dinh_muc text,
    may_photocopy_01_chiec_1__tong_so_hien_co numeric(28,6),
    may_photocopy_01_chiec_1__thua_thieu_so_voi_dinh_m text,
    may_chieu__dinh_muc text,
    may_chieu__tong_so_hien_co numeric(28,6),
    may_chieu__thua_thieu_so_voi_dinh_m text,
    may_tinh_bang_ipad__dinh_muc text,
    may_tinh_bang_ipad__tong_so_hien_co numeric(28,6),
    may_tinh_bang_ipad__thua_thieu_so_voi_dinh_m numeric(28,6),
    gia_tri__nguyen_gia_dong numeric(28,6),
    gia_tri__gia_tri_con_lai_dong numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.hcsn_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an_nhiem_vu text,
    don_vi_tinh text,
    tong_so numeric(28,6),
    chuyen_tiep numeric(28,6),
    cap_moi numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.hcsn_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an_don_vi_lap_bao text,
    tong_so_du_an numeric(28,6),
    dia_diem_dau_tu text,
    thoi_gian_thuc_hien_du_k text,
    tong_muc_dau_tu_du_kien__tong_so numeric(28,6),
    tong_muc_dau_tu_du_kien__von_dau_tu_cong_ngan_sac__tong_so numeric(28,6),
    tong_muc_dau_tu_du_kien__von_dau_tu_cong_ngan_sac__ngan_sach_tw numeric(28,6),
    tong_muc_dau_tu_du_kien__von_dau_tu_cong_ngan_sac__ngan__a211ff numeric(28,6),
    tong_muc_dau_tu_du_kien__cac_nguon_von_hop_phap_k numeric(28,6),
    ke_hoach_von_nam_da_giao__tong_so numeric(28,6),
    ke_hoach_von_nam_2026_da__trong_do__ngan_sach_tw text,
    ke_hoach_von_nam_da_giao__ngan_sach_tinh numeric(28,6),
    giai_ngan_kh_von_nam_202__tong_so numeric(28,6),
    giai_ngan_kh_von_nam_202__trong_do__ngan_sach_tw text,
    giai_ngan_kh_von_nam_202__ngan_sach_tinh numeric(28,6),
    tien_do_thuc_hien_phe_du__to_trinh_cua_chu_dau_tu text,
    tien_do_thuc_hien_phe_du__bao_cao_tham_dinh_cua_so text,
    tien_do_thuc_hien_phe_du__quyet_dinh_phe_duyet_chu text,
    tinh_hinh_thuc_hien text
);

CREATE TABLE ioc_stc_bieu.hcsn_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    du_an_nhiem_vu_don_vi_th text,
    tong_so_du_an_nhiem_vu numeric(28,6),
    hinh_thuc_thuc_hien text,
    thoi_gian_thuc_hien text,
    danh_muc_va_du_kien_kinh__tong_cong numeric(28,6),
    danh_muc_va_du_kien_kinh__nsnn numeric(28,6),
    danh_muc_va_du_kien_kinh__nguon_von_hop_phap_khac numeric(28,6),
    tong_du_toan_giao_nam__tong_cong numeric(28,6),
    tong_du_toan_giao_nam__du_toan_da_co_qd_bo_sung__tong_so numeric(28,6),
    tong_du_toan_giao_nam__du_toan_da_co_qd_bo_sung__giao_dau_nam numeric(28,6),
    tong_du_toan_giao_nam__du_toan_da_co_qd_bo_sung__bo_sung_a26e8d numeric(28,6),
    tong_du_toan_giao_nam__du_toan_theo_to_trinh_cu numeric(28,6),
    so_uoc_giai_ngan_den_nga numeric(28,6),
    to_trinh_cua_stc_qd_bo_s__to_trinh_cua_stc text,
    to_trinh_cua_stc_qd_bo_s__qd_cua_ubnd_tinh text,
    tien_do_trien_khai_thuc text
);

CREATE TABLE ioc_stc_bieu.hcsn_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt text,
    ten_don_vi text,
    du_toan_ubnd_tinh_giao__tong_so numeric(28,6),
    du_toan_ubnd_tinh_giao__giao_dau_nam numeric(28,6),
    du_toan_ubnd_tinh_giao__dieu_chinh_bo_sung_trong numeric(28,6),
    du_toan_stc_da_thong_bao numeric(28,6),
    du_toan_da_nhap_tabmis numeric(28,6),
    du_toan_don_vi_cap_1_da numeric(28,6),
    kinh_phi_don_vi_cap_1_ch numeric(28,6),
    kinh_phi_da_thuc_hien_ch numeric(28,6),
    kinh_phi_chua_thuc_hien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.hcsn_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt text,
    ten_don_vi_su_nghiep text,
    tong_cong numeric(28,6),
    chuyen_nguon_nam_truoc numeric(28,6),
    quyet_dinh_giao_du_toan numeric(28,6),
    tong_du_toan_dieu_chinh numeric(28,6),
    quyet_dinh_so_2862_qd_ub numeric(28,6),
    quyet_dinh_so_153_qd_ubn numeric(28,6),
    quyet_dinh_so_194_qd_ubn numeric(28,6),
    quyet_dinh_so_215_qd_ubn numeric(28,6),
    quyet_dinh_so_312_qd_ubn numeric(28,6),
    quyet_dinh_so_307_qd_ubn numeric(28,6),
    quyet_dinh_so_365_qd_ubn numeric(28,6),
    qd_426_qd_ubnd_ngay_11_0 numeric(28,6),
    qd_427_qd_ubnd_ngay_11_2 numeric(28,6),
    qd_428_qd_ubnd_ngay_11_0 numeric(28,6),
    qd_429_qd_ubnd_ngay_11_0 numeric(28,6),
    qd_430_qd_ubnd_ngay_11_0 numeric(28,6),
    qd_435_qd_ubnd_ngay_13_0 numeric(28,6),
    quyet_dinh_so_468_qd_ubn numeric(28,6),
    qd_587_qd_ubnd_ngay_9_03 numeric(28,6),
    qd_588_qd_ubnd_ngay_9_03 numeric(28,6),
    qd_597_qd_ubnd_ngay_11_3 numeric(28,6),
    qd_677_qd_ubnd_ngay_14_3 numeric(28,6),
    qd_680_qd_ubnd_ngay_14_3 numeric(28,6),
    qd_690_qd_ubnd_ngay_16_3 numeric(28,6),
    qd_717_qd_ubnd_ngay_19_3 numeric(28,6),
    qd_724_qd_ubnd_ngay_19_3 numeric(28,6),
    qd_738_qd_ubnd_ngay_19_3 numeric(28,6),
    qd_so_749_qd_ubnd_ngay_2 numeric(28,6),
    qd_755_qd_ubnd_ngay_21_3 numeric(28,6),
    qd_798_qd_ubnd_ngay_25_3 numeric(28,6),
    qd_801_qd_ubnd_ngay_26_3 numeric(28,6),
    qd_810_qd_ubnd_ngay_26_3 numeric(28,6),
    quyet_dinh_so_824_qd_ubn numeric(28,6),
    qd_830_qd_ubnd_ngay_28_3 numeric(28,6),
    quyet_dinh_so_1164_qd_ub numeric(28,6),
    quyet_dinh_so_1172_qd_ub numeric(28,6),
    quyet_dinh_so_1202_qd_ub numeric(28,6),
    quyet_dinh_so_1227_qd_ub numeric(28,6),
    quyet_dinh_so_1256_qd_ub numeric(28,6),
    quyet_dinh_so_1259_qd_ub numeric(28,6),
    quyet_dinh_so_1311_qd_ub numeric(28,6),
    quyet_dinh_so_1318_qd_ub numeric(28,6),
    quyet_dinh_so_1360_qd_ub numeric(28,6),
    quyet_dinh_so_1379_qd_ub numeric(28,6),
    qd_1498_qd_ubnd_ngay_04 numeric(28,6),
    quyet_dinh_so_1530_qd_ub numeric(28,6),
    quyet_dinh_so_1610_qd_ub numeric(28,6),
    quyet_dinh_so_1588_qd_ub numeric(28,6),
    quyet_dinh_so_1618_qd_ub numeric(28,6),
    quyet_dinh_so_1611_qd_ub numeric(28,6),
    quyet_dinh_so_1612_qd_ub numeric(28,6),
    quyet_dinh_so_1643_qd_ub numeric(28,6),
    quyet_dinh_so_1615_qd_ub numeric(28,6),
    quyet_dinh_so_1614_qd_ub numeric(28,6),
    quyet_dinh_so_1685_qd_ub numeric(28,6),
    quyet_dinh_so_1727_qd_ub numeric(28,6),
    quyet_dinh_so_1729_qd_ub numeric(28,6),
    quyet_dinh_so_1750_qd_ub numeric(28,6),
    quyet_dinh_so_1757_qd_ub numeric(28,6),
    quyet_dinh_so_1762_qd_ub numeric(28,6),
    quyet_dinh_so_1768_qd_ub numeric(28,6),
    quyet_dinh_so_1801_qd_ub numeric(28,6),
    "1815_qd_ubnd_ngay_25_5_2" numeric(28,6),
    quyet_dinh_so_1816_qd_ub numeric(28,6),
    quyet_dinh_so_1878_qd_ub numeric(28,6),
    quyet_dinh_so_1895_qd_ub numeric(28,6),
    quyet_dinh_so_1924_q_ubn numeric(28,6),
    "1930_qd_ubnd_ngay_01_6_2" numeric(28,6),
    quyet_dinh_so_1933_qd_ub numeric(28,6),
    quyet_dinh_so_1950_qd_ub numeric(28,6),
    quyet_dinh_so_1951_qd_ub numeric(28,6),
    quyet_dinh_so_1981_qd_ub numeric(28,6),
    quyet_dinh_so_1980_qd_ub numeric(28,6),
    quyet_dinh_so_1983_qd_ub numeric(28,6),
    quyet_dinh_so_1984_qd_ub numeric(28,6),
    quyet_dinh_so_1993_qd_ub numeric(28,6),
    quyet_dinh_so_1994_qd_ub numeric(28,6),
    quyet_dinh_so_2027_qd_ub numeric(28,6),
    quyet_dinh_so_2042_qd_ub numeric(28,6),
    quyet_dinh_so_2062_qd_ub numeric(28,6),
    quyet_dinh_so_2134_qd_ub numeric(28,6),
    quyet_dinh_so_2206_qd_ub numeric(28,6),
    quyet_dinh_so_2195_qd_ub numeric(28,6),
    quyet_dinh_so_2218_qd_ub numeric(28,6),
    quyet_dinh_so_2224_qd_ub numeric(28,6),
    quyet_dinh_so_2261_qd_ub numeric(28,6),
    quyet_dinh_so_2210_qd_ub numeric(28,6),
    quyet_dinh_so_2291_qd_ub numeric(28,6),
    quyet_dinh_so_2358_qd_ub numeric(28,6),
    quyet_dinh_so_2349_qd_ub numeric(28,6),
    quyet_dinh_so_2350_qd_ub numeric(28,6),
    quyet_dinh_so_2374_qd_ub numeric(28,6),
    quyet_dinh_so_2386_qd_ub numeric(28,6),
    quyet_dinh_so_2398_qd_ub numeric(28,6),
    quyet_dinh_so_2408_qd_ub numeric(28,6),
    quyet_dinh_so_2424_qd_ub numeric(28,6),
    quyet_dinh_so_2427_qd_ub numeric(28,6),
    quyet_dinh_so_2431_qd_ub numeric(28,6),
    quyet_dinh_so_2443_qd_ub numeric(28,6),
    quyet_dinh_so_2478_qd_ub numeric(28,6),
    quyet_dinh_so_2471_qd_ub numeric(28,6),
    quyet_dinh_so_2514_qd_ub numeric(28,6),
    quyet_dinh_so_2494_qd_ub numeric(28,6),
    quyet_dinh_so_2562_qd_ub numeric(28,6),
    quyet_dinh_so_2573_qd_ub__2026 numeric(28,6),
    quyet_dinh_so_2589_qd_ub numeric(28,6),
    quyet_dinh_so_2585_qd_ub numeric(28,6),
    quyet_dinh_so_2701_qd_ub numeric(28,6),
    quyet_dinh_so_2700_qd_ub numeric(28,6),
    quyet_dinh_so_2734_qd_ub numeric(28,6),
    quyet_dinh_so_2755_qd_ub numeric(28,6),
    quyet_dinh_so_2756_qd_ub numeric(28,6),
    quyet_dinh_so_2697_qd_ub numeric(28,6),
    quyet_dinh_so_2824_qd_ub numeric(28,6),
    quyet_dinh_so_2847_qd_ub numeric(28,6),
    quyet_dinh_so_2837_qd_ub numeric(28,6),
    quyet_dinh_so_2850_qd_ub numeric(28,6),
    quyet_dinh_2912_qd_ubnd numeric(28,6),
    trong_do__quyet_dinh_so_2921_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_2925_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_2926_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_2946_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_2935_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3008_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3122_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3121_qd_ub numeric(28,6),
    trong_do__quyet_dinh_3139_qd_ubnd numeric(28,6),
    trong_do__quyet_dinh_so_3172_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3169_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3214_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3235_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3232_qd_ub numeric(28,6),
    trong_do__quyet_dinh_so_3277_qd_ub numeric(28,6),
    so_phan_bo_cap_phat_theo__so_tien numeric(28,6),
    so_phan_bo_cap_phat_theo__so_thong_bao_thong_tri text,
    so_phan_bo_cap_phat_theo__ngay_thang_nam_thong_bao text,
    du_toan_con_lai_chua_cap text,
    so_tabmis__ten_don_vi_truc_thuoc_ne text,
    so_tabmis__so_tien numeric(28,6),
    so_tabmis__chuong numeric(28,6),
    so_tabmis__loai numeric(28,6),
    du_toan_chua_nhap_tabmis numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.hcsn_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt text,
    ten_don_vi text,
    du_toan_ubnd_tinh_giao_t numeric(28,6),
    kinh_phi_da_phan_bo_den numeric(28,6),
    kinh_phi_da_co_chu_truon numeric(28,6),
    kinh_phi_con_lai_chua_ph numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.hcsn_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_quan_don_vi text,
    nhu_cau_tien_luong_theo numeric(28,6),
    du_kien_nhu_cau_chi_tu_n numeric(28,6),
    du_kien_nhu_cau_chi_tu_n_2 numeric(28,6),
    kinh_phi_da_duoc_giao_du__tong_cong numeric(28,6),
    kinh_phi_da_duoc_giao_du__kinh_phi_giao_dau_nam numeric(28,6),
    kinh_phi_da_duoc_giao_du__kinh_phi_bo_sung_trong_n numeric(28,6),
    so_thuc_hien_tien_luong numeric(28,6),
    kinh_phi_da_chi_tra__tong_cong numeric(28,6),
    kinh_phi_da_chi_tra__tu_nguon_nsnn numeric(28,6),
    kinh_phi_da_chi_tra__tu_nguon_thu numeric(28,6),
    kinh_phi_luong_con_lai_p__tong_cong numeric(28,6),
    kinh_phi_luong_con_lai_p__tu_nguon_nsnn numeric(28,6),
    kinh_phi_luong_con_lai_p__tu_nguon_thu numeric(28,6),
    kinh_phi_thua_thieu_so_v numeric(28,6),
    tu_nguon_ngan_sach_nha_n numeric(28,6),
    tu_nguon_thu numeric(28,6),
    ghi_chu_nguyen_nhan_thua text
);

CREATE TABLE ioc_stc_bieu.hcsn_06_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    co_quan_don_vi_dia_phuon text,
    tong_so_van_ban_chua_gia numeric(28,6),
    tong_so_van_ban_tiep_nha numeric(28,6),
    so_van_ban_da_giai_quyet numeric(28,6),
    so_van_ban_chua_giai_quy numeric(28,6),
    so_van_ban_tra_lai_do_kh numeric(28,6),
    so_van_ban_khong_du_dieu numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.hcsn_06_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_don_vi_xa_phuong text,
    van_ban_de_nghi_cua_don__noi_dung_de_nghi_bo_sung text,
    van_ban_de_nghi_cua_don__so_ngay_van_ban text,
    van_ban_de_nghi_cua_don__ngay_so_tai_chinh_nhan_v text,
    van_ban_de_nghi_cua_don__so_tien_de_nghi_trieu_do text,
    nguoi_xu_ly text,
    lanh_dao_phu_trach text,
    y_kien_cua_so_tai_chinh__du_co_so_giai_quyet__da_giai_qu_33fd6d text,
    y_kien_cua_so_tai_chinh__du_co_so_giai_quyet__dang_giai__d1ba2d text,
    y_kien_cua_so_tai_chinh__chua_du_co_so_giai_quyet text,
    y_kien_cua_so_tai_chinh__khong_du_co_so_giai_quye text,
    chi_chu text
);

CREATE TABLE ioc_stc_bieu.kt_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_ten_du_an text,
    tong_muc_dau_tu_du_kien numeric(28,6),
    du_kien_nguon_von_thuc_h__tong_cong numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_trung_uong_chu numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_dia_phuong__ngan_sach_tinh numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_dia_phuong__ngan_sach_xa numeric(28,6),
    du_kien_nguon_von_thuc_h__huy_dong_khac numeric(28,6),
    tong_so_du_an numeric(28,6),
    tien_do_thuc_hien__du_an_da_phe_duyet numeric(28,6),
    tien_do_thuc_hien__du_an_da_lua_chon_nha_th numeric(28,6),
    tien_do_thuc_hien__du_an_da_ky_hop_dong_va numeric(28,6),
    tien_do_thuc_hien__du_an_da_tam_ung_hop_don numeric(28,6),
    ghi_chu text,
    tien_do_thuc_hien__ke_hoach_von_duoc_tinh_g numeric(28,6),
    tien_do_thuc_hien__ke_hoach_von_cap_xa_da_p numeric(28,6),
    tien_do_thuc_hien__von_da_giai_ngan_den_ky numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_ten_du_an text,
    tong_muc_dau_tu_du_kien numeric(28,6),
    du_kien_nguon_von_thuc_h__tong_cong numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_trung_uong_chu numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_dia_phuong__ngan_sach_tinh numeric(28,6),
    du_kien_nguon_von_thuc_h__ngan_sach_dia_phuong__ngan_sach_xa numeric(28,6),
    du_kien_nguon_von_thuc_h__huy_dong_khac numeric(28,6),
    tong_so_du_an numeric(28,6),
    tien_do_trien_khai_thuc__du_an_da_phe_duyet numeric(28,6),
    tien_do_trien_khai_thuc__so_quyet_dinh_phe_duyet text,
    tien_do_trien_khai_thuc__da_phan_bo_giao_ke_hoach text,
    tien_do_trien_khai_thuc__du_an_da_lua_chon_nha_th numeric(28,6),
    tien_do_trien_khai_thuc__du_an_da_ky_hop_dong_va numeric(28,6),
    tien_do_trien_khai_thuc__du_an_da_tam_ung_hop_don numeric(28,6),
    ghi_chu text,
    tien_do_trien_khai_thuc__ke_hoach_von_ubnd_tinh_giao numeric(28,6),
    tien_do_trien_khai_thuc__von_cap_xa_da_phan_bo numeric(28,6),
    tien_do_trien_khai_thuc__von_da_giai_ngan numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    danh_muc_du_an text,
    so_du_an numeric(28,6),
    tong_muc_dau_tu__tong_so_tat_ca_cac_nguon numeric(28,6),
    tong_muc_dau_tu__von_doi_ung numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__tong_so numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__nstw_cap_phat numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__vay_lai numeric(28,6),
    ke_hoach_von_nam__tong_so_tat_ca_cac_nguon numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__tong_so numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__von_cap_phat_tu_nstw numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__von_vay_lai numeric(28,6),
    ke_hoach_von_nam__von_doi_ung_ngan_sach_ti numeric(28,6),
    giai_ngan_ke_hoach_von_d__tong_so_tat_ca_cac_nguon numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__tong_so numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__von_cap_phat_tu_nstw numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__von_vay_lai numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_doi_ung_ngan_sach_ti numeric(28,6),
    ty_le_giai_ngan_cac_nguo numeric(28,6),
    ty_le_giai_ngan_von_cap numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.kt_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    danh_muc_du_an text,
    nha_tai_tro text,
    quyet_dinh_phe_duyet_du text,
    chu_dau_tu text,
    thoi_gian_du_an_sat_thuc__khoi_cong numeric(28,6),
    thoi_gian_du_an_sat_thuc__hoan_thanh numeric(28,6),
    tong_muc_dau_tu__tong_so_tat_ca_cac_nguon numeric(28,6),
    tong_muc_dau_tu__von_doi_ung_trieu_vnd numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__quy_doi_ra_tien_vnd_tri_d4adc6 numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__quy_doi_ra_tien_vnd_tri_93d7ed numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__quy_doi_ra_tien_vnd_tri_8489ad numeric(28,6),
    tong_muc_dau_tu__von_nuoc_ngoai__quy_doi_ra_tien_vnd_tri_d2c8b6 numeric(28,6),
    ke_hoach_von_nam__tong_so_tat_ca_cac_nguon numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__tong_so numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__von_cap_phat_tu_nstw numeric(28,6),
    ke_hoach_von_nam__von_nuoc_ngoai__von_vay_lai numeric(28,6),
    ke_hoach_von_nam__von_doi_ung_ngan_sach_ti numeric(28,6),
    giai_ngan_ke_hoach_von_d__tong_so_tat_ca_cac_nguon numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__tong_so numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__von_cap_phat_tu_nstw numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_nuoc_ngoai__von_vay_lai numeric(28,6),
    giai_ngan_ke_hoach_von_d__von_doi_ung_ngan_sach_ti numeric(28,6),
    ty_le_giai_ngan_cac_nguo numeric(28,6),
    ty_le_giai_ngan_von_nn_c numeric(28,6),
    tien_do_thuc_hien text
);

CREATE TABLE ioc_stc_bieu.kt_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chuong_trinh_nguon_von text,
    ke_hoach_von_keo_dai_cac__tong_cong numeric(28,6),
    ke_hoach_von_keo_dai_cac__da_phan_bo numeric(28,6),
    ke_hoach_von_keo_dai_cac__chua_phan_bo numeric(28,6),
    ke_hoach_von_keo_dai_cac__thu_hoi_ve_ngan_sach_tin numeric(28,6),
    ke_hoach_von_keo_dai_cac__1039_qd_ttg_ngay_11_6_20 numeric(28,6),
    so_von_da_phan_bo_hoac_d__tong_cong numeric(28,6),
    so_von_da_phan_bo_hoac_d__670_qd_ubnd_ngay_13_3_20 numeric(28,6),
    so_von_da_phan_bo_hoac_d__1931_qd_ubnd_ngay_01_6_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__2105_qd_ubnd_ngay_17_6_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__2723_qd_ubnd_ngay_06_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__2932_qd_ubnd_ngay_20_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__3405_qd_ubnd_ngay_21_9_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__2948_qd_ubnd_ngay_20_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__3396_qd_ubnd_ngay_19_9_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__963_ttr_stc_ngay_04_10_2 numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__tong_cong numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__3200_qd_ubnd_ngay_07_9_2 numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__3338_qd_ubnd_ngay_16_9_2 numeric(28,6),
    ke_hoach_von_keo_dai_cac__tong_cong_2 numeric(28,6),
    ke_hoach_von_keo_dai_cac__da_phan_bo_2 numeric(28,6),
    ke_hoach_von_keo_dai_cac__chua_phan_bo_2 numeric(28,6),
    ghi_chu text,
    so_von_da_phan_bo_hoac_d__943_ttr_stc_ngay_29_9_20 numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__da_phan_bo numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__chua_phan_bo numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__chia_ra__giai_doan_2_613b02 numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__chia_ra__thu_hoi_ve__d9347d numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__1039_qd_ttg_ngay_11_6_20 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__670_qd_ubnd_ngay_13_3_20 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__1931_qd_ubnd_ngay_01_6_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__2105_qd_ubnd_ngay_17_6_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__2723_qd_ubnd_ngay_06_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__2932_qd_ubnd_ngay_20_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__3405_qd_ubnd_ngay_21_9_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__2948_qd_ubnd_ngay_20_8_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__3396_qd_ubnd_ngay_19_9_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__943_ttr_stc_ngay_29_9_20 numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__trong_do__3200_qd_ubnd_ngay_07_9_2 numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__trong_do__3338_qd_ubnd_ngay_16_9_2 numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__da_phan_bo_2 numeric(28,6),
    ke_hoach_von_keo_dai_cac__trong_do__chua_phan_bo_2 numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__quyet_dinh_3932_qd_ubnd numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__quyet_dinh_3921_qd_ubnd numeric(28,6),
    so_von_thu_hoi_ve_ngan_s__trong_do__quyet_dinh_3932_qd_ubnd numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__to_trinh_1103_ttr_stc_ng numeric(28,6),
    so_von_da_phan_bo_hoac_d__trong_do__to_trinh_1111_ttr_stc_ng numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_quan_don_vi_dia_phuon text,
    tong numeric(28,6),
    ngan_sach_trung_uong numeric(28,6),
    ngan_sach_dia_phuong numeric(28,6),
    ke_hoach_von_giai_doan_2__cong numeric(28,6),
    ke_hoach_von_giai_doan_2__ngan_sach_trung_uong numeric(28,6),
    ke_hoach_von_giai_doan_2__ngan_sach_dia_phuong numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_phat_trien__ngan__1d08d4 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_phat_trien__ngan__a794c4 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_giam_ngheo__ngan__2b23a5 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_giam_ngheo__ngan__86a716 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_nong_thon_m numeric(28,6),
    ke_hoach_von_giai_doan_2__tong numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__ngan_a7644c numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__ngan_c449ab numeric(28,6),
    ke_hoach_von_giai_doan_2__ctmtqg_phong_chong_ma_tu__ngan_909123 numeric(28,6),
    luy_ke_giai_ngan_den_het__tong_so numeric(28,6),
    luy_ke_giai_ngan_den_het__chuong_trinh_phat_trien numeric(28,6),
    luy_ke_giai_ngan_den_het__chuong_trinh_giam_ngheo numeric(28,6),
    luy_ke_giai_ngan_den_het__chuong_trinh_nong_thon_m numeric(28,6),
    ty_le_giai_ngan_von_nstw numeric(28,6),
    ghi_chu text,
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_phong numeric(28,6),
    ty_le_giai_ngan_von_thuc numeric(28,6),
    ty_le_giai_ngan_von_giai numeric(28,6),
    tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tron_493d86 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tron_befaf5 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_phat_trien__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_phat_trien__ngan__7221eb numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_phat_trien__ngan__55918a numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_gnbv__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_gnbv__trong__ba3c03 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_gnbv__trong__262554 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_giam_ngheo__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_giam_ngheo__ngan__010612 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_giam_ngheo__ngan__5290f8 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_xd_ntm numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_nong_thon_m__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_nong_thon_m__ngan_96cffc numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_nong_thon_m__ngan_84bf83 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_nong_thon_m__ngan_c28441 numeric(28,6),
    ke_hoach_von_giai_doan_2__tong_so_2 numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__ngan_sach_trung_uong numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__ngan_sach_dia_phuong_2 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__tong numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__tron_733222 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_muc_tieu_qu__tron_5f1a9f numeric(28,6),
    ke_hoach_von_giai_doan_2__ctmtqg_phong_chong_ma_tu numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_xay_du numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tong_so_2 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tron_ba7749 numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_phat_t__tron_ce172a numeric(28,6),
    luy_ke_giai_ngan_den_het__tong_so_moi numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_ph_043ae3 numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_gnbv numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_xd_ntm numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_phat_t_2 numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_phong_moi numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_xay_du numeric(28,6),
    luy_ke_giai_ngan_den_het__trong_do__chuong_trinh_mtqg_phat_t_3 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_quan_don_vi_dia_phuon text,
    tong_ke_hoach_von_thuc_h numeric(28,6),
    ke_hoach_von_giai_doan_2__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__so_von_keo_dai_sang_nam__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__so_von_keo_dai_sang_nam__chuon_1e01d1 numeric(28,6),
    ke_hoach_von_giai_doan_2__so_von_keo_dai_sang_nam__chuon_a3fdb7 numeric(28,6),
    ke_hoach_von_giai_doan_2__so_von_keo_dai_sang_nam__chuon_647c39 numeric(28,6),
    ke_hoach_von_giai_doan_2__ke_hoach_von_nam numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do_so_von_cac_xa_d numeric(28,6),
    ke_hoach_von_giai_doan_2__von_ngan_sach_trung_uong__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__von_ngan_sach_trung_uong__chuo_71be6a numeric(28,6),
    ke_hoach_von_giai_doan_2__von_ngan_sach_trung_uong__chuo_675c9f numeric(28,6),
    giai_ngan_den_ngay__tong_so numeric(28,6),
    giai_ngan_den_ngay__chuong_trinh_mtqg_dtts_m numeric(28,6),
    giai_ngan_den_ngay__chuong_trinh_mtqg_gnbv numeric(28,6),
    giai_ngan_den_ngay__chuong_trinh_mtqg_ntm numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_417 numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    ty_le_giai_ngan_chung numeric(28,6),
    trong_do__ty_le_von_giai_doan_2021 numeric(28,6),
    trong_do__ty_le_von_giai_doan_2026 numeric(28,6),
    ghi_chu text,
    ke_hoach_von_giai_doan_2__tong_so_moi numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_giam_n numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_xay_du numeric(28,6),
    ke_hoach_von_giai_doan_2__tong_so_2 numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_xd_ntm numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_phat_t_2 numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_phat_t_3 numeric(28,6),
    giai_ngan_den_ngay__giai_ngan_ke_hoach_von_g__tong_so numeric(28,6),
    giai_ngan_den_ngay__giai_ngan_ke_hoach_von_g__chuong_tri_6acc79 numeric(28,6),
    giai_ngan_den_ngay__giai_ngan_ke_hoach_von_g__chuong_tri_b0da3a numeric(28,6),
    giai_ngan_den_ngay__giai_ngan_ke_hoach_von_g__chuong_tri_71b239 numeric(28,6),
    giai_ngan_den_ngay__ke_hoach_von_giai_doan_2__tong_so numeric(28,6),
    giai_ngan_den_ngay__ke_hoach_von_giai_doan_2__chuong_tri_d40588 numeric(28,6),
    giai_ngan_den_ngay__ke_hoach_von_giai_doan_2__chuong_tri_c4d330 numeric(28,6),
    giai_ngan_den_ngay__ke_hoach_von_giai_doan_2__chuong_tri_8b009d numeric(28,6),
    trong_do__ty_le_giai_ngan_von_giai numeric(28,6),
    trong_do__ty_le_giai_ngan_von_giai_2 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_04_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_quan_don_vi_dia_phuon text,
    tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__tong_so numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_dtts_m numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_gnbv numeric(28,6),
    ke_hoach_von_giai_doan_2__chuong_trinh_mtqg_ntm numeric(28,6),
    ke_hoach_von_nstw_giai_d__tong_so numeric(28,6),
    ke_hoach_von_nstw_giai_d__chuong_trinh_mtqg_417 numeric(28,6),
    ke_hoach_von_nstw_giai_d__chuong_trinh_mtqg_phat_t numeric(28,6),
    ke_hoach_von_nstw_giai_d__chuong_trinh_mtqg_phong numeric(28,6),
    giai_ngan_den_ngay__tong_so numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_dtts_m numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_gnbv numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_ntm numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_417 numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    giai_ngan_den_ngay__trong_do__chuong_trinh_mtqg_phong numeric(28,6),
    ty_le_giai_ngan_chung numeric(28,6),
    ghi_chu text,
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_giam_n numeric(28,6),
    ke_hoach_von_giai_doan_2__trong_do__chuong_trinh_mtqg_xay_du numeric(28,6),
    ke_hoach_von_nstw_giai_d__trong_do__chuong_trinh_mtqg_xd_ntm numeric(28,6),
    ke_hoach_von_nstw_giai_d__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    ke_hoach_von_nstw_giai_d__trong_do__chuong_trinh_mtqg_phong numeric(28,6),
    ke_hoach_von_nstw_giai_d__trong_do__chuong_trinh_mtqg_phat_t_2 numeric(28,6),
    giai_ngan_den_ky_bao_cao__tong_so numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_phat_t numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_giam_n numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_xay_du numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_xd_ntm numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_phat_t_2 numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_phong numeric(28,6),
    giai_ngan_den_ky_bao_cao__trong_do__chuong_trinh_mtqg_phat_t_3 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.kt_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_kien_nghi_cua_c text,
    tong_so_kien_nghi__tong_so numeric(28,6),
    tong_so_kien_nghi__trong_do_so_kien_nghi_so numeric(28,6),
    phan_loai__da_giai_quyet__trong_han text,
    phan_loai__da_giai_quyet__qua_han numeric(28,6),
    phan_loai__chua_giai_quyet__trong_han numeric(28,6),
    phan_loai__chua_giai_quyet__qua_han numeric(28,6),
    thoi_han_cac_nganh_gui_b text,
    thoi_han_so_tai_chinh_to text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    du_toan_tw_giao numeric(28,6),
    du_toan_tinh_giao numeric(28,6),
    kich_ban_nam numeric(28,6),
    kich_ban_luy_ke numeric(28,6),
    luy_ke_het_thang_truoc numeric(28,6),
    thuc_hien_trong_thang numeric(28,6),
    luy_ke_thuc_hien_den_nga numeric(28,6),
    so_sanh_du_toan_tw_giao numeric(28,6),
    so_sanh_du_toan_tinh_giao numeric(28,6),
    so_sanh_kich_ban_nam numeric(28,6),
    so_sanh_kich_ban_luy_ke numeric(28,6),
    so_sanh_cung_ky_nam_truoc numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    du_toan_tw_giao numeric(28,6),
    du_toan_tinh_giao numeric(28,6),
    kich_ban_thang numeric(28,6),
    kich_ban_luy_ke numeric(28,6),
    kich_ban_nam numeric(28,6),
    luy_ke_het_thang_truoc numeric(28,6),
    thuc_hien_trong_thang numeric(28,6),
    luy_ke_den_ngay numeric(28,6),
    so_sanh_du_toan_tw_giao numeric(28,6),
    so_sanh_du_toan_tinh_giao numeric(28,6),
    so_sanh_kich_ban_thang numeric(28,6),
    so_sanh_kich_ban_luy_ke numeric(28,6),
    so_sanh_kich_ban_nam numeric(28,6),
    so_sanh_cung_ky_nam_truoc numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    loai_du_an text,
    dia_diem text,
    tong_gia_tri_quy_dat__so_lo numeric(28,6),
    tong_gia_tri_quy_dat__so_tien numeric(28,6),
    so_du_kien_nop_ngan_sach numeric(28,6),
    thuc_hien_den_ky numeric(28,6),
    con_phai_thuc_hien numeric(28,6),
    kho_khan_vuong_mac text,
    kien_nghi_de_xuat text,
    ghi_chu text,
    kha_nang_thuc_hien_nam_2026 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_01_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_don_vi text,
    du_toan_thu_nam numeric(28,6),
    chi_tiet__thu_can_doi numeric(28,6),
    chi_tiet__thu_su_dung_dat numeric(28,6),
    chi_tiet__thu_xo_so numeric(28,6),
    chi_tiet__thu_huy_dong_dong_gop numeric(28,6),
    chi_tiet__thu_hai_quan numeric(28,6),
    kich_ban_thu_nam__kich_ban_luy_ke numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_can_doi_2 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_su_dung_dat_2 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_xo_so_2 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_huy_dong_dong_gop_2 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_hai_quan_2 numeric(28,6),
    kich_ban_thu_nam__ca_nam numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_can_doi_3 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_su_dung_dat_3 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_xo_so_3 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_huy_dong_dong_gop_3 numeric(28,6),
    kich_ban_thu_nam__chi_tiet__thu_hai_quan_3 numeric(28,6),
    luy_ke_thu_den_ngay__tong_so numeric(28,6),
    luy_ke_thu_den_ngay__trong_do__thu_can_doi numeric(28,6),
    luy_ke_thu_den_ngay__trong_do__thu_su_dung_dat numeric(28,6),
    luy_ke_thu_den_ngay__trong_do__thu_xo_so numeric(28,6),
    luy_ke_thu_den_ngay__trong_do__thu_huy_dong_dong_gop numeric(28,6),
    luy_ke_thu_den_ngay__trong_do__thu_hai_quan numeric(28,6),
    so_sanh_thuc_hien_voi__du_toan_tinh_giao numeric(28,6),
    so_sanh_thuc_hien_voi__kich_ban_luy_ke numeric(28,6),
    so_sanh_thuc_hien_voi__kich_ban_nam numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_01_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_don_vi text,
    du_toan_hdnd_nam_2026 numeric(28,6),
    trong_do__thu_can_doi numeric(28,6),
    trong_do__thu_su_dung_dat numeric(28,6),
    trong_do__thu_xo_so numeric(28,6),
    trong_do__thu_huy_dong_dong_gop numeric(28,6),
    trong_do__thu_hai_quan numeric(28,6),
    luy_ke_den_ngay_22_10_20 numeric(28,6),
    trong_do__thu_can_doi_2 numeric(28,6),
    trong_do__thu_su_dung_dat_2 numeric(28,6),
    trong_do__thu_xo_so_2 numeric(28,6),
    trong_do__thu_huy_dong_dong_gop_2 numeric(28,6),
    trong_do__thu_hai_quan_2 numeric(28,6),
    th_so_voi_dt_2026 numeric(28,6),
    trong_do__thu_can_doi_3 numeric(28,6),
    trong_do__thu_su_dung_dat_3 numeric(28,6),
    trong_do__thu_xo_so_3 numeric(28,6),
    trong_do__thu_huy_dong_dong_gop_3 numeric(28,6),
    trong_do__thu_hai_quan_3 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_01_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    mst text,
    ten_doanh_nghiep text,
    thuc_hien_nam_2025 numeric(28,6),
    nam_2026__du_toan_nam_2026 numeric(28,6),
    nam_2026__thuc_hien_den_ngay_27_10 numeric(28,6),
    nam_2026__so_sanh_thuc_hien_voi_du numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt text,
    noi_dung_cac_khoan_chi text,
    du_toan_tw_giao numeric(28,6),
    du_toan_tinh_giao numeric(28,6),
    chi_ngan_sach_cung_ky_na numeric(28,6),
    luy_ke_het_thang_truoc numeric(28,6),
    thuc_hien_trong_thang numeric(28,6),
    luy_ke_thuc_hien_den_nga numeric(28,6),
    so_sanh_thuc_hien_voi__du_toan_tw_giao numeric(28,6),
    so_sanh_thuc_hien_voi__du_toan_tinh_giao numeric(28,6),
    so_sanh_thuc_hien_voi__cung_ky_nam_truoc numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa_phuong text,
    du_toan_nam__tong_du_toan numeric(28,6),
    du_toan_nam__chi_dau_tu_phat_trien numeric(28,6),
    du_toan_nam__chi_thuong_xuyen numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__du_toan_giao_tinh_dau_na numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_dau_tu_phat_trien numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_thuong_xuyen numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__du_toan_bo_tinh_sung_tro numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_dau_tu_phat_trien_2 numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_thuong_xuyen_2 numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chuyen_nguon_nam_truoc numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_dau_tu_phat_trien_3 numeric(28,6),
    du_toan_nam__chia_theo_cac_nguon_kinh__chi_thuong_xuyen_3 numeric(28,6),
    thuc_hien_den_ky__tong_chi numeric(28,6),
    thuc_hien_den_ky__chi_dau_tu_phat_trien numeric(28,6),
    thuc_hien_den_ky__chi_thuong_xuyen numeric(28,6),
    so_sanh_thuc_hien_voi_du__tong_so numeric(28,6),
    so_sanh_thuc_hien_voi_du__chi_dau_tu_phat_trien numeric(28,6),
    so_sanh_thuc_hien_voi_du__chi_thuong_xuyen numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    du_toan_giao numeric(28,6),
    da_su_dung numeric(28,6),
    du_toan_con_lai_chua_pha numeric(28,6),
    kinh_phi_10_tiet_kiem_ch numeric(28,6),
    kinh_phi_con_lai_duoc_su numeric(28,6),
    kinh_phi_da_co_chu_truon numeric(28,6),
    du_toan_chua_su_dung numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_xa text,
    nhu_cau_kinh_phi_theo_ph numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_doi_voi_nguoi numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tang_qua_chuc numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_ho_tro_tien_d numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tro_giup_cac numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chi_tra_tro_cap_hang_tha numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__kinh_phi_thuc_hien_chinh numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__che_do_uu_dai_doi_voi_ng numeric(28,6),
    su_nghiep_y_te__ho_tro_dong_bhyt_cho_cac numeric(28,6),
    su_nghiep_y_te__kinh_phi_ho_tro_hang_tha numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_ho_tr numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_thuc_hien numeric(28,6),
    su_nghiep_y_te__chi_kham_suc_khoe_dinh_k numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_sang_loc numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_chinh numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_ho_tro_chi_ph numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_phat_trien_gi numeric(28,6),
    su_nghiep_giao_duc__hoc_bong_chi_phi_hoc_tap numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_hoc_sinh numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_chinh_sa numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_uu_tien numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_pho_cap_giao_du numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_bua_an_t numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_2 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_tra_phu_cap numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_cong_tac_ho numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_ho_tro_nguoi_du numeric(28,6),
    chi_hoat_dong_co_quan_nh__chinh_sach_ho_tro_can_bo numeric(28,6),
    kinh_phi_da_giao numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_doi_voi_nguoi_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tang_qua_chuc_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_ho_tro_tien_d_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tro_giup_cac_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chi_tra_tro_cap_hang_tha_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__kinh_phi_thuc_hien_chinh_2 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__che_do_uu_dai_doi_voi_ng_2 numeric(28,6),
    su_nghiep_y_te__ho_tro_dong_bhyt_cho_cac_2 numeric(28,6),
    su_nghiep_y_te__kinh_phi_ho_tro_hang_tha_2 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_ho_tr_2 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_thuc_hien_2 numeric(28,6),
    su_nghiep_y_te__chi_kham_suc_khoe_dinh_k_2 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_sang_loc_2 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_chinh_2 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_ho_tro_chi_ph_2 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_phat_trien_gi_2 numeric(28,6),
    su_nghiep_giao_duc__hoc_bong_chi_phi_hoc_tap_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_hoc_sinh_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_chinh_sa_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_uu_tien_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_pho_cap_giao_du_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_bua_an_t_2 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_4 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_tra_phu_cap_2 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_cong_tac_ho_2 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_ho_tro_nguoi_du_2 numeric(28,6),
    chi_hoat_dong_co_quan_nh__chinh_sach_ho_tro_can_bo_2 numeric(28,6),
    kinh_phi_da_su_dung numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_doi_voi_nguoi_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tang_qua_chuc_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_ho_tro_tien_d_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tro_giup_cac_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chi_tra_tro_cap_hang_tha_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__kinh_phi_thuc_hien_chinh_3 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__che_do_uu_dai_doi_voi_ng_3 numeric(28,6),
    su_nghiep_y_te__ho_tro_dong_bhyt_cho_cac_3 numeric(28,6),
    su_nghiep_y_te__kinh_phi_ho_tro_hang_tha_3 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_ho_tr_3 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_thuc_hien_3 numeric(28,6),
    su_nghiep_y_te__chi_kham_suc_khoe_dinh_k_3 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_sang_loc_3 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_chinh_3 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_ho_tro_chi_ph_3 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_phat_trien_gi_3 numeric(28,6),
    su_nghiep_giao_duc__hoc_bong_chi_phi_hoc_tap_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_hoc_sinh_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_chinh_sa_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_uu_tien_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_pho_cap_giao_du_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_5 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_bua_an_t_3 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_6 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_tra_phu_cap_3 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_cong_tac_ho_3 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_ho_tro_nguoi_du_3 numeric(28,6),
    chi_hoat_dong_co_quan_nh__chinh_sach_ho_tro_can_bo_3 numeric(28,6),
    kinh_phi_thua_thieu_giua numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_doi_voi_nguoi_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tang_qua_chuc_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_ho_tro_tien_d_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chinh_sach_tro_giup_cac_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__chi_tra_tro_cap_hang_tha_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__kinh_phi_thuc_hien_chinh_4 numeric(28,6),
    su_nghiep_dam_bao_xa_hoi__che_do_uu_dai_doi_voi_ng_4 numeric(28,6),
    su_nghiep_y_te__ho_tro_dong_bhyt_cho_cac_4 numeric(28,6),
    su_nghiep_y_te__kinh_phi_ho_tro_hang_tha_4 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_ho_tr_4 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_thuc_hien_4 numeric(28,6),
    su_nghiep_y_te__chi_kham_suc_khoe_dinh_k_4 numeric(28,6),
    su_nghiep_y_te__ho_tro_chi_phi_sang_loc_4 numeric(28,6),
    su_nghiep_y_te__kinh_phi_thuc_hien_chinh_4 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_ho_tro_chi_ph_4 numeric(28,6),
    su_nghiep_giao_duc__chinh_sach_phat_trien_gi_4 numeric(28,6),
    su_nghiep_giao_duc__hoc_bong_chi_phi_hoc_tap_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_hoc_sinh_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_chinh_sa_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_uu_tien_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_pho_cap_giao_du_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_7 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_ho_tro_bua_an_t_4 numeric(28,6),
    su_nghiep_giao_duc__kinh_phi_thuc_hien_chinh_8 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_tra_phu_cap_4 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_chi_cong_tac_ho_4 numeric(28,6),
    chi_hoat_dong_co_quan_nh__kinh_phi_ho_tro_nguoi_du_4 numeric(28,6),
    chi_hoat_dong_co_quan_nh__chinh_sach_ho_tro_can_bo_4 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    nhu_cau_kinh_phi numeric(28,6),
    kinh_phi_da_duoc_giao numeric(28,6),
    kinh_phi_thua_thieu_so_n numeric(28,6),
    kinh_phi_da_chi_tra numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    can_bo_chuyen_quan text,
    stt numeric(28,6),
    xa_phuong text,
    so_don_vi_tren_dia_ban_x numeric(28,6),
    so_bien_che_duoc_giao numeric(28,6),
    so_bien_che_co_mat numeric(28,6),
    tong_nhu_cau_kinh_phi_ti numeric(28,6),
    quan_ly_hanh_chinh_qlnn numeric(28,6),
    su_nghiep_giao_duc numeric(28,6),
    su_nghiep_y_te numeric(28,6),
    su_nghiep_khac numeric(28,6),
    kinh_phi_tien_luong_phu numeric(28,6),
    quan_ly_hanh_chinh_qlnn_2 numeric(28,6),
    su_nghiep_giao_duc_2 numeric(28,6),
    su_nghiep_y_te_2 numeric(28,6),
    su_nghiep_khac_2 numeric(28,6),
    kinh_phi_tien_luong_phu_2 numeric(28,6),
    trong_do__quan_ly_hanh_chinh_qlnn_3 numeric(28,6),
    trong_do__su_nghiep_giao_duc_3 numeric(28,6),
    trong_do__su_nghiep_y_te_3 numeric(28,6),
    trong_do__su_nghiep_khac_3 numeric(28,6),
    luy_ke_tien_luong_da_chi numeric(28,6),
    trong_do__quan_ly_hanh_chinh_qlnn_4 numeric(28,6),
    trong_do__su_nghiep_giao_duc_4 numeric(28,6),
    trong_do__su_nghiep_y_te_4 numeric(28,6),
    trong_do__su_nghiep_khac_4 numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_05_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    nhu_cau_kinh_phi text,
    kinh_phi_da_duoc_giao text,
    kinh_phi_thua_thieu_so_n text,
    kinh_phi_da_chi_tra text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_06_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    du_toan_duoc_giao__tong_so numeric(28,6),
    du_toan_duoc_giao__chi_dau_tu_phat_trien numeric(28,6),
    du_toan_duoc_giao__chi_thuong_xuyen numeric(28,6),
    du_toan_da_phan_bo__tong_so numeric(28,6),
    du_toan_da_phan_bo__chi_dau_tu_phat_trien numeric(28,6),
    du_toan_da_phan_bo__chi_thuong_xuyen numeric(28,6),
    du_toan_con_lai__tong_so numeric(28,6),
    du_toan_con_lai__chi_dau_tu_phat_trien numeric(28,6),
    du_toan_con_lai__chi_thuong_xuyen numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_06_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    ten_xa text,
    du_toan_nam numeric(28,6),
    du_toan_da_su_dung numeric(28,6),
    chi_phong_chong_khac_phu numeric(28,6),
    nhiem_vu_quan_trong_ve_q numeric(28,6),
    nhiem_vu_khac numeric(28,6),
    du_toan_con_lai numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_07_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    chi_tieu text,
    tong_so numeric(28,6),
    tang_thu_thu_hoi_giam_ch__cong numeric(28,6),
    tang_thu_thu_hoi_giam_ch__tang_thu_nsnn numeric(28,6),
    tang_thu_thu_hoi_giam_ch__thu_hoi_giam_chi_tx_nsnn numeric(28,6),
    tang_thu_thu_hoi_giam_ch__thu_hoi_giam_chi_dt_nsnn numeric(28,6),
    thu_hoi_va_giam_chi_cho numeric(28,6),
    kien_nghi_khac text,
    giam_lo numeric(28,6),
    tang_thu_thu_hoi_giam_ch__thu_hoi_giam_chi_nsnn numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.ns_07_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    chi_tiet_noi_dung_kien_n text,
    don_vi_ra_soat_thuc_hien text,
    kien_nghi_con_ton numeric(28,6),
    thuyet_minh_nguyen_nhan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.ns_08_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_xa_phuong text,
    van_ban_de_nghi_cua_don__noi_dung_de_nghi_bo_sung text,
    van_ban_de_nghi_cua_don__so_ngay_van_ban text,
    van_ban_de_nghi_cua_don__ngay_so_tai_chinh_nhan_v text,
    van_ban_de_nghi_cua_don__so_tien_de_nghi_trieu_do numeric(28,6),
    tien_do_giai_quyet__du_co_so_giai_quyet__da_giai_quyet_g_9c275e text,
    tien_do_giai_quyet__du_co_so_giai_quyet__so_tien_trieu_dong numeric(28,6),
    tien_do_giai_quyet__du_co_so_giai_quyet__dang_giai_quyet_681ab8 text,
    tien_do_giai_quyet__du_co_so_giai_quyet__dang_giai_quyet_0b8f07 text,
    tien_do_giai_quyet__chua_du_co_so_giai_quyet text,
    chi_chu_nguyen_nhan_chua text
);

CREATE TABLE ioc_stc_bieu.tc_t_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    ke_hoach_von_thu_tuong_c__tong_so numeric(28,6),
    ke_hoach_von_thu_tuong_c__trong_do_so_von_da_phan numeric(28,6),
    ke_hoach_von_dau_tu_cong__tong_so_gom_ca_von_nam_truoc__tong_so numeric(28,6),
    ke_hoach_von_dau_tu_cong__tong_so_gom_ca_von_nam_truoc___1a8df7 numeric(28,6),
    ke_hoach_von_dau_tu_cong__bao_gom__ke_hoach_giao_nam__tong_so numeric(28,6),
    ke_hoach_von_dau_tu_cong__bao_gom__ke_hoach_giao_nam__so_e01329 numeric(28,6),
    ke_hoach_von_dau_tu_cong__bao_gom__ke_hoach_giao_nam__so_fb05b4 numeric(28,6),
    ke_hoach_von_dau_tu_cong__bao_gom__ke_hoach_von_nam_truo_9aa66a numeric(28,6),
    so_von_da_giai_ngan__tong_so_gom_ca_von_keo_d numeric(28,6),
    so_von_da_giai_ngan__giai_ngan_thuoc_kh_von_g__tong_so_g_62b956 numeric(28,6),
    so_von_da_giai_ngan__giai_ngan_thuoc_kh_von_g__trong_do__a89ebf numeric(28,6),
    so_von_da_giai_ngan__giai_ngan_so_von_nam_truoc_keo_dai numeric(28,6),
    ty_le_giai_ngan__so_voi_tong_kh_von_da_ph numeric(28,6),
    ty_le_giai_ngan__so_voi_kh_von_thu_tuong numeric(28,6),
    ghi_chu_tong_so_kh_da_ca text
);

CREATE TABLE ioc_stc_bieu.tc_t_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    chu_dau_tu text,
    ke_hoach_von_nam numeric(28,6),
    von_giai_ngan_den_ky_bao numeric(28,6),
    ty_le_giai_ngan numeric(28,6),
    theo_kich_ban_giai_ngan__so_von_con_phai_giai_nga_2 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    tong_cong numeric(28,6),
    cac_du_an_da_gui_ho_so_d numeric(28,6),
    cac_du_an_gui_ho_so_sau numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    cot_b text,
    danh_muc_du_an_cong_trin text,
    chu_dau_tu text,
    tong_muc_dau_tu numeric(28,6),
    tong_du_toan numeric(28,6),
    thoi_gian_nhan_ho_so__ngay_thang_nam text,
    bien_ban_tham_tra_quyet__ngay_thang_nam text,
    bao_cao_tham_tra_quyet_t__so_bao_cao text,
    bao_cao_tham_tra_quyet_t__ngay_thang_nam text,
    quyet_dinh_phe_duyet_quy__so_quyet_dinh text,
    quyet_dinh_phe_duyet_quy__ngay_thang_nam text,
    gia_tri_chu_dau_tu_de_ng numeric(28,6),
    gia_tri_quyet_toan_duoc numeric(28,6),
    chenh_lech_gia_tri_de_ng numeric(28,6),
    luy_ke_von_gn_den_thoi_d numeric(28,6),
    nguon_von text,
    gia_tri_thu_hoi_sau_phe numeric(28,6),
    hoan_thanh_thu_hoi_danh text,
    gia_tri_phai_tra numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    danh_muc_du_an text,
    cdt text,
    tong_muc_dau_tu numeric(28,6),
    tong_du_toan numeric(28,6),
    to_trinh__so_ky_hieu text,
    to_trinh__ngay_thang_nam text,
    tg_nhan_ho_so text,
    van_ban_de_nghi_bo_sung__so_ky_hieu text,
    van_ban_de_nghi_bo_sung__ngay_thang_nam text,
    thoi_han_yeu_cau_bo_sung text,
    thoi_gian_hoan_thanh_bo text,
    thoi_gian_hoan_thanh_qt text,
    tien_do_thuc_hien_hoac_v text,
    gia_tri_cdt_de_nghi_qt numeric(28,6),
    luy_ke_von_thanh_toan numeric(28,6),
    nguon_von text,
    can_bo_thuc_hien_tham_tr text,
    ghi_chu text,
    luu_y text
);

CREATE TABLE ioc_stc_bieu.tc_t_02_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    danh_muc_du_an text,
    cdt text,
    tong_muc_dau_tu numeric(28,6),
    tong_du_toan numeric(28,6),
    to_trinh__so_ky_hieu text,
    to_trinh__ngay_thang_nam text,
    gia_tri_cdt_de_nghi_qt numeric(28,6),
    luy_ke_von_thanh_toan numeric(28,6),
    nguon_von text,
    cb_giao_nhan_hs text,
    ghi_chu text,
    luu_y text
);

CREATE TABLE ioc_stc_bieu.tc_t_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    quyet_dinh_giao_ke_hoach text,
    kh_nam__tong_so numeric(28,6),
    kh_nam__nguon_thu_tien_su_dung_d numeric(28,6),
    kh_nam__nguon_thu_tien_su_dung_d_2 numeric(28,6),
    so_da_nhap_tabmis__tong_so numeric(28,6),
    so_da_nhap_tabmis__nguon_thu_tien_su_dung_d numeric(28,6),
    so_da_nhap_tabmis__nguon_thu_tien_su_dung_d_2 numeric(28,6),
    so_chua_nhap_tabmis numeric(28,6),
    so_thu_tu_sdd_ns_bao_cao__so_thu_tien_dat numeric(28,6),
    so_thu_tu_sdd_ns_bao_cao__tang_giam numeric(28,6),
    ty_le_so_da_nhap_voi_kh numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_03_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    cot_a text,
    tt text,
    noi_dung text,
    ma_du_an numeric(28,6),
    khoan_muc text,
    ma_kho_bac numeric(28,6),
    ke_hoach_von_duoc_giao_n numeric(28,6),
    nguon_thu_tien_su_dung_d numeric(28,6),
    so_con_lai_chua_nhap_tab numeric(28,6),
    so_da_nhap_so_voi_ke_hoa numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_03_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    xa_phuong text,
    tong_cong numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_494_qd_ubnd_ngay_2__tong_so numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_494_qd_ubnd_ngay_2__nguo_5331c7 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_494_qd_ubnd_ngay_2__nguo_b0f3d2 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_1968_qd_ubnd_ngay__tong_so numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_1968_qd_ubnd_ngay__nguon_b501c9 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_1968_qd_ubnd_ngay__nguon_406769 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__quyet_dinh_so_2388_qd_ub numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_2948_qd_ubnd_ngay numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3378_qd_ubnd_ngay__tong_so numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3378_qd_ubnd_ngay__nguon_5e13d5 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3378_qd_ubnd_ngay__nguon_4cea50 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3394_qd_ubnd_ngay__tong_so numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3394_qd_ubnd_ngay__nguon_b2ad5a numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3394_qd_ubnd_ngay__nguon_8b3b25 numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_3521_qd_ubnd_ngay__tong_so numeric(28,6),
    qd_so_3521_qd_ubnd_ngay__nguon_thu_sdd_thuc_hien numeric(28,6),
    qd_so_3521_qd_ubnd_ngay__nguon_thu_tien_sdd_bo_su numeric(28,6),
    tong_da_nhap_tabmis__tong_so numeric(28,6),
    tong_da_nhap_tabmis__nguon_thu_sdd_thuc_hien numeric(28,6),
    tong_da_nhap_tabmis__nguon_thu_tien_sdd_bo_su numeric(28,6),
    tong_da_nhap_tabmis__nguon_sdd_chi_cho_gpmb_v numeric(28,6),
    tong_con_lai_chua_nhap_t__tong_so numeric(28,6),
    tong_con_lai_chua_nhap_t__nguon_thu_sdd_thuc_hien numeric(28,6),
    tong_con_lai_chua_nhap_t__nguon_thu_tien_sdd_bo_su numeric(28,6),
    tong_con_lai_chua_nhap_t__nguon_sdd_chi_cho_gpmb_v numeric(28,6),
    ghi_chu text,
    ke_hoach_nam_2026_bo_sun__qd_so_4126_qd_ubnd_ngay__tong_so numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_4126_qd_ubnd_ngay__nguon_thu_sd numeric(28,6),
    ke_hoach_nam_2026_bo_sun__qd_so_4126_qd_ubnd_ngay__nguon_thu_ti numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.tc_t_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    don_vi_da_co_bao_cao_tre text,
    don_vi_chua_gui_bao_cao text,
    chu_truong_dau_tu__lan_dau numeric(28,6),
    chu_truong_dau_tu__dieu_chinh numeric(28,6),
    phe_duyet_du_an__lan_dau numeric(28,6),
    phe_duyet_du_an__dieu_chinh numeric(28,6),
    bao_cao_danh_gia_ban_dau numeric(28,6),
    bao_cao_dinh_ky_6_thang numeric(28,6),
    bao_cao_dinh_ky_nam numeric(28,6),
    so_du_an_da_giam_sat numeric(28,6),
    so_du_an_chua_giam_sat numeric(28,6),
    bao_cao_danh_gia_ket_thu numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt text,
    noi_dung text,
    ma_so text,
    nhom_du_an text,
    chu_truong_dau_tu__lan_dau__so_qd text,
    chu_truong_dau_tu__lan_dau__ngay_thang_nam text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_1__so_qd text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_1__ngay_thang_nam text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_2__so_qd text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_2__ngay_thang_nam text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_3__so_qd text,
    chu_truong_dau_tu__dieu_chinh_bo_sung_lan_3__ngay_thang_nam text,
    phe_duyet_du_an__lan_dau__so_qd text,
    phe_duyet_du_an__lan_dau__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_1__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_1__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_2__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_2__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_3__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_3__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_4__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_4__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_5__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_5__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_6__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_6__ngay_thang_nam text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_7__so_qd text,
    phe_duyet_du_an__dieu_chinh_bo_sung_lan_7__ngay_thang_nam text,
    tmdt_trieu_dong numeric(28,6),
    nguon_von text,
    thoi_gian_thuc_hien_du_a text,
    khoi_cong_hoan_thanh text,
    thoi_gian_thi_cong_thang text,
    bao_cao_danh_gia_ban_dau__so_bao_cao text,
    bao_cao_danh_gia_ban_dau__ngay_thang_nam text,
    nam__bc_dinh_ky_6_thang_truoc__so_bao_cao text,
    nam__bc_dinh_ky_6_thang_truoc__ngay_thang_nam text,
    nam__bc_dinh_ky_nam_truoc_10__so_bao_cao numeric(28,6),
    nam_2026__bc_dinh_ky_nam_truoc_10__ngay_thang_nam text,
    nam__bcgs_truoc_khi_dieu_chin__so_bao_cao text,
    nam__bcgs_truoc_khi_dieu_chin__ngay_thang_nam text,
    nam__bcgs_truoc_khi_dieu_chin__so_bao_cao_2 text,
    nam__bcgs_truoc_khi_dieu_chin__ngay_thang_nam_2 text,
    bc_danh_gia_ket_thuc_du__so_bao_cao text,
    bc_danh_gia_ket_thuc_du__ngay_thang_nam text,
    bc_danh_gia_tac_dong__so_bao_cao numeric(28,6),
    bc_danh_gia_tac_dong__ngay_thang_nam text,
    kien_nghi text,
    tinh_trang_xu_ly_kien_ng text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_04_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    don_vi text,
    don_vi_da_cap_nhat_tren text,
    da_gui_thong_tin_can_bo text,
    van_ban_cua_don_vi_phat__so_ky_hieu text,
    van_ban_cua_don_vi_phat__ngay_thang_nam text,
    dau_moi_cac_don_vi__ho_ten text,
    dau_moi_cac_don_vi__chuc_vu_don_vi_cong_tac text,
    dau_moi_cac_don_vi__so_dien_thoai text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tc_t_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung text,
    so_du_tam_ung_tuan_truoc numeric(28,6),
    so_da_xu_ly_trong_tuan__tam_ung_tang_them_ung_mo numeric(28,6),
    so_da_xu_ly_trong_tuan__so_tam_ung_da_thu_hoi numeric(28,6),
    so_du_tam_ung_ky_bao_cao numeric(28,6),
    trong_do__so_du_tam_ung_trong_thoi numeric(28,6),
    trong_do__so_tam_ung_chua_thu_hoi numeric(28,6),
    trong_do__cac_khoan_tam_ung_qua_ha__tong_cong numeric(28,6),
    trong_do__cac_khoan_tam_ung_qua_ha__trong_do__co_kha_nan_84f255 numeric(28,6),
    trong_do__cac_khoan_tam_ung_qua_ha__trong_do__kho_co_kha_bd2fd6 numeric(28,6),
    so_sanh_so_tam_ung_qua_h__so_voi_tong_so_du_tam_un numeric(28,6),
    so_sanh_so_tam_ung_qua_h__trong_do_kho_co_kha_nang numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.tc_t_05_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    ma_du_an numeric(28,6),
    so_du_tam_ung_den_thoi_d numeric(28,6),
    so_du_tam_ung_trong_han numeric(28,6),
    so_tam_ung_chua_thu_hoi numeric(28,6),
    trong_do_cac_khoan_tam_u__tong numeric(28,6),
    trong_do_cac_khoan_tam_u__noi_dung_chi__xl numeric(28,6),
    trong_do_cac_khoan_tam_u__noi_dung_chi__gpmb numeric(28,6),
    trong_do_cac_khoan_tam_u__noi_dung_chi__qlda numeric(28,6),
    trong_do_cac_khoan_tam_u__noi_dung_chi__khac numeric(28,6),
    qua_han_kho_co_kha_nang numeric(28,6),
    nguyen_nhan_giai_phap_th text,
    ma_kb numeric(28,6),
    ten_cong_trinh_da_bo_ma text,
    kiem_tra text
);

CREATE TABLE ioc_stc_bieu.tc_t_06_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    phu_luc text,
    noi_dung text,
    tong_so_du_an numeric(28,6),
    so_du_an_da_hoan_thanh_t numeric(28,6),
    so_du_an_dang_tiep_tuc_t numeric(28,6),
    ghi_chu text,
    so_du_an_ky_truoc numeric(28,6),
    giam_so_voi_ky_truoc numeric(28,6),
    ty_le_giam numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.tc_t_06_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chu_dau_tu text,
    ten_du_an text,
    quyet_dinh_phe_duyet_chu text,
    tong_von_dau_tu_ty_dong numeric(28,6),
    dia_diem text,
    kho_khan_vuong_mac_ton_d text,
    co_quan_chu_tri_giai_quy text,
    don_vi_phoi_hop_xu_ly text,
    noi_dung_xu_ly text,
    ghi_chu text,
    kho_khan_vuong_mac_phat_sinh_moi_chu_dau_tu_bao_ text,
    du_an_het_kho_khan_vuong_mac_de_xuat_dua_ra_khoi text
);

CREATE TABLE ioc_stc_bieu.tc_t_06_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn numeric(28,6),
    tong_von_dau_tu_ty_dong__ngoai_nsnn text,
    dia_diem_thuc_hien_theo text,
    noi_dung_kho_khan_vuong__noi_dung_kkvm text,
    noi_dung_kho_khan_vuong__phan_loai_kkvm_theo_linh text,
    tien_do_du_kien_hoan_tha text,
    ghi_chu text,
    tien_do_thuc_hien_den_thoi_diem_bao_cao_chu_dau_ text,
    bien_phap_khac_phuc_doi_voi_tung_du_an_chu_dau_t text,
    du_an_het_kho_khan_vuong_mac_de_xuat_dua_ra_khoi text
);

CREATE TABLE ioc_stc_bieu.tc_t_06_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn numeric(28,6),
    tong_von_dau_tu_ty_dong__ngoai_nsnn text,
    dia_diem_thuc_hien text,
    noi_dung_kho_khan_vuong__noi_dung_kkvm text,
    noi_dung_kho_khan_vuong__phan_loai_kkvm text,
    de_xuat_phuong_an_xu_ly__tu_kiem_tra text,
    de_xuat_phuong_an_xu_ly__kien_nghi_co_quan_co_tha text,
    du_kien_thoi_gian_hoan_t text,
    ghi_chu text,
    tien_do_thuc_hien_chu_dau_tu_bao_cao_ky_thang_10 text,
    du_an_het_kho_khan_vuong_mac_de_xuat_dua_ra_khoi text
);

CREATE TABLE ioc_stc_bieu.tc_t_06_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    chu_dau_tu text,
    quyet_dinh_phe_duyet_ctd text,
    tong_von_dau_tu_ty_dong__nsnn numeric(28,6),
    tong_von_dau_tu_ty_dong__ngoai_nsnn text,
    dia_diem_thuc_hien text,
    noi_dung_kho_khan_vuong text,
    dieu_kien_ap_dung_co_che text,
    ghi_chu text,
    tien_do_thuc_hien_chu_dau_tu_bao_cao_ky_thang_10 text,
    du_an_het_kho_khan_vuong_mac_de_xuat_dua_ra_khoi text
);

CREATE TABLE ioc_stc_bieu.thqh_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    so_du_an_ubnd_tinh_cho_p numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_chu_dau_tu_da_g numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_da_bao_cao_ubnd__luy__260fef numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_da_bao_cao_ubnd__tron_edb447 numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_da_bao_cao_ubnd__tron_f88368 numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_dang_tham_dinh numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_da_tra_lai_bang numeric(28,6),
    tien_do_tham_dinh_chu_tr__so_du_an_chu_dau_tu_chua numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_chu_dau_tu_da_g numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_da_bao_cao_ubnd__luy_k_776318 numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_da_bao_cao_ubnd__trong_1a7c4c numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_da_bao_cao_ubnd__trong_d85f34 numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_dang_tham_dinh numeric(28,6),
    tien_do_tham_dinh_du_an__so_du_an_da_tra_lai_bang text,
    tien_do_tham_dinh_du_an__so_du_an_chu_dau_tu_chua numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    so_du_an_ubnd_cho_phep_l numeric(28,6),
    so_du_an_chu_dau_tu_da_g numeric(28,6),
    so_du_an_so_tai_chinh_da__tong_so numeric(28,6),
    so_du_an_so_tai_chinh_da__so_du_an_ubnd_tinh_da_ph text,
    so_du_an_so_tai_chinh_da__so_du_an_so_tai_chinh_da__tong_so numeric(28,6),
    so_du_an_so_tai_chinh_da__so_du_an_so_tai_chinh_da__tron_48e38b numeric(28,6),
    so_du_an_so_tai_chinh_da numeric(28,6),
    so_du_an_chu_dau_tu_chua numeric(28,6),
    ghi_chu text,
    cot_l text
);

CREATE TABLE ioc_stc_bieu.thqh_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung text,
    ke_hoach_dau_tu_cong_da_2 numeric(28,6),
    bo_sung_dieu_chinh_tong numeric(28,6),
    ke_hoach_dau_tu_cong_sau numeric(28,6),
    von_da_phan_bo numeric(28,6),
    von_chua_phan_bo numeric(28,6),
    nguyen_nhan_chua_phan_bo text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_xa_phuong text,
    ke_hoach_von_nam_da_giao__tong_so numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_von_hdnd_tinh_g__tong_so numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_von_hdnd_tinh_g__von__271d61 numeric(28,6),
    ke_hoach_von_nam_da_giao__trong_do__ke_hoach_von_hdnd_ti_bf079b numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_von_hdnd_tinh_g__von__bf6ab0 numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_von_hdnd_tinh_g__von__bf540e numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_von_hdnd_tinh_g__von__c56e2e numeric(28,6),
    ke_hoach_von_nam_da_giao__ke_hoach_cap_xa_giao_tan numeric(28,6),
    ke_hoach_von_da_phan_bo__tong_so numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_von_hdnd_tinh_g__tong_so numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_von_hdnd_tinh_g__von_x_80c39d numeric(28,6),
    ke_hoach_von_da_phan_bo__trong_do__ke_hoach_von_hdnd_tin_7bdeac numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_von_hdnd_tinh_g__von_t_df52b7 numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_von_hdnd_tinh_g__von_t_e6eebc numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_von_hdnd_tinh_g__von_t_3034af numeric(28,6),
    ke_hoach_von_da_phan_bo__ke_hoach_cap_xa_giao_tan numeric(28,6),
    ty_le_phan_bo_den_thoi_d text,
    ke_hoach_von_con_lai_chu numeric(28,6),
    nguyen_nhan_chua_phan_bo text,
    giai_phap_thuc_hien text
);

CREATE TABLE ioc_stc_bieu.thqh_03_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_xa_phuong text,
    ke_hoach_von_da_giao numeric(28,6),
    so_von_da_giai_ngan_den numeric(28,6),
    ty_le_giai_ngan_den_thoi numeric(28,6),
    ghi_chu text,
    so_km_duong_btxm_da_thuc text
);

CREATE TABLE ioc_stc_bieu.thqh_04 (
    don_vi character varying(255) NOT NULL,
    ma_don_vi character varying(40) NOT NULL,
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_thuc_hien text,
    quy_mo_khoi_luong_chinh text,
    nam_kc_ht text,
    quyet_dinh_phe_duyet_chu text,
    tong_muc_dau_tu__tong_so text,
    tong_muc_dau_tu__trong_do_von_ngan_sach_n text,
    tien_do_trien_khai_thuc__du_an_da_phe_duyet_chu_t text,
    tien_do_trien_khai_thuc__du_an_da_quyet_dinh_dau text,
    tien_do_trien_khai_thuc__du_an_dang_trien_khai_th text,
    tien_do_trien_khai_thuc__du_an_da_hoan_thanh_danh text,
    tien_do_trien_khai_thuc__du_an_da_ban_giao_dua_va text,
    tien_do_trien_khai_thuc__du_an_qua_thoi_han_bo_tr text,
    tien_do_trien_khai_thuc__du_an_dung_thuc_hien_dan text,
    nguyen_nhan_kho_khan_vuo text,
    ghi_chu_giai_phap_de_xua text
);

CREATE TABLE ioc_stc_bieu.thqh_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chu_dau_tu text,
    tong_muc_dau_tu__tong_so numeric(28,6),
    tong_muc_dau_tu__trong_do_von_ngan_sach_n numeric(28,6),
    tien_do_thuc_hien__so_du_an_da_phe_duyet_ch numeric(28,6),
    tien_do_thuc_hien__so_du_an_da_quyet_dinh_d numeric(28,6),
    tien_do_thuc_hien__so_du_an_dang_trien_khai numeric(28,6),
    tien_do_thuc_hien__so_du_an_da_hoan_thanh numeric(28,6),
    tien_do_thuc_hien__so_du_an_da_ban_giao_dua numeric(28,6),
    tien_do_thuc_hien__so_du_an_qua_thoi_han_bo numeric(28,6),
    tien_do_thuc_hien__so_du_an_dung_thuc_hien numeric(28,6),
    nguyen_nhan_kho_khan_vuo text,
    giai_phap_de_xuat_kien_n text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_04_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    chu_dau_tu text,
    tong_muc_dau_tu__tong_so numeric(28,6),
    tong_muc_dau_tu__trong_do_von_ngan_sach_n numeric(28,6),
    tien_do_thuc_hien__so_du_an_da_phe_duyet_ch text,
    tien_do_thuc_hien__so_du_an_da_quyet_dinh_d text,
    tien_do_thuc_hien__so_du_an_dang_trien_khai text,
    tien_do_thuc_hien__so_du_an_da_hoan_thanh text,
    tien_do_thuc_hien__so_du_an_da_ban_giao_dua numeric(28,6),
    tien_do_thuc_hien__so_du_an_qua_thoi_han_bo numeric(28,6),
    tien_do_thuc_hien__so_du_an_dung_thuc_hien numeric(28,6),
    nguyen_nhan_kho_khan_vuo text,
    giai_phap_de_xuat_kien_n text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_xay_dung text,
    chu_dau_tu text,
    tong_muc_dau_tu_trieu_do numeric(28,6),
    tien_do_thuc_hien__dang_tham_dinh_chu_truon numeric(28,6),
    tien_do_thuc_hien__da_phe_duyet_chu_truong numeric(28,6),
    tien_do_thuc_hien__da_phe_duyet_du_an numeric(28,6),
    tien_do_thuc_hien__da_khoi_cong numeric(28,6),
    tinh_hinh_trien_khai_thu text,
    ke_hoach_von_nam_2026_da text,
    giai_ngan_den_ngay_bao_c text,
    nguyen_nhan_kho_khan_vuo text,
    ghi_chu_giai_phap_de_xua text
);

CREATE TABLE ioc_stc_bieu.thqh_06_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    van_ban_giao_nhiem_vu text,
    tong_so numeric(28,6),
    nhiem_vu_da_hoan_thanh__tong_so numeric(28,6),
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han numeric(28,6),
    nhiem_vu_da_hoan_thanh__qua_han numeric(28,6),
    dang_thuc_hien__tong_so numeric(28,6),
    dang_thuc_hien__trong_han numeric(28,6),
    dang_thuc_hien__qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han text,
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han numeric(28,6),
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han text,
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_15 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt numeric(28,6),
    noi_dung_kien_nghi text,
    thoi_han_du_ubnd_tinh_ba text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_bao_cao_ket_qua text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text,
    phong text
);

CREATE TABLE ioc_stc_bieu.thqh_06_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    noi_dung_chi_dao_cua_thu text,
    thoi_han_du_ubnd_tinh_ba text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_hoan_thanh_hoac text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text,
    phong text
);

CREATE TABLE ioc_stc_bieu.thqh_06_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    noi_dung_chi_dao_cua_thu text,
    thoi_han_du_ubnd_tinh_ba text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_bao_cao_ket_qua text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__tong_so numeric(28,6),
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han numeric(28,6),
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text
);

CREATE TABLE ioc_stc_bieu.thqh_06_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri_tra_loi text,
    noi_dung_chi_dao_cua_thu text,
    thoi_han_du_ubnd_tinh_ba text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_bao_cao_ket_qua text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_tra_loi text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text,
    phong_chu_tri text
);

CREATE TABLE ioc_stc_bieu.thqh_06_7 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_chu_tri text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_8 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    co_quan_tra_loi text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han text,
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_06_9 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    noi_dung_kien_nghi text,
    dia_phuong_kien_nghi text,
    yeu_cau text,
    tien_do_thuc_hien_tt_tu text,
    co_quan_don_vi_chu_tri text,
    co_quan_don_vi_phoi_hop text,
    thoi_han_ban_hanh_huong text,
    ket_qua_tien_do_thuc_hie text,
    nhiem_vu_da_hoan_thanh__tong_so text,
    nhiem_vu_da_hoan_thanh__hoan_thanh_dung_han text,
    nhiem_vu_da_hoan_thanh__qua_han text,
    nhiem_vu_dang_thuc_hien__tong_so text,
    nhiem_vu_dang_thuc_hien__trong_han numeric(28,6),
    nhiem_vu_dang_thuc_hien__qua_han text,
    thoi_gian_hoan_thanh text,
    san_pham_minh_chung text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_07_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_du_an text,
    dia_diem_xay_dung text,
    tong_muc_dau_tu_trieu_do__tong_so numeric(28,6),
    tong_muc_dau_tu_trieu_do__trong_do_nstw numeric(28,6),
    tong_so_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_chu_truong numeric(28,6),
    tien_do_thuc_cong_tac_ch__dang_to_chuc_lap_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_cac_so_xd_chuye numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_ubnd_tinh_phe_d numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_du_an_dau_t numeric(28,6),
    cong_tac_trien_khai_du_a text,
    ke_hoach_von_nam_da_giao__tong_so numeric(28,6),
    ke_hoach_von_nam_da_giao__trong_do__ngan_sach_trung_uong numeric(28,6),
    ke_hoach_von_nam_da_giao__trong_do__ngan_sach_tinh numeric(28,6),
    giai_ngan_ke_hoach_von_d numeric(28,6),
    kho_khan_vuong_mac text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_09_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt text,
    chi_tieu_tang_truong_chu text,
    don_vi_tinh text,
    ke_hoach__nghi_quyet_26_nq_tu text,
    ke_hoach__kh_2026_nq_48_nq_hdnd text,
    thuc_hien_nam__thang_01 numeric(28,6),
    thuc_hien_nam__thang_02 numeric(28,6),
    thuc_hien_nam__thang_03 numeric(28,6),
    thuc_hien_nam__quy_i text,
    thuc_hien_nam__thang_4 numeric(28,6),
    thuc_hien_nam__thang_5 numeric(28,6),
    thuc_hien_nam__thang_6 numeric(28,6),
    thuc_hien_nam__quy_ii numeric(28,6),
    thuc_hien_nam__thuc_hien_6_thang numeric(28,6),
    thuc_hien_nam__thang_7 numeric(28,6),
    thuc_hien_nam__thang_8 numeric(28,6),
    thuc_hien_nam__uoc_thang numeric(28,6),
    thuc_hien_nam__quy_iii numeric(28,6),
    thuc_hien_nam__luy_ke numeric(28,6),
    so_sanh__th_kh_nq_48 text,
    so_sanh__cung_ky_nam_truoc numeric(28,6),
    so_sanh__so_voi_kich_ban_luy_ke text,
    co_quan_don_vi_chiu_trac text,
    ghi_chu text,
    thuc_hien_nam__thang_9 numeric(28,6),
    thuc_hien_nam__thuc_hien_9_thang numeric(28,6),
    thuc_hien_nam__thang_11 numeric(28,6),
    thuc_hien_nam__thang_12 numeric(28,6),
    thuc_hien_nam__quy_iv numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.thqh_09_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    xa_phuong text,
    chi_tieu_ve_kinh_te__1_0__toc_do_tang_tong_gia_tri__ke_h_57db8d numeric(28,6),
    chi_tieu_ve_kinh_te__1__toc_do_tang_tong_gia_tri__ke_hoa_750614 text,
    chi_tieu_ve_kinh_te__1__toc_do_tang_tong_gia_tri__ke_hoa_5fa029 text,
    chi_tieu_ve_kinh_te__2_0__thu_nhap_binh_quan_dau_n__ke_h_eb4d4e numeric(28,6),
    chi_tieu_ve_kinh_te__2__thu_nhap_binh_quan_dau_n__ke_hoa_5352e2 text,
    chi_tieu_ve_van_hoa_xa_h__3_0__ty_le_lao_dong_qua_dao_t__5bc97d numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__3_0__ty_le_lao_dong_qua_dao_t__e97285 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__3_0__ty_le_lao_dong_qua_dao_t__29c8d2 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__3_0__ty_le_lao_dong_qua_dao_t__78bd82 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__4_0__ty_le_truong_hoc_cac_cap__588a42 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__4_0__ty_le_truong_hoc_cac_cap__8f0a87 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__5_0__ty_le_ho_ngheo_giam_nam___dab215 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__5__ty_le_ho_ngheo_giam_nam__thuc_hien text,
    chi_tieu_ve_van_hoa_xa_h__6_0__ty_le_nguoi_dan_tham_gia__2e02dc text,
    chi_tieu_ve_van_hoa_xa_h__6_0__ty_le_nguoi_dan_tham_gia__a600ad numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__7_0__ty_le_ho_gia_dinh_thon_t__82fef9 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__7_0__ty_le_ho_gia_dinh_thon_t__fa07a1 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__7_0__ty_le_ho_gia_dinh_thon_t__5b36c7 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__7_0__ty_le_ho_gia_dinh_thon_t__ed1f11 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__8_0__ty_le_dan_so_duoc_su_dun__622526 numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__8_0__ty_le_dan_so_duoc_su_dun__9cc04b numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__9_0__xa_dat_chuan_nong_thon_m__4ef30f numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__9__xa_dat_chuan_nong_thon_m__t_5b86ae text,
    chi_tieu_ve_van_hoa_xa_h__10_0__chi_so_hanh_phuc_cua_ngu_c736dc numeric(28,6),
    chi_tieu_ve_van_hoa_xa_h__10_0__chi_so_hanh_phuc_cua_ngu_0d767e numeric(28,6),
    chi_tieu_moi_truong__11_0__ty_le_che_phu_rung__kh_ca_nam numeric(28,6),
    chi_tieu_moi_truong__11_0__ty_le_che_phu_rung__thuc_hien numeric(28,6),
    chi_tieu_moi_truong__12_0__ty_le_chat_thai_ran_sinh__ty__857b0b numeric(28,6),
    chi_tieu_moi_truong__12_0__ty_le_chat_thai_ran_sinh__ty__f79992 numeric(28,6),
    chi_tieu_moi_truong__12_0__ty_le_chat_thai_ran_sinh__ty__6c5e6c numeric(28,6),
    chi_tieu_moi_truong__12_0__ty_le_chat_thai_ran_sinh__ty__f63e46 numeric(28,6),
    chi_tieu_khac__13_0__ty_le_su_dung_dich_vu_co__kh_ca_nam numeric(28,6),
    chi_tieu_khac__13_0__ty_le_su_dung_dich_vu_co__thuc_hien numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_10_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    don_vi_dia_phuong_de_xua text,
    so_van_ban_de_xuat text,
    ten_van_van_ban text,
    so_du_an_tiep_nhan__tong_so numeric(28,6),
    so_du_an_tiep_nhan__so_du_an_du_ky_truoc_chu numeric(28,6),
    so_du_an_tiep_nhan__so_du_an_tiep_nhan_ky_na numeric(28,6),
    ket_qua_xu_ly_cac_du_an__tong_so numeric(28,6),
    ket_qua_xu_ly_cac_du_an__so_du_an_dang_ra_soat_th numeric(28,6),
    ket_qua_xu_ly_cac_du_an__so_du_an_da_hoan_thanh numeric(28,6),
    ket_qua_xu_ly_cac_du_an__so_du_an_khong_du_dieu_k numeric(28,6),
    ket_qua_xu_ly_cac_du_an__so_du_an_chuyen_sang_ky numeric(28,6),
    ket_qua_thuc_hien text,
    kho_khan_vuong_mac text
);

CREATE TABLE ioc_stc_bieu.thqh_11_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_xay_dung text,
    thoi_gian_kc_ht text,
    tong_muc_dau_tu_trieu_do__tong_so numeric(28,6),
    tong_muc_dau_tu_trieu_do__trong_do_ngan_sach_tinh numeric(28,6),
    tong_so_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_chu_truong numeric(28,6),
    tien_do_thuc_cong_tac_ch__dang_to_chuc_lap_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_cac_so_chuyen_n numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_ubnd_tinh_phe_d numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_du_an_dau_t numeric(28,6),
    cong_tac_trien_khai_du_a text,
    ke_hoach_von_nam_da_giao numeric(28,6),
    giai_ngan_ke_hoach_von_d numeric(28,6),
    kho_khan_vuong_mac text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.thqh_11_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_du_an text,
    dia_diem_xay_dung text,
    thoi_gian_kc_ht text,
    tong_muc_dau_tu_trieu_do__tong_so numeric(28,6),
    tong_muc_dau_tu_trieu_do__trong_do_ngan_sach_tinh numeric(28,6),
    tong_so_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_chu_truong numeric(28,6),
    tien_do_thuc_cong_tac_ch__dang_to_chuc_lap_du_an numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_cac_so_chuyen_n numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_trinh_ubnd_tinh_phe_d numeric(28,6),
    tien_do_thuc_cong_tac_ch__da_phe_duyet_du_an_dau_t numeric(28,6),
    cong_tac_trien_khai_du_a text,
    ke_hoach_von_nam_da_giao numeric(28,6),
    giai_ngan_ke_hoach_von_d numeric(28,6),
    kho_khan_vuong_mac text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tsc_bien_dong (
    _id character varying(24) NOT NULL,
    parent_ma_tai_san character varying(64) NOT NULL,
    stt integer,
    ngay_bien_dong timestamp with time zone,
    loai_bien_dong character varying(64),
    ly_do text,
    so_chung_tu text,
    gia_tri numeric(28,6),
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.tsc_hao_mon_khau_hao (
    _id character varying(24) NOT NULL,
    parent_ma_tai_san character varying(64) NOT NULL,
    stt integer,
    nam_hao_mon integer,
    nam_khau_hao integer,
    thang_khau_hao integer,
    muc_trong_ky numeric(28,6),
    luy_ke_cuoi_ky numeric(28,6),
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.tsc_kiem_ke (
    _id character varying(24) NOT NULL,
    parent_ma_tai_san character varying(64) NOT NULL,
    stt integer,
    ky_kiem_ke timestamp with time zone,
    so_chung_tu text,
    so_luong_so_sach numeric(28,6),
    so_luong_thuc_te numeric(28,6),
    chenh_lech_so_luong numeric(28,6),
    gia_tri_con_lai numeric(28,6),
    ket_luan text,
    trang_thai text,
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.tsc_nap_log (
    id bigint NOT NULL,
    bang character varying(32) NOT NULL,
    bat_dau timestamp with time zone NOT NULL,
    ket_thuc timestamp with time zone,
    tong_api bigint,
    da_nap bigint,
    trang_thai character varying(16) DEFAULT 'dang_chay'::character varying NOT NULL,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.tsc_tai_san (
    _id character varying(24) NOT NULL,
    ma_tai_san character varying(64) NOT NULL,
    thong_tin_chung_ma_tai_san_don_vi text,
    thong_tin_chung_ten_tai_san text,
    thong_tin_chung_ma_loai_tai_san bigint,
    thong_tin_chung_ten_loai_tai_san text,
    thong_tin_chung_ma_nhom_tai_san text,
    thong_tin_chung_ten_nhom_tai_san text,
    thong_tin_chung_ma_don_vi bigint,
    thong_tin_chung_ten_don_vi text,
    thong_tin_chung_ma_dvqhns bigint,
    thong_tin_chung_ma_dia_diem text,
    thong_tin_chung_ten_dia_diem text,
    thong_tin_chung_nguoi_quan_ly text,
    thong_tin_chung_nguon_hinh_thanh text,
    thong_tin_chung_don_vi_tinh text,
    thong_tin_chung_so_luong numeric(28,6),
    thong_tin_chung_trang_thai_id integer,
    thong_tin_chung_ngay_ghi_tang timestamp with time zone,
    thong_tin_chung_ngay_tao timestamp with time zone,
    thong_tin_chung_ngay_cap_nhat timestamp with time zone,
    gia_tri_nguyen_gia numeric(28,6),
    gia_tri_gia_tri_con_lai numeric(28,6),
    gia_tri_gia_tri_hao_mon_luy_ke numeric(28,6),
    gia_tri_gia_tri_khau_hao_luy_ke numeric(28,6),
    gia_tri_ty_le_hao_mon numeric(18,8),
    gia_tri_thoi_gian_su_dung numeric(18,4),
    gia_tri_don_vi_tien_te character varying(16),
    dat_nha_cong_trinh_dia_chi text,
    dat_nha_cong_trinh_muc_dich_su_dung text,
    dat_nha_cong_trinh_dien_tich numeric(28,6),
    dat_nha_cong_trinh_tong_dien_tich_san numeric(28,6),
    dat_nha_cong_trinh_gia_tri_quyen_su_dung_dat numeric(28,6),
    dat_nha_cong_trinh_nam_xay_dung integer,
    dat_nha_cong_trinh_so_tang integer,
    dat_nha_cong_trinh_the_tich numeric(28,6),
    dat_nha_cong_trinh_chieu_dai numeric(28,6),
    giay_to_phap_ly jsonb,
    tai_san_ha_tang jsonb,
    nap_luc timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE ioc_stc_bieu.vp_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    co_quan_don_vi text,
    so_van_ban_duoc_giao_chu__nq_hdnd numeric(28,6),
    so_van_ban_duoc_giao_chu__qd_ubnd numeric(28,6),
    tong_so_van_ban_da_trinh__nq_hdnd numeric(28,6),
    tong_so_van_ban_da_trinh__qd_ubnd numeric(28,6),
    so_van_ban_da_co_quyet_d__nq_hdnd numeric(28,6),
    so_van_ban_da_co_quyet_d__qd_ubnd numeric(28,6),
    van_ban_da_trinh__trong_do__so_van_ban_da_trinh_chua__ng_c87ae4 numeric(28,6),
    van_ban_da_trinh__trong_do__so_van_ban_da_trinh_chua__qu_98703e numeric(28,6),
    so_van_ban_dang_xay_dung__nq_hdnd numeric(28,6),
    so_van_ban_dang_xay_dung__qd_ubnd numeric(28,6),
    so_van_ban_chua_xay_dung__nghi_quyet_hdnd numeric(28,6),
    so_van_ban_chua_xay_dung__quyet_dinh_ubnd numeric(28,6),
    so_van_ban_cham_muon__nghi_quyet_hdnd numeric(28,6),
    so_van_ban_cham_muon__quyet_dinh_ubnd numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_7 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_8 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_01_9 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    dien_giai text,
    noi_dung_van_ban_duoc_gi text,
    thoi_gian_co_hieu_luc text,
    tien_do_thuc_hien__thoi_gian_trinh text,
    tien_do_thuc_hien__thoi_gian_ban_hanh text,
    tien_do_thuc_hien__ket_qua_thuc_hien text,
    ly_do_chua_thuc_hien__chu_quan text,
    ly_do_chua_thuc_hien__khach_quan text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    don_vi text,
    so_nhiem_vu_chua_thuc_hi numeric(28,6),
    so_nhiem_vu_duoc_giao_tr numeric(28,6),
    so_nhiem_vu_da_hoan_than__trong_han numeric(28,6),
    so_nhiem_vu_da_hoan_than__qua_han numeric(28,6),
    so_nhiem_vu_dang_trien_k__trong_han numeric(28,6),
    so_nhiem_vu_dang_trien_k__qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    nhiem_vu_phong_chu_tri_t text,
    so_nhiem_vu_duoc_giao__so_nhiem_vu text,
    so_nhiem_vu_duoc_giao__ngay_den_han text,
    qua_han_ngay numeric(28,6),
    so_nhiem_vu_chua_hoan_th__trong_han text,
    so_nhiem_vu_chua_hoan_th__qua_han text,
    nguyen_nhan_chua_hoan_th text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_03_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_quan_don_vi_dia_phuon text,
    tong_so_van_ban_chua_gia numeric(28,6),
    tong_so_van_ban_tiep_nha numeric(28,6),
    so_van_ban_da_giai_quyet numeric(28,6),
    so_van_ban_chua_giai_quy numeric(28,6),
    so_van_ban_tra_lai_do_kh numeric(28,6),
    so_van_ban_khong_du_dieu numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_03_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_don_vi_xa_phuong text,
    van_ban_de_nghi_cua_don__noi_dung_de_nghi_bo_sung text,
    van_ban_de_nghi_cua_don__so_ngay_van_ban text,
    van_ban_de_nghi_cua_don__ngay_so_tai_chinh_nhan_v text,
    van_ban_de_nghi_cua_don__so_tien_de_nghi_trieu_do text,
    nguoi_xu_ly text,
    lanh_dao_phu_trach text,
    y_kien_cua_so_tai_chinh__du_co_so_giai_quyet__da_giai_qu_33fd6d text,
    y_kien_cua_so_tai_chinh__du_co_so_giai_quyet__dang_giai__d1ba2d text,
    y_kien_cua_so_tai_chinh__chua_du_co_so_giai_quyet text,
    y_kien_cua_so_tai_chinh__khong_du_co_so_giai_quye text,
    chi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_04_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    ten_thu_tuc_hanh_chinh text,
    so_luong_ho_so_tiep_nhan__tong_so numeric(28,6),
    so_luong_ho_so_tiep_nhan__trong_ky__truc_tuyen numeric(28,6),
    so_luong_ho_so_tiep_nhan__trong_ky__qua_dich_vu_buu_chinh_tr numeric(28,6),
    so_luong_ho_so_tiep_nhan__tu_ky_truoc numeric(28,6),
    so_luong_ho_so_da_giai_q__tong_so numeric(28,6),
    so_luong_ho_so_da_giai_q__truoc_han numeric(28,6),
    so_luong_ho_so_da_giai_q__dung_han numeric(28,6),
    so_luong_ho_so_da_giai_q__qua_han numeric(28,6),
    so_luong_ho_so_dang_giai__tong_so numeric(28,6),
    so_luong_ho_so_dang_giai__dung_han numeric(28,6),
    so_luong_ho_so_dang_giai__qua_han numeric(28,6)
);

CREATE TABLE ioc_stc_bieu.vp_05_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    don_vi text,
    tong_cac_nhiem_vu numeric(28,6),
    so_nhiem_vu_tu_ky_truoc numeric(28,6),
    trong_do__so_nhiem_vu_duoc_giao_tr numeric(28,6),
    hoan_thanh__tong_so numeric(28,6),
    hoan_thanh__trong_han numeric(28,6),
    hoan_thanh__qua_han numeric(28,6),
    dang_thuc_hien__tong_so numeric(28,6),
    dang_thuc_hien__trong_han numeric(28,6),
    dang_thuc_hien__qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_05_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    nhiem_vu text,
    van_ban_chi_dao text,
    ngay_den_han text,
    thoi_gian_con_lai numeric(28,6),
    so_nhiem_vu_dang_thuc_hi__trong_han numeric(28,6),
    so_nhiem_vu_dang_thuc_hi__qua_han numeric(28,6),
    ket_qua_tien_do_thuc_hie text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_05_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    nhiem_vu text,
    van_ban_chi_dao text,
    ngay_den_han text,
    so_nhiem_da_hoan_thanh__trong_han numeric(28,6),
    so_nhiem_da_hoan_thanh__qua_han numeric(28,6),
    ket_qua_ghi_ro_van_ban text,
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_06_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_cong_viec text,
    tong_so_nhiem_vu numeric(28,6),
    van_ban_de_nghi_yeu_cau__so_ky_hieu_ngay_thang_na text,
    van_ban_de_nghi_yeu_cau__thoi_gian_tiep_nhan_van text,
    van_ban_de_nghi_yeu_cau__thoi_gian_yeu_cau_hoan_t text,
    phan_cong_thuc_hien__lanh_dao_so_phong_chu_tr text,
    phan_cong_thuc_hien__chuyen_vien_thuc_hien text,
    ket_qua_thuc_hien text,
    truoc_han numeric(28,6),
    dung_han numeric(28,6),
    qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_06_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_cong_viec text,
    tong_so_nhiem_vu numeric(28,6),
    van_ban_de_nghi_yeu_cau__so_ky_hieu_ngay_thang_na text,
    van_ban_de_nghi_yeu_cau__thoi_gian_tiep_nhan_van text,
    van_ban_de_nghi_yeu_cau__thoi_gian_yeu_cau_hoan_t text,
    phan_cong_thuc_hien__lanh_dao_so_phong_chu_tr text,
    phan_cong_thuc_hien__chuyen_vien_thuc_hien text,
    ket_qua_thuc_hien text,
    truoc_han numeric(28,6),
    dung_han numeric(28,6),
    qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_06_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_cong_viec text,
    tong_so_nhiem_vu numeric(28,6),
    van_ban_de_nghi_yeu_cau__so_ky_hieu_ngay_thang_na text,
    van_ban_de_nghi_yeu_cau__thoi_gian_tiep_nhan_van text,
    van_ban_de_nghi_yeu_cau__thoi_gian_yeu_cau_hoan_t text,
    phan_cong_thuc_hien__lanh_dao_so_phong_chu_tr text,
    phan_cong_thuc_hien__chuyen_vien_thuc_hien text,
    ket_qua_thuc_hien text,
    truoc_han numeric(28,6),
    dung_han numeric(28,6),
    qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_06_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_cong_viec text,
    tong_so_nhiem_vu numeric(28,6),
    van_ban_de_nghi_yeu_cau__so_ky_hieu_ngay_thang_na text,
    van_ban_de_nghi_yeu_cau__thoi_gian_tiep_nhan_van text,
    van_ban_de_nghi_yeu_cau__thoi_gian_yeu_cau_hoan_t text,
    phan_cong_thuc_hien__lanh_dao_so_phong_chu_tr text,
    phan_cong_thuc_hien__chuyen_vien_thuc_hien text,
    ket_qua_thuc_hien text,
    truoc_han numeric(28,6),
    dung_han numeric(28,6),
    qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_06_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    noi_dung_cong_viec text,
    tong_so_nhiem_vu numeric(28,6),
    van_ban_de_nghi_yeu_cau__so_ky_hieu_ngay_thang_na text,
    van_ban_de_nghi_yeu_cau__thoi_gian_tiep_nhan_van text,
    van_ban_de_nghi_yeu_cau__thoi_gian_yeu_cau_hoan_t text,
    phan_cong_thuc_hien__lanh_dao_so_phong_chu_tr text,
    phan_cong_thuc_hien__chuyen_vien_thuc_hien text,
    ket_qua_thuc_hien text,
    truoc_han numeric(28,6),
    dung_han numeric(28,6),
    qua_han numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_stc_bieu.vp_07_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    van_ban_giao_nhiem_vu text,
    ngay_giao text,
    thoi_han text,
    ngay_hoan_thanh text,
    tien_do text,
    tai_lieu_kiem_chung text,
    ghi_chu text
);


-- ============================================================
-- SCHEMA: ioc_syt_bieu  (5 tables)
-- ============================================================

CREATE TABLE ioc_syt_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_syt_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_syt_bieu.yt_01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_so_kham_benh_chua_ben text,
    ma_cskcb numeric(28,6),
    luot_kham_chua_benh__tong_luot_kcb numeric(28,6),
    luot_kham_chua_benh__ngoai_tru numeric(28,6),
    luot_kham_chua_benh__noi_tru numeric(28,6),
    ngay_dieu_tri_noi_tru numeric(28,6),
    don_thuoc_dien_tu numeric(28,6),
    luot_kham_suc_khoe numeric(28,6)
);

CREATE TABLE ioc_syt_bieu.yt_02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    nhom_benh text,
    tong_so_luot numeric(28,6),
    chia_theo_khu_vuc__bat_xat numeric(28,6),
    chia_theo_khu_vuc__yen_binh numeric(28,6),
    chia_theo_khu_vuc__lao_cai_cam_duong numeric(28,6),
    chia_theo_khu_vuc__si_ma_cai numeric(28,6),
    chia_theo_khu_vuc__co_so_khac numeric(28,6)
);

CREATE TABLE ioc_syt_bieu.yt_03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt text,
    co_so_kham_benh_chua_ben text,
    loai_co_so text,
    nhan_luc__bac_si numeric(28,6),
    nhan_luc__dieu_duong numeric(28,6),
    giuong_ke_hoach numeric(28,6),
    thiet_bi__thiet_bi_y_te numeric(28,6),
    thiet_bi__thiet_bi_hong_ngung numeric(28,6),
    thiet_bi__ty_le_hong numeric(28,6)
);


-- ============================================================
-- SCHEMA: ioc_ttcntt_bieu  (32 tables)
-- ============================================================

CREATE TABLE ioc_ttcntt_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(16),
    loai_ky character varying(16),
    ma_chi_so character varying(32)
);

CREATE TABLE ioc_ttcntt_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    nhan text,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_don_vi text,
    thoi_gian_thuc_hien text,
    noi_dung_ho_tro text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_lop text,
    ten_hoc_vien text,
    don_vi_cong_tac text,
    thoi_gian_tap_huan text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_lop text,
    ten_hoc_vien text,
    dia_chi text,
    thoi_gian_tap_huan text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_lop text,
    ten_hoc_vien text,
    dia_chi text,
    thoi_gian_tap_huan text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_khoa_thi text,
    ten_hoc_vien text,
    ngay_sinh text,
    don_vi_cong_tac text,
    thoi_gian_tap_huan text,
    ngay_cap_chung_chi text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.dt_02_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_lop text,
    ten_hoc_vien text,
    don_vi_cong_tac_dia_chi text,
    thoi_gian_tap_huan text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_he_thong text,
    tinh_trang_hoat_dong text,
    ket_qua_giam_sat text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_he_thong text,
    tinh_trang_hoat_dong text,
    ket_qua_giam_sat text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_he_thong text,
    tinh_trang_hoat_dong text,
    ket_qua_giam_sat text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_he_thong text,
    tinh_trang_hoat_dong text,
    ket_qua_giam_sat text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_5 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    thoi_diem_tan_cong text,
    so_luot_tan_cong text,
    ip text,
    quoc_gia text,
    loai_tan_cong text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_6 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_don_vi text,
    ten_don_vi text,
    ma_trung_tam text,
    trang_thai text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_7 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    co_quan_don_vi_gui text,
    so_van_ban_gui text,
    so_file_dinh_kem text,
    trang_thai_xu_ly_goi_tin text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_8 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    co_quan_don_vi_nhan text,
    so_van_ban_nhan text,
    so_file_dinh_kem text,
    trang_thai_xu_ly_goi_tin text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.gs_02_9 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_ket_noi text,
    ten_ket_noi text,
    loai_ket_noi text,
    don_vi_ket_noi text,
    dich_vu_api text,
    phuong_thuc text,
    giao_thuc text,
    cong text,
    trang_thai text,
    ngay_thiet_lap text,
    bang_thong text,
    request_ngay text,
    don_vi_quan_ly text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.hc_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.hc_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.hc_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ho_va_ten text,
    chuc_vu text,
    so_cccd text,
    so_dien_thoai text,
    ngach_cb_cc_vc_nld text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.hc_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ho_va_ten text,
    chuc_vu text,
    so_cccd text,
    trinh_do_dao_tao_cao_nhat text,
    don_vi_dao_tao text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ht_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ht_01_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ht_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_01_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_01_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ma_chi_so character varying(32),
    nhom character varying(255),
    ten_chi_so text,
    don_vi_tinh character varying(64),
    gia_tri numeric(28,6),
    ghi_chu text,
    nguon character varying(16) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_02_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_csdl_dich_vu text,
    khoi_luong_thiet_bi_he_thong text,
    tinh_trang_hoat_dong text,
    thoi_gian_xay_ra_su_co text,
    thoi_gian_hoan_thanh_khac_phuc text,
    noi_dung_su_co text,
    nguyen_nhan_su_co text,
    phuong_an_khac_phuc text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_02_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_csdl_dich_vu text,
    khoi_luong_thiet_bi_he_thong text,
    tinh_trang_hoat_dong text,
    thoi_gian_xay_ra_su_co text,
    thoi_gian_hoan_thanh_khac_phuc text,
    noi_dung_su_co text,
    nguyen_nhan_su_co text,
    phuong_an_khac_phuc text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_02_3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ten_csdl_dich_vu text,
    khoi_luong_thiet_bi_he_thong text,
    tinh_trang_hoat_dong text,
    thoi_gian_xay_ra_su_co text,
    thoi_gian_hoan_thanh_khac_phuc text,
    noi_dung_su_co text,
    nguyen_nhan_su_co text,
    phuong_an_khac_phuc text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE ioc_ttcntt_bieu.ud_02_4 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    ho_va_ten text,
    so_cccd text,
    so_dien_thoai text,
    don_vi_cong_tac text,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp(6) without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);


-- ============================================================
-- SCHEMA: ioc_xatranyen_bieu  (95 tables)
-- ============================================================

CREATE TABLE ioc_xatranyen_bieu._bieu (
    bang character varying(64) NOT NULL,
    ma_bieu character varying(40) NOT NULL,
    ten text,
    phong character varying(40),
    loai_ky character varying(16),
    ky_goc character varying(16),
    loai_ky_cho_phep character varying(64)
);

CREATE TABLE ioc_xatranyen_bieu._cot (
    bang character varying(64) NOT NULL,
    cot character varying(64) NOT NULL,
    key_goc character varying(512) NOT NULL,
    nhan text,
    kieu character varying(16) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE ioc_xatranyen_bieu.b01a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_2 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_3 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_4 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_5 numeric(28,6),
    so_dt_vbqppl_so_tthc_tai_dt_vbqppl_da_duoc_tham_6 numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_tong_so_7 numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_chia_theo_ten numeric(28,6),
    so_vbqppl_da_duoc_ban_hanh_van_ban_chia_theo_ten_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b01tcd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_cong_tong_so_luot_tiep_1 numeric(28,6),
    tong_cong_tong_so_nguoi_duoc_tiep_2 numeric(28,6),
    tong_cong_tong_so_vu_viec_3 numeric(28,6),
    tong_cong_tong_so_doan_dong_nguoi_4 numeric(28,6),
    tiep_thuong_xuyen_so_luot_tiep_5 numeric(28,6),
    tiep_thuong_xuyen_so_nguoi_duoc_tiep_6 numeric(28,6),
    tiep_thuong_xuyen_so_vu_viec_7 numeric(28,6),
    tiep_thuong_xuyen_trong_do_doan_dong_nguoi_so_do numeric(28,6),
    tiep_thuong_xuyen_trong_do_doan_dong_nguoi_so_ng numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_2 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_3 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_4 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_5 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_thu_truo_6 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_2 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_3 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_4 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_5 numeric(28,6),
    tiep_dinh_ky_va_dot_xuat_cua_thu_truong_uy_quyen_6 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b02xld (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_don_1 numeric(28,6),
    so_don_da_xu_ly_2 numeric(28,6),
    so_don_du_dieu_kien_xu_ly_3 numeric(28,6),
    so_don_thuoc_tham_quyen_4 numeric(28,6),
    so_vu_viec_thuoc_tham_quyen_5 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_tong_so_don_6 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_2 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_3 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_4 numeric(28,6),
    so_don_thuoc_tham_quyen_khieu_nai_phan_loai_theo_5 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_tong_so_don_12 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_th numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_th_2 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_2 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_3 numeric(28,6),
    so_don_thuoc_tham_quyen_to_cao_phan_loai_theo_li_4 numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_tong numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan_2 numeric(28,6),
    so_don_thuoc_tham_quyen_kien_nghi_phan_anh_phan_3 numeric(28,6),
    so_don_khong_thuoc_tham_quyen_tong_so_don_23 numeric(28,6),
    so_don_khong_thuoc_tham_quyen_phan_loai_theo_ket numeric(28,6),
    so_don_khong_thuoc_tham_quyen_phan_loai_theo_ket_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b03 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_tong_san_luong_luong_thuc_co_hat_2026 numeric(28,6),
    tong_san_luong_luong_thuc_co_hat numeric(28,6),
    cay_lua_sl_lua numeric(28,6),
    cay_lua_lua_dong_xuan_dt numeric(28,6),
    cay_lua_lua_dong_xuan_ns numeric(28,6),
    cay_lua_lua_dong_xuan_sl numeric(28,6),
    cay_lua_lua_mua_dt_gieo_cay numeric(28,6),
    cay_lua_lua_mua_dt_thu_hoach numeric(28,6),
    cay_lua_lua_mua_ns numeric(28,6),
    cay_lua_lua_mua_sl numeric(28,6),
    cay_ngo_sl_ngo numeric(28,6),
    cay_ngo_vu_dong_2025_dt numeric(28,6),
    cay_ngo_vu_dong_2025_ns numeric(28,6),
    cay_ngo_vu_dong_2025_sl numeric(28,6),
    cay_ngo_vu_xuan_dt numeric(28,6),
    cay_ngo_vu_xuan_ns numeric(28,6),
    cay_ngo_vu_xuan_sl numeric(28,6),
    cay_ngo_vu_mua_dt_gieo_trong numeric(28,6),
    cay_ngo_vu_mua_dt_thu_hoach numeric(28,6),
    cay_ngo_vu_mua_ns numeric(28,6),
    cay_ngo_vu_mua_sl numeric(28,6),
    san_luong_ltch_so_voi_ke_hoach numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b03a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_van_ban_quy_pham_phap_luat_vbqppl_phai_duoc_r numeric(28,6),
    so_van_ban_quy_pham_phap_luat_vbqppl_phai_duoc_r_2 numeric(28,6),
    ket_qua_xu_ly_vbqppl_sau_ra_soat_trong_ky_bao_ca numeric(28,6),
    ket_qua_xu_ly_vbqppl_sau_ra_soat_trong_ky_bao_ca_2 numeric(28,6),
    ket_qua_xu_ly_vbqppl_chua_xu_ly_xong_cua_cac_ky numeric(28,6),
    ket_qua_xu_ly_vbqppl_chua_xu_ly_xong_cua_cac_ky_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b04a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tuyen_truyen_vien_phap_luat_cap_xa_nguoi_tong numeric(28,6),
    so_tuyen_truyen_vien_phap_luat_cap_xa_nguoi_tron numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_pbgdpl_truc_tiep_truc_t_4 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_thi_tim_hieu_phap_luat numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_thi_tim_hieu_phap_luat_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc_2 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_tai_lieu_pbgdpl_duoc_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v text,
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_2 text,
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_3 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_so_chinh_sach_du_thao_v_4 numeric(28,6),
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_2 text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_3 text,
    ket_qua_hoat_dong_pbgdpl_kinh_phi_danh_cho_cong_4 text
);

CREATE TABLE ioc_xatranyen_bieu.b04gqtc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_don_to_cao_thuoc_tham_quyen_1 numeric(28,6),
    tong_so_vu_viec_2 numeric(28,6),
    phan_tich_ket_qua_dang_xem_xet_dieu_kien_thu_ly numeric(28,6),
    phan_tich_ket_qua_da_thu_ly_giai_quyet_4 numeric(28,6),
    phan_tich_ket_qua_khong_thu_ly_5 numeric(28,6),
    phan_tich_ket_qua_rut_don_dinh_chi_giai_quyet_6 numeric(28,6),
    tong_so_ket_luan_ban_hanh_trong_ky_7 numeric(28,6),
    to_cao_lan_dau_to_cao_dung_8 numeric(28,6),
    to_cao_lan_dau_to_cao_sai_9 numeric(28,6),
    to_cao_lan_dau_to_cao_co_dung_co_sai_10 numeric(28,6),
    to_cao_tiep_to_cao_tiep_dung_11 numeric(28,6),
    to_cao_tiep_to_cao_tiep_sai_12 numeric(28,6),
    to_cao_tiep_to_cao_tiep_co_dung_co_sai_13 numeric(28,6),
    kien_nghi_thu_hoi_cho_nha_nuoc_tien_trd_14 numeric(28,6),
    kien_nghi_thu_hoi_cho_nha_nuoc_dat_m2_15 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_tien_trd_16 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_dat_m2_17 numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_so_to_chuc_duoc_tra numeric(28,6),
    tra_lai_cho_to_chuc_ca_nhan_so_ca_nhan_duoc_tra numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_to_chuc_20 numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_ca_nhan_21 numeric(28,6),
    kien_nghi_xu_ly_hanh_chinh_trong_do_can_bo_cong numeric(28,6),
    chuyen_co_quan_dieu_tra_so_vu_23 numeric(28,6),
    chuyen_co_quan_dieu_tra_so_doi_tuong_24 numeric(28,6),
    chuyen_co_quan_dieu_tra_trong_do_can_bo_cong_chu numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b05b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt_a numeric(28,6),
    b text,
    so_to_hoa_giai_va_hoa_giai_vien_so_to_hoa_giai_t numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_2 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_3 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_4 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_5 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_6 numeric(28,6),
    so_to_hoa_giai_va_hoa_giai_vien_hoa_giai_vien_ng_7 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_2 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_3 numeric(28,6),
    so_vu_viec_tiep_nhan_hoa_giai_bao_gom_so_vu_chua_4 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_tha numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_2 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_3 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_hoa_giai_kho_4 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_ty_le_hoa_giai_thanh_18 numeric(28,6),
    ket_qua_hoa_giai_vu_viec_so_vu_viec_chua_giai_qu numeric(28,6),
    kinh_phi_ho_tro_cho_to_hoa_giai_hoa_giai_vien_do numeric(28,6),
    kinh_phi_ho_tro_cho_to_hoa_giai_hoa_giai_vien_do_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b06a_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_khai_sinh_truong_hop_tong_so_1 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_trong_do_nu_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_nguoi_nuoc_ngoai_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_cong_dan_viet_nam_din_3 numeric(28,6),
    dang_ky_ket_hon_tong_so_cap_7 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_la_cong_dan_vie numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_la_cong_dan_vie_2 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_2 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_3 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_4 numeric(28,6),
    dang_ky_ket_hon_so_nguoi_ket_hon_chia_theo_quoc_5 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b06a_ii (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_tong_so numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_2 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_3 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_4 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_5 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_6 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_7 text,
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_8 text,
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_9 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_moi_chia_th_10 numeric(28,6),
    dang_ky_khai_sinh_truong_hop_dang_ky_lai_12 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_tong_so_1 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo text,
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo_2 text,
    dang_ky_khai_tu_truong_hop_dang_ky_moi_chia_theo_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do_2 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_moi_trong_do_3 numeric(28,6),
    dang_ky_khai_tu_truong_hop_dang_ky_lai_20 numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_moi_tong_so_cap_21 numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_moi_trong_do_ket_hon numeric(28,6),
    dang_ky_ket_hon_cap_dang_ky_lai_23 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b06c_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_nhan_cha_me_con_2 numeric(28,6),
    thay_doi_ho_tich_3 numeric(28,6),
    cai_chinh_ho_tich_4 numeric(28,6),
    bo_sung_thong_tin_ho_tich_5 numeric(28,6),
    xac_dinh_lai_dan_toc_6 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_2 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_3 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_4 numeric(28,6),
    ghi_vao_so_viec_ho_tich_da_duoc_giai_quyet_tai_c_5 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b06c_ii (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_giam_sat_viec_giam_ho_2 numeric(28,6),
    dang_ky_nhan_cha_me_con_3 numeric(28,6),
    thay_doi_ho_tich_4 numeric(28,6),
    cai_chinh_ho_tich_5 numeric(28,6),
    bo_sung_thong_tin_ho_tich_6 numeric(28,6),
    ghi_vao_so_cac_thay_doi_ho_tich_khac_7 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_ket_hon numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_ket_hon_2 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b08a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tong_so_1 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_2 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_3 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_4 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_5 numeric(28,6),
    chia_theo_do_tuoi_cua_tre_em_duoc_nhan_lam_con_n_6 numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n_2 numeric(28,6),
    chia_theo_noi_cu_tru_cua_tre_em_truoc_khi_duoc_n_3 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b09 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_thon text,
    ten_san_pham text,
    chu_the_thuc_hien text,
    kh_2026 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_tong_so_san_pham numeric(28,6),
    ket_qua_thuc_hien_nam_2026_duy_tri_hang_sao_da_d numeric(28,6),
    ket_qua_thuc_hien_nam_2026_duy_tri_hang_sao_da_d_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_phat_trien_san_pham_m numeric(28,6),
    so_voi_kh_giao numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.b09a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    chung_thuc_ban_sao_tu_ban_chinh_so_luong_ban_sao numeric(28,6),
    chung_thuc_ban_sao_tu_ban_chinh_so_luong_ban_sao_2 numeric(28,6),
    chung_thuc_ban_sao_tu_ban_chinh_phi_chung_thuc_b numeric(28,6),
    chung_thuc_chu_ky_trong_giay_to_van_ban_so_viec numeric(28,6),
    chung_thuc_chu_ky_trong_giay_to_van_ban_phi_chun numeric(28,6),
    chung_thuc_chu_ky_nguoi_dich_so_viec_chung_thuc numeric(28,6),
    chung_thuc_chu_ky_nguoi_dich_phi_chung_thuc_chu numeric(28,6),
    so_viec_chung_thuc_hop_dong_giao_dich_so_viec_ch numeric(28,6),
    so_viec_chung_thuc_hop_dong_giao_dich_phi_chung numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    nhom text,
    muc_thiet_hai text,
    loai text,
    giai_doan_quy_mo text,
    dvt text,
    khoi_luong numeric(28,6),
    don_gia_trieu_dong numeric(28,6),
    thanh_tien_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b14a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    dang_ky_giam_ho_1 numeric(28,6),
    dang_ky_giam_sat_viec_giam_ho_2 numeric(28,6),
    nhan_cha_me_con_3 numeric(28,6),
    thay_doi_ho_tich_4 numeric(28,6),
    cai_chinh_ho_tich_5 numeric(28,6),
    bo_sung_thong_tin_ho_tich_6 numeric(28,6),
    xac_dinh_lai_dan_toc_7 numeric(28,6),
    xac_nhan_thong_tin_ho_tich_8 numeric(28,6),
    cap_ban_sao_trich_luc_ho_tich_9 numeric(28,6),
    ghi_vao_so_cac_thay_doi_ho_tich_khac_10 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_2 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_3 numeric(28,6),
    cap_giay_xac_nhan_tinh_trang_hon_nhan_de_su_dung_4 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b16 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_xa text,
    du_uoc_th_nam_2026_ty_le_tham_gia_bhyt numeric(28,6),
    du_uoc_th_nam_2026_ty_le_gia_dinh_van_hoa numeric(28,6),
    du_uoc_th_nam_2026_ty_le_thon_van_hoa numeric(28,6),
    du_uoc_th_nam_2026_ty_le_lao_dong_qua_dao_tao numeric(28,6),
    du_uoc_th_nam_2026_ty_le_lao_dong_qua_dao_tao_co numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_tham_gia_bhyt numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_gia_dinh_van_hoa numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_thon_van_hoa numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_lao_dong_qua_dao_tao numeric(28,6),
    so_sanh_voi_kh_giao_ty_le_lao_dong_qua_dao_tao_c numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b17 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_xa text,
    ke_hoach_ty_le_ho_gia_dinh_thuc_hien_phan_loai_c numeric(28,6),
    ke_hoach_ty_le_thu_gom_xu_ly_rac_thai_ran_sinh_h numeric(28,6),
    ket_qua_thuc_hien_nam_2026_ty_le_ho_gia_dinh_thu numeric(28,6),
    ket_qua_thuc_hien_nam_2026_ty_le_thu_gom_xu_ly_r numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_ty_le_ho_gia_dinh_th numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_ty_le_thu_gom_xu_ly numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b4_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    danh_muc_du_an text,
    quyet_dinh_dau_tu_so_ngay_thang_nam_ban_hanh text,
    quyet_dinh_dau_tu_tong_muc_dau_tu_tong_so numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_nstw numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_ns_ti numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_ns_xa numeric(28,6),
    quyet_dinh_dau_tu_tong_muc_dau_tu_trong_do_nguon numeric(28,6),
    luy_ke_von_tu_khoi_cong_toi_het_nam_2025 numeric(28,6),
    ke_hoach_von_giao_nam_2026_tong_so numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_nstw numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_ns_tinh numeric(28,6),
    ke_hoach_von_giao_nam_2026_trong_do_ngan_sach_xa numeric(28,6),
    giai_ngan_nam_2026_tong_so numeric(28,6),
    giai_ngan_nam_2026_trong_do_nstw numeric(28,6),
    giai_ngan_nam_2026_trong_do_ns_tinh numeric(28,6),
    giai_ngan_nam_2026_trong_do_ngan_sach_xa numeric(28,6),
    ty_le_giai_ngan numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.b4_3a (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_thu text,
    du_toan_tinh_giao numeric(28,6),
    trong_do_ns_cap_tren_huong numeric(28,6),
    trong_do_thu_ngan_sach_xa numeric(28,6),
    du_toan_xa_giao numeric(28,6),
    trong_do_ns_cap_tren_huong_2 numeric(28,6),
    trong_do_thu_ngan_sach_xa_2 numeric(28,6),
    th_den_15_10_2026 numeric(28,6),
    trong_do_ngan_sach_tw numeric(28,6),
    trong_do_ns_tinh numeric(28,6),
    trong_do_ns_huyen numeric(28,6),
    trong_do_ngan_sach_xa numeric(28,6),
    so_kh_tinh_giao numeric(28,6),
    so_kh_xa_giao numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b4_3b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_don_vi text,
    du_toan_tinh_giao numeric(28,6),
    du_toan_xa_giao numeric(28,6),
    thuc_hien_den_ngay_15_10_2026 numeric(28,6),
    so_sach_du_toan_tinh_giao numeric(28,6),
    so_sach_du_toan_xa_giao numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.b5_1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cho text,
    dia_chi text,
    dien_tich_hien_trang_dang_su_dung_m2 numeric(28,6),
    ty_le_dien_tich_chua_co_mo numeric(28,6),
    ho_so_phap_ly text,
    vi_tri_ranh_gioi_su_dung_dat text,
    nguoi_dung_ra_quan_ly_hoac_dau_thau_voi_xa_cu text,
    co_so_ha_tang_hien_co text,
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.b5_1b (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_cho text,
    dia_chi text,
    dien_tich_dang_su_dung_m numeric(28,6),
    so_ki_ot numeric(28,6),
    ho_kinh_doanh numeric(28,6),
    ho_so_phap_ly text,
    don_vi_quan_ly text,
    co_so_ha_tang_ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.b5_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_tuyen_duong text,
    ly_trinh_tu_km_diem_dau text,
    ly_trinh_den_km_diem_cuoi text,
    tong_chieu_dai_km numeric(28,6),
    be_rong_nen_duong_m numeric(28,6),
    be_rong_mat_duong_m numeric(28,6),
    ket_cau_mat_duong_km_btxm numeric(28,6),
    ket_cau_mat_duong_km_btn numeric(28,6),
    ket_cau_mat_duong_km_lang_nhua numeric(28,6),
    ket_cau_mat_duong_km_da_dam numeric(28,6),
    ket_cau_mat_duong_km_cap_phoi numeric(28,6),
    ket_cau_mat_duong_km_duong_dat numeric(28,6),
    cap_duong_duong_do_thi numeric(28,6),
    cap_duong_iii numeric(28,6),
    cap_duong_iv numeric(28,6),
    cap_duong_v numeric(28,6),
    cap_duong_vi numeric(28,6),
    cap_duong_duong_do_thi_2 numeric(28,6),
    cap_duong_a_gtnt numeric(28,6),
    cap_duong_b_gtnt numeric(28,6),
    cap_duong_cap_c_d_chua_vao_cap numeric(28,6),
    phan_loai_duong_tot numeric(28,6),
    phan_loai_duong_tb numeric(28,6),
    phan_loai_duong_xau numeric(28,6),
    phan_loai_duong_rat_xau numeric(28,6),
    phan_loai_duong_mo_ta_tom_tat_hien_trang numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.bcgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    truong text,
    diem_truong numeric(28,6),
    lop numeric(28,6),
    cbql numeric(28,6),
    giao_vien numeric(28,6),
    nhan_vien numeric(28,6),
    hien_co numeric(28,6),
    duoc_giao numeric(28,6),
    thieu_so_bien_che numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.bhoc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    nam_hoc text,
    truong_thcs_so_1_tran_yen numeric(28,6),
    truong_thcs_so_2_tran_yen numeric(28,6),
    tong_so_hoc_sinh_bo_hoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.bhyt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    bhyt_tu_nguyen_ho_gia_dinh_da_het_han numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_het_han_26_10_25_11 numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_het_han_sau_25_11 numeric(28,6),
    bhyt_tu_nguyen_ho_gia_dinh_cong numeric(28,6),
    bhyt_dan_toc_thieu_so_da_het_han numeric(28,6),
    bhyt_dan_toc_thieu_so_het_han_26_10_25_11 numeric(28,6),
    bhyt_dan_toc_thieu_so_het_han_sau_25_11 numeric(28,6),
    bhyt_dan_toc_thieu_so_cong numeric(28,6),
    het_han_trong_30_ngay_2_loai numeric(28,6),
    the_ho_gia_dinh_den_han_thang_11_12_2026_cong numeric(28,6),
    the_ho_gia_dinh_den_han_thang_11_12_2026_da_qua numeric(28,6),
    the_ho_gia_dinh_den_han_thang_11_12_2026_het_han numeric(28,6),
    the_ho_gia_dinh_den_han_thang_11_12_2026_het_han_2 numeric(28,6),
    qua_han_chua_gia_han_danh_sach_het_han numeric(28,6),
    dan_toc_chua_tham_gia_lai numeric(28,6),
    tong_can_van_dong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.canh_bao_mo (
    id uuid NOT NULL,
    ma_quy_tac character varying(128) NOT NULL COLLATE pg_catalog."C",
    khoa character varying(128) NOT NULL COLLATE pg_catalog."C",
    muc character varying(8) NOT NULL,
    thong_diep character varying(1000) NOT NULL,
    phat_sinh_utc timestamp without time zone NOT NULL,
    dong_utc timestamp without time zone,
    cap_nhat_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_canh_bao_mo_muc CHECK (((muc)::text = ANY ((ARRAY['vang'::character varying, 'cam'::character varying, 'do'::character varying])::text[])))
);

CREATE TABLE ioc_xatranyen_bieu.canh_bao_quy_tac (
    ma character varying(128) NOT NULL COLLATE pg_catalog."C",
    phan_he character varying(64) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    bieu_thuc character varying(4000),
    muc character varying(8) NOT NULL,
    thong_diep character varying(1000) NOT NULL,
    bieu_thuc_so character varying(4000),
    nguon character varying(500) NOT NULL,
    trang_thai character varying(16) NOT NULL,
    thu_tu integer NOT NULL,
    cap_nhat_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_canh_bao_quy_tac_muc CHECK (((muc)::text = ANY ((ARRAY['vang'::character varying, 'cam'::character varying, 'do'::character varying])::text[]))),
    CONSTRAINT ck_canh_bao_quy_tac_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['hoat_dong'::character varying, 'cho_nguon'::character varying, 'tat'::character varying])::text[])))
);

CREATE TABLE ioc_xatranyen_bieu.cbcc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    don_vi text,
    so_co_mat numeric(28,6),
    bien_che_duoc_giao numeric(28,6),
    vi_tri_con_trong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.cbt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    truong_thon text,
    pho_truong_thon text,
    bi_thu_chi_bo text,
    truong_ban_ctmt text,
    to_truong_to_bao_ve_antt text,
    chi_hoi_truong_phu_nu text,
    chi_hoi_truong_nong_dan text,
    chi_hoi_truong_ccb text,
    bi_thu_chi_doan text,
    nhan_vien_y_te_thon text,
    phu_trach_loa_truyen_thanh text
);

CREATE TABLE ioc_xatranyen_bieu.cnt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai text,
    ten_cong_trinh_vi_tri text,
    chieu_dai_m numeric(28,6),
    chieu_rong_m numeric(28,6),
    ket_cau text,
    tinh_trang text
);

CREATE TABLE ioc_xatranyen_bieu.cqg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_truong text,
    muc_do_dat_chuan_2026 text,
    muc_do_dat_chuan_2027 text,
    muc_do_dat_chuan_2028 text,
    muc_do_dat_chuan_2029 text,
    du_kien_de_nghi_cong_nhan text,
    tham_quyen_quan_ly text,
    tieu_chuan_chua_dat_noi_dung_can_dau_tu text
);

CREATE TABLE ioc_xatranyen_bieu.csgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_truong_sau_sap_xep text,
    truong_chinh_phan_hieu text,
    thon_dat_co_so text,
    dia_ban text,
    co_so_truoc_sap_xep_tai_dia_diem text,
    ghi_chu_truong_moi_hinh_thanh_tu text
);

CREATE TABLE ioc_xatranyen_bieu.ct_btxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ky_chi_tra text,
    so_luot numeric(28,6),
    so_nguoi numeric(28,6),
    tro_cap_thang numeric(28,6),
    truy_linh numeric(28,6),
    tong_chi_tra numeric(28,6),
    tang_nguoi numeric(28,6),
    giam_nguoi numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.db_hdnd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt_1 numeric(28,6),
    ho_va_ten_2 text,
    nam_sinh_3 numeric(28,6),
    gioi_tinh_4 text,
    dan_toc_5 text,
    don_vi_bau_cu_6 text,
    to_dai_bieu_7 text,
    chuc_danh_trong_to_8 text,
    ban_hdnd_9 text,
    nghe_nghiep_chuc_vu_khi_bau_cu_3_2026_10 text,
    chuyen_mon_nghiep_vu_11 text,
    ly_luan_chinh_tri_12 text,
    tai_cu_13 text
);

CREATE TABLE ioc_xatranyen_bieu.dc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    khu_vuc_xa_cu text,
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    quy_mo_ho_nguoi_ho numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.dddt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    so_nguoi numeric(28,6),
    ty_le numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.dg (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    quyet_dinh_phe_duyet_ket_qua text,
    khu_dat text,
    so_thua numeric(28,6),
    dien_tich_m numeric(28,6),
    tien_trung_dau_gia_ty_dong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.diem (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    loai text,
    ten text,
    thon text,
    kinh_do numeric(28,6),
    vi_do numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.dmt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    ma text,
    ten text,
    khu_vuc_cu text,
    so_ho numeric(28,6),
    nhan_khau numeric(28,6),
    dien_tich_ha numeric(28,6),
    khoang_cach_km numeric(28,6),
    dang_vien numeric(28,6),
    dtts numeric(28,6),
    thon_van_hoa numeric(28,6),
    thon_thong_minh numeric(28,6),
    thon_so numeric(28,6),
    kinh_do numeric(28,6),
    vi_do numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.dn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_hinh text,
    dang_hoat_dong numeric(28,6),
    trong_danh_sach numeric(28,6),
    ngung_giai_the_chua_hoat_dong text,
    co_cau_nganh_nghe text
);

CREATE TABLE ioc_xatranyen_bieu.dong_bo_log (
    id uuid NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    thao_tac character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) COLLATE pg_catalog."C",
    ket_qua character varying(16) NOT NULL COLLATE pg_catalog."C",
    ghi_chu character varying(1000),
    dia_chi_ip character varying(64)
);

CREATE TABLE ioc_xatranyen_bieu.dtl (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    dvt text,
    dot_1 numeric(28,6),
    dot_2 numeric(28,6),
    cong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.gcn (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    so_lieu numeric(28,6),
    nguon text
);

CREATE TABLE ioc_xatranyen_bieu.gdvh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon_cu text,
    khu_vuc text,
    so_ho numeric(28,6),
    gia_dinh_van_hoa numeric(28,6),
    ty_le numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.gpmb (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ma text,
    du_an text,
    vi_tri text,
    dt_can_gpmb_ha numeric(28,6),
    da_gpmb_ha numeric(28,6),
    ty_le numeric(28,6),
    ho_anh_huong numeric(28,6),
    ho_da_chi_tra numeric(28,6),
    kinh_phi_da_chi_tra_ty_dong numeric(28,6),
    vuong_mac text,
    ket_qua text
);

CREATE TABLE ioc_xatranyen_bieu.gt_2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_duong text,
    so_tuyen numeric(28,6),
    km_chieu_dai numeric(28,6),
    km_tot numeric(28,6),
    km_trung_binh numeric(28,6),
    km_xau_xuong_cap numeric(28,6),
    km_chua_dau_tu numeric(28,6),
    km_da_cung_hoa numeric(28,6),
    ty_le_cung_hoa numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.hdmbd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    ten_thon text,
    khu_vuc text,
    tong_so_ho numeric(28,6),
    so_ho_co_hd_mua_ban_dien numeric(28,6),
    ty_le numeric(28,6),
    ty_le_ghi_o_mau_4 numeric(28,6),
    thon_thuoc_vung_mau_06 text
);

CREATE TABLE ioc_xatranyen_bieu.m_an (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_dc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_du (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_gd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    cap_hoc text,
    truong numeric(28,6),
    lop numeric(28,6),
    hoc_sinh numeric(28,6),
    giao_vien numeric(28,6),
    hoc_sinh_bo_hoc numeric(28,6),
    tot_nghiep_thcs numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_ht (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_ld (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam text,
    cung_ky_nam_truoc text,
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_nc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    diem_nguy_co_sat_lo numeric(28,6),
    diem_nguy_co_lu_quet numeric(28,6),
    diem_nguy_co_ngap_ung numeric(28,6),
    ho_dan_ho_trong_vung_nguy_co numeric(28,6),
    ho_dan_nhan_khau numeric(28,6),
    ho_dan_ho_can_di_doi numeric(28,6),
    ho_dan_ho_da_di_doi numeric(28,6),
    so_tan_diem_so_tan numeric(28,6),
    so_tan_suc_chua_nguoi numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.m_qs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_so (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    vneid_muc_2_dan_so_tu_14_tuoi numeric(28,6),
    vneid_muc_2_da_co_vneid_muc_2 numeric(28,6),
    tai_khoan_thanh_toan_dan_so_tu_15_tuoi numeric(28,6),
    tai_khoan_thanh_toan_co_tai_khoan_thanh_toan numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.m_th (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    dot_trong_ky numeric(28,6),
    luy_ke_nam_2026 numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_vh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam text,
    cung_ky_nam_truoc text,
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_vp (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_vt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    so_luong numeric(28,6),
    trong_do_tai_thon numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.m_yt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    ky_nay numeric(28,6),
    luy_ke_nam numeric(28,6),
    cung_ky_nam_truoc text,
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.ncc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    nhom_doi_tuong text,
    luot_huong numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.nguon_ngoai_so (
    id uuid NOT NULL,
    loai character varying(64) NOT NULL COLLATE pg_catalog."C",
    gia_tri numeric(18,4) NOT NULL,
    don_vi character varying(16),
    do_luc_utc timestamp without time zone NOT NULL,
    nhan_luc_utc timestamp without time zone NOT NULL,
    nguon character varying(128)
);

CREATE TABLE ioc_xatranyen_bieu.pc1 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_nguy_co text,
    so_ho numeric(28,6),
    thon_co_nguy_co text
);

CREATE TABLE ioc_xatranyen_bieu.pc2 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    muc_nuoc text,
    tong_ha numeric(28,6),
    lua_ha numeric(28,6),
    ngo_ha numeric(28,6),
    cay_cn_rau_mau_khac_ha numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pc3 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    luc_luong text,
    so_nguoi numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.pcgd (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    noi_dung text,
    ket_qua_nam_2025 text,
    tinh_hinh_nam_2026 text,
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.phan_anh_da_xoa (
    id uuid NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    phien_ban_nguon_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE ioc_xatranyen_bieu.phan_anh_hien_truong (
    id uuid NOT NULL,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    ma_nguon character varying(128) NOT NULL COLLATE pg_catalog."C",
    ma character varying(64) COLLATE pg_catalog."C",
    tieu_de character varying(1000) NOT NULL,
    linh_vuc character varying(256) NOT NULL,
    thon character varying(256),
    kenh_tiep_nhan character varying(128),
    don_vi_xu_ly character varying(256),
    ngay_tiep_nhan date NOT NULL,
    han_xu_ly date,
    ngay_hoan_thanh date,
    trang_thai character varying(32) NOT NULL COLLATE pg_catalog."C",
    vi_do double precision,
    kinh_do double precision,
    ban_do_u double precision,
    ban_do_v double precision,
    nap_luc_utc timestamp without time zone NOT NULL,
    dia_chi_su_viec character varying(500),
    ma_linh_vuc character varying(64) COLLATE pg_catalog."C",
    phien_ban_nguon_utc timestamp without time zone,
    thoi_diem_doi_trang_thai_utc timestamp without time zone,
    trang_thai_nguon character varying(32) COLLATE pg_catalog."C",
    CONSTRAINT ck_phan_anh_hien_truong_nguon CHECK (((nguon)::text = ANY (ARRAY[('mau'::character varying)::text, ('congdanso'::character varying)::text]))),
    CONSTRAINT ck_phan_anh_hien_truong_trang_thai CHECK (((trang_thai)::text = ANY (ARRAY[('chua_giai_quyet'::character varying)::text, ('dang_giai_quyet'::character varying)::text, ('da_giai_quyet'::character varying)::text, ('tu_choi'::character varying)::text, ('chuyen_tiep'::character varying)::text])))
);

CREATE TABLE ioc_xatranyen_bieu.pl01 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu_nhiem_vu text,
    don_vi_tinh text,
    ket_qua_den_nam_2025 numeric(28,6),
    chi_tieu_qd_2336_qd_ubnd_ngay_12_12_2025_cua_ubn numeric(28,6),
    chi_tieu_ke_hoach_so_28_kh_du_cua_dang_uy numeric(28,6),
    chi_tieu_nq_so_21_nq_hdnd_ngay_19_12_2026 numeric(28,6),
    chi_tieu_quyet_dinh_so_52_qd_ubnd_cua_ubnd_xa numeric(28,6),
    du_uoc_th_nam_2026 numeric(28,6),
    ke_hoach_th_nam_2027 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_kq_nam_202 numeric(28,6),
    so_sanh_thuc_hien_uth_nam_2026_so_voi_qd_2336_cu numeric(28,6),
    so_voi_uth_nam_2026_so_voi_kh_so_28_cua_du numeric(28,6),
    so_voi_uth_nam_2026_so_voi_nq_so_21_cua_hdnd_xa numeric(28,6),
    so_voi_uth_nam_2026_so_voi_qd_so_52_cua_ubnd_xa numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl02 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    don_vi_tinh text,
    kh_nam_2026 numeric(28,6),
    ket_qua_thuc_hien_2026 numeric(28,6),
    ty_le_thuc_hien numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl04 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_san_luong_khoai_lang numeric(28,6),
    kh_san_luong_san numeric(28,6),
    cay_khoai_lang_tong_ca_nam_dt numeric(28,6),
    cay_khoai_lang_tong_ca_nam_ns numeric(28,6),
    cay_khoai_lang_tong_ca_nam_sl numeric(28,6),
    cay_khoai_lang_vu_dong_2025_dt numeric(28,6),
    cay_khoai_lang_vu_dong_2025_ns numeric(28,6),
    cay_khoai_lang_vu_dong_2025_sl numeric(28,6),
    cay_khoai_lang_vu_xuan_dt numeric(28,6),
    cay_khoai_lang_vu_xuan_ns numeric(28,6),
    cay_khoai_lang_vu_xuan_sl numeric(28,6),
    cay_khoai_lang_vu_mua_dt_gieo_trong numeric(28,6),
    cay_khoai_lang_vu_mua_dt_thu_hoach numeric(28,6),
    cay_khoai_lang_vu_mua_ns numeric(28,6),
    cay_khoai_lang_vu_mua_sl numeric(28,6),
    cay_khoai_lang_san_luong_so_voi_kh numeric(28,6),
    cay_san_dt numeric(28,6),
    cay_san_ns numeric(28,6),
    cay_san_sl numeric(28,6),
    cay_san_san_luong_so_voi_kh numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl05 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    kh_ca_nam_sl_rau numeric(28,6),
    kh_ca_nam_sl_dau_do numeric(28,6),
    kh_ca_nam_sl_lac numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_dt numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_ns numeric(28,6),
    cay_rau_cac_loai_tong_3_vu_sl numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_dt numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_ns numeric(28,6),
    cay_rau_cac_loai_vu_dong_2025_sl numeric(28,6),
    cay_rau_cac_loai_vu_xuan_dt numeric(28,6),
    cay_rau_cac_loai_vu_xuan_ns numeric(28,6),
    cay_rau_cac_loai_vu_xuan_sl numeric(28,6),
    cay_rau_cac_loai_vu_mua_dt numeric(28,6),
    cay_rau_cac_loai_vu_mua_ns numeric(28,6),
    cay_rau_cac_loai_vu_mua_sl numeric(28,6),
    cay_rau_cac_loai_tong_san_luong_so_voi_kh numeric(28,6),
    dau_do_cac_loai_ca_nam_dt numeric(28,6),
    dau_do_cac_loai_ca_nam_ns numeric(28,6),
    dau_do_cac_loai_ca_nam_sl numeric(28,6),
    dau_do_cac_loai_vu_xuan_dt numeric(28,6),
    dau_do_cac_loai_vu_xuan_ns numeric(28,6),
    dau_do_cac_loai_vu_xuan_sl numeric(28,6),
    dau_do_cac_loai_vu_mua_dt numeric(28,6),
    dau_do_cac_loai_vu_mua_ns numeric(28,6),
    dau_do_cac_loai_vu_mua_sl numeric(28,6),
    dau_do_cac_loai_tong_san_luong_so_voi_kh numeric(28,6),
    cay_lac_ca_nam_dt numeric(28,6),
    cay_lac_ca_nam_ns numeric(28,6),
    cay_lac_ca_nam_sl numeric(28,6),
    cay_lac_vu_xuan_dt numeric(28,6),
    cay_lac_vu_xuan_ns numeric(28,6),
    cay_lac_vu_xuan_sl numeric(28,6),
    cay_lac_vu_mua_dt numeric(28,6),
    cay_lac_vu_mua_ns numeric(28,6),
    cay_lac_vu_mua_sl numeric(28,6),
    cay_lac_tong_san_luong_so_voi_kh numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl06 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_dau_nam_2026_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_hien_co_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay_2 numeric(28,6),
    ke_hoach_trong_do_dien_tich_trong_moi_trong_thay_3 numeric(28,6),
    ke_hoach_san_luong_la_dau_tan numeric(28,6),
    ke_hoach_san_luong_ken_tam_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_dau_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_hien_co_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t_2 numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_trong_moi_t_3 numeric(28,6),
    ket_qua_thuc_hien_san_luong_la_dau_tan numeric(28,6),
    ket_qua_thuc_hien_san_luong_ken_tam_tan numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_tong_dien_t numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_dien_tich_t numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_dien_tich_t_2 numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_san_luong_k numeric(28,6),
    so_ket_qua_thuc_hien_do_voi_ke_hoach_san_luong_l numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl07 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_che_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_cho_thu_hoach_ha numeric(28,6),
    ke_hoach_trong_do_dien_tich_che_kien_thiet_co_ba numeric(28,6),
    ke_hoach_san_luong_che_bup_tuoi_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_che_ha numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_cho_thu_hoa numeric(28,6),
    ket_qua_thuc_hien_trong_do_dien_tich_che_kien_th numeric(28,6),
    ket_qua_thuc_hien_san_luong_che_bup_tuoi_tan numeric(28,6),
    san_luong_so_voi_ke_hoach numeric(28,6),
    kh_nam numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl08 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_phat_trien_cay_an_qua_ha_tong_dien_tich numeric(28,6),
    ke_hoach_phat_trien_cay_an_qua_ha_dien_tich_hien numeric(28,6),
    ke_hoach_phat_trien_cay_an_qua_ha_dien_tich_tron numeric(28,6),
    ke_hoach_san_luong_tan numeric(28,6),
    ke_hoach_dien_tich_chuyen_canh_tap_trung_ha_dien numeric(28,6),
    ke_hoach_dien_tich_chuyen_canh_tap_trung_ha_san numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_tong numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_dien numeric(28,6),
    ket_qua_thuc_hien_phat_trien_cay_an_qua_ha_dien_2 numeric(28,6),
    ket_qua_thuc_hien_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_chuyen_canh_tap_trun numeric(28,6),
    ket_qua_thuc_hien_dien_tich_chuyen_canh_tap_trun_2 numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_trong_moi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_tap_trung_chuyen numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl10 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dan_gia_suc_chinh_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_trau_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_bo_con numeric(28,6),
    ke_hoach_dan_gia_suc_chinh_dan_lon_con numeric(28,6),
    ke_hoach_tong_dan_gia_cam_1000_con numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai_2 numeric(28,6),
    ke_hoach_san_luong_thit_hoi_xuat_chuong_cac_loai_3 numeric(28,6),
    ket_qua_thuc_hien_tong_dan_gia_suc_chinh_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_trau_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_bo_con numeric(28,6),
    ket_qua_thuc_hien_dan_gia_suc_chinh_dan_lon_con numeric(28,6),
    ket_qua_thuc_hien_tong_dan_gia_cam_1000_con numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong_2 numeric(28,6),
    ket_qua_thuc_hien_san_luong_thit_hoi_xuat_chuong_3 numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_tong_dan_gia_suc_chi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_thit_hoi_x numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_thit_hoi_x_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl11 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_dien_tich_nuoi_trong_thuy_san_tong_dien numeric(28,6),
    ke_hoach_dien_tich_nuoi_trong_thuy_san_trong_do numeric(28,6),
    ke_hoach_nuoi_ca_long_long numeric(28,6),
    ke_hoach_tong_san_luong_thuy_san_cac_loai_tan numeric(28,6),
    ket_qua_thuc_hien_nam_2026_dien_tich_nuoi_trong numeric(28,6),
    ket_qua_thuc_hien_nam_2026_dien_tich_nuoi_trong_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_nuoi_ca_long_long numeric(28,6),
    ket_qua_thuc_hien_nam_2026_tong_san_luong_thuy_s numeric(28,6),
    ket_qua_thuc_hien_san_luong_thuy_san_cac_loai_so numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl12 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_tong_dien_tich_que_nam_2024_ha numeric(28,6),
    ke_hoach_dien_tich_tap_trung_chuyen_canh_ha numeric(28,6),
    ke_hoach_san_luong_vo_que_kho_tan numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_tong_s numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_trong numeric(28,6),
    ke_hoach_dien_tich_que_huu_co_nam_2025_ha_trong_2 numeric(28,6),
    ke_hoach_san_luong_que_huu_co_tan numeric(28,6),
    ket_qua_thuc_hien_tong_dien_tich_que_ha text,
    ket_qua_thuc_hien_dien_tich_tap_trung_chuyen_can numeric(28,6),
    ket_qua_thuc_hien_san_luong_vo_que_kho_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026 text,
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026_2 numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_nam_2026_3 numeric(28,6),
    ket_qua_thuc_hien_san_luong_que_huu_co_tan numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_vo_que_kho numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_que_huu_co numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_cong_nhan numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl13 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_trong_rung_nam_2025_ha_tong_dien_tich numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_2 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_3 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_4 numeric(28,6),
    ke_hoach_trong_rung_nam_2025_ha_dien_tich_trong_5 numeric(28,6),
    ke_hoach_san_luong_khai_thac_go_rung_trong_m3 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_tong numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_2 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_3 numeric(28,6),
    ke_hoach_khoan_bao_ve_rung_nam_2025_ha_rung_tu_n_4 numeric(28,6),
    ke_hoach_ty_le_che_phu_cua_rung numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_2 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_3 text,
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_4 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_5 text,
    ket_qua_thuc_hien_10_thang_nam_2026_trong_rung_h_6 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_san_luong_kh numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_2 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_3 text,
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_4 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_khoan_bao_ve_5 numeric(28,6),
    ket_qua_thuc_hien_10_thang_nam_2026_ty_le_che_ph numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_trong_rung numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong_khai_thac numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_khoan_bao_ve_rung text,
    ket_qua_thuc_hien_so_voi_kh_ty_le_che_phu_cua_ru numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl14 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    dia_chi_thon text,
    ke_hoach_nam_2026_cay_duoc_lieu_tong_dien_tich_c numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_trong_do_dien_ti numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_trong_do_dien_ti_2 numeric(28,6),
    ke_hoach_nam_2026_cay_duoc_lieu_san_luong_tan numeric(28,6),
    ke_hoach_nam_2026_dien_tich_que_huu_co_dien_tich numeric(28,6),
    ke_hoach_nam_2026_dien_tich_que_huu_co_san_luong numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_tong_dien_tich_c numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_trong_do_dien_ti numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_trong_do_dien_ti_2 numeric(28,6),
    ket_qua_thuc_hien_cay_duoc_lieu_san_luong_tan numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_dien_tich numeric(28,6),
    ket_qua_thuc_hien_dien_tich_que_huu_co_san_luong numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_dien_tich_trong_moi numeric(28,6),
    ket_qua_thuc_hien_so_voi_kh_san_luong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl15 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    tt_a numeric(28,6),
    dia_chi_thon_b text,
    tong_so_ho_dan_cu_du_kien_nam_2026_ho_1 numeric(28,6),
    chi_tieu_ke_hoach_giao_ty_le_ngheo_da_chieu_giam text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_ty_le_h text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_so_ho_n text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_tong_so text,
    chi_tieu_ke_hoach_giao_trong_do_ho_ngheo_ty_le_h_2 text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ty text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_so text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ton text,
    chi_tieu_ke_hoach_giao_trong_do_ho_can_ngheo_ty_2 text,
    ket_qua_thuc_hien_nam_2026_ty_le_ngheo_da_chieu numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ty numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_so numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ton numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_ngheo_ty_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_2 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_3 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_4 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_5 numeric(28,6),
    ket_qua_thuc_hien_nam_2026_trong_do_ho_can_ngheo_6 numeric(28,6),
    ket_qua_thuc_hien_chi_tieu_ty_le_ngheo_da_chieu numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.pl_i (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    so_tt_a numeric(28,6),
    ten_thon_to_dan_pho_b text,
    so_ho_1 numeric(28,6),
    so_khau_2 numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_tong_so numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra_2 numeric(28,6),
    chuc_danh_nguoi_hdkct_o_thon_to_dan_pho_chia_ra_3 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_2 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_3 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_4 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_5 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_6 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_7 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_8 numeric(28,6),
    cac_chuc_danh_nguoi_tham_gia_hoat_dong_o_thon_to_9 numeric(28,6),
    nhan_vien_y_te_16 numeric(28,6),
    co_do_thon_ban_17 numeric(28,6),
    ghi_chu_18 text
);

CREATE TABLE ioc_xatranyen_bieu.ptt (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    thon text,
    thon_cu_hop_thanh text,
    dan_cu_ho numeric(28,6),
    dan_cu_nhan_khau numeric(28,6),
    dan_cu_nam numeric(28,6),
    dan_cu_nu numeric(28,6),
    nhom_tuoi_duoi_6 numeric(28,6),
    nhom_tuoi_6_duoi_18 numeric(28,6),
    nhom_tuoi_18_duoi_60 numeric(28,6),
    nhom_tuoi_tu_60 numeric(28,6),
    dien_tich_ha numeric(28,6),
    doi_tuong_chinh_sach_nct_tro_cap numeric(28,6),
    doi_tuong_chinh_sach_nguoi_khuyet_tat numeric(28,6),
    doi_tuong_chinh_sach_cham_soc_nuoi_duong numeric(28,6),
    doi_tuong_chinh_sach_nguoi_co_cong numeric(28,6),
    doi_tuong_chinh_sach_huu_tri_xa_hoi numeric(28,6),
    doi_tuong_chinh_sach_ho_ngheo numeric(28,6),
    doi_tuong_chinh_sach_ho_can_ngheo numeric(28,6),
    doi_tuong_chinh_sach_ho_muc_song_tb numeric(28,6),
    kenh_thong_tin_thanh_vien_nhom_zalo numeric(28,6),
    kenh_thong_tin_ho_dung_zalo numeric(28,6),
    kenh_thong_tin_cum_loa numeric(28,6),
    kenh_thong_tin_cum_loa_hoat_dong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.q960 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    noi_dung text,
    dvt text,
    so_ho numeric(28,6),
    khoi_luong numeric(28,6),
    kinh_phi_trieu_dong numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.qh30 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    chi_tieu text,
    chi_tieu_den_2030_ha numeric(28,6),
    hien_trang_31_12_2025_ha numeric(28,6),
    hien_trang_so_chi_tieu numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.thcs (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    truong_thcs text,
    so_hs_lop_6_nam_hoc_2022_2023 numeric(28,6),
    du_xet_hoan_thanh_lop_9_tong_so numeric(28,6),
    du_xet_hoan_thanh_lop_9_nu numeric(28,6),
    du_xet_hoan_thanh_lop_9_dt numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_2 numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_3 numeric(28,6),
    cong_nhan_hoan_thanh_chuong_trinh_giao_duc_thcs_4 numeric(28,6),
    hong_xet_hoan_thanh_chuong_trinh_thcs numeric(28,6),
    ty_le_toan_khoa numeric(28,6),
    ghi_chu text
);

CREATE TABLE ioc_xatranyen_bieu.tk25 (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    loai_dat text,
    ma text,
    dien_tich_ha numeric(28,6),
    co_cau numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.tthc (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    so_ho_so_tiep_nhan_tong_so numeric(28,6),
    so_ho_so_tiep_nhan_truc_tuyen numeric(28,6),
    so_ho_so_tiep_nhan_truc_tuyen_2 numeric(28,6),
    so_ho_so_tiep_nhan_buu_chinh numeric(28,6),
    so_ho_so_tiep_nhan_truc_tiep numeric(28,6),
    so_ho_so_tiep_nhan_tu_ky_truoc numeric(28,6),
    so_ho_so_da_giai_quyet_tong_so numeric(28,6),
    so_ho_so_da_giai_quyet_truoc_han numeric(28,6),
    so_ho_so_da_giai_quyet numeric(28,6),
    so_ho_so_da_giai_quyet_dung_han numeric(28,6),
    so_ho_so_da_giai_quyet_2 numeric(28,6),
    so_ho_so_da_giai_quyet_qua_han numeric(28,6),
    so_ho_so_da_giai_quyet_3 numeric(28,6),
    so_ho_so_dang_giai_quyet_tong_so numeric(28,6),
    so_ho_so_dang_giai_quyet_trong_han numeric(28,6),
    so_ho_so_dang_giai_quyet numeric(28,6),
    so_ho_so_dang_giai_quyet_qua_han numeric(28,6),
    so_ho_so_dang_giai_quyet_2 numeric(28,6)
);

CREATE TABLE ioc_xatranyen_bieu.vhxh (
    ky character varying(16) NOT NULL,
    thu_tu_dong integer NOT NULL,
    loai_dong character varying(16) NOT NULL,
    cap integer,
    phien_ban integer NOT NULL,
    duyet_boi character varying(256),
    duyet_luc timestamp(6) without time zone,
    ngay_nhap_lieu date,
    ngay_so_lieu date,
    stt numeric(28,6),
    linh_vuc text,
    chi_tieu text,
    don_vi_tinh text,
    so_lieu_bao_cao numeric(28,6),
    ghi_chu text
);


-- ============================================================
-- SCHEMA: khcnbc  (8 tables)
-- ============================================================

CREATE TABLE khcnbc.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE khcnbc.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE khcnbc.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    lock_reason text,
    locked_at_utc timestamp without time zone,
    locked_by text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE khcnbc.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE khcnbc.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE khcnbc.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE khcnbc.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE khcnbc.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);


-- ============================================================
-- SCHEMA: phuonglaocai  (12 tables)
-- ============================================================

CREATE TABLE phuonglaocai._bk_report_static_20261124 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE phuonglaocai._bk_report_static_20261125 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE phuonglaocai._bk_report_static_20261126 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE phuonglaocai._bk_ty_20261125 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    group_code character varying(40),
    ngung_at_utc timestamp without time zone
);

CREATE TABLE phuonglaocai.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE phuonglaocai.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE phuonglaocai.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    locked_at_utc timestamp without time zone,
    locked_by text,
    lock_reason text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE phuonglaocai.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE phuonglaocai.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE phuonglaocai.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE phuonglaocai.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE phuonglaocai.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);


-- ============================================================
-- SCHEMA: public  (132 tables)
-- ============================================================

CREATE TABLE public."AspNetRoleClaims" (
    "Id" integer NOT NULL,
    "RoleId" uuid NOT NULL,
    "ClaimType" text,
    "ClaimValue" text
);

CREATE TABLE public."AspNetRoles" (
    "Id" uuid NOT NULL,
    "Name" character varying(256),
    "NormalizedName" character varying(256),
    "ConcurrencyStamp" text
);

CREATE TABLE public."AspNetUserClaims" (
    "Id" integer NOT NULL,
    "UserId" uuid NOT NULL,
    "ClaimType" text,
    "ClaimValue" text
);

CREATE TABLE public."AspNetUserLogins" (
    "LoginProvider" text NOT NULL,
    "ProviderKey" text NOT NULL,
    "ProviderDisplayName" text,
    "UserId" uuid NOT NULL
);

CREATE TABLE public."AspNetUserRoles" (
    "UserId" uuid NOT NULL,
    "RoleId" uuid NOT NULL
);

CREATE TABLE public."AspNetUserTokens" (
    "UserId" uuid NOT NULL,
    "LoginProvider" text NOT NULL,
    "Name" text NOT NULL,
    "Value" text
);

CREATE TABLE public."AspNetUsers" (
    "Id" uuid NOT NULL,
    tenant_id uuid NOT NULL,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer NOT NULL,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean NOT NULL,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer NOT NULL,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean NOT NULL,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean NOT NULL,
    "TwoFactorEnabled" boolean NOT NULL,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean NOT NULL,
    "AccessFailedCount" integer NOT NULL
);

CREATE TABLE public."__EFMigrationsHistory" (
    "MigrationId" character varying(150) NOT NULL,
    "ProductVersion" character varying(32) NOT NULL
);

CREATE TABLE public._bak_gcs0202_20261104 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    at timestamp with time zone
);

CREATE TABLE public._bak_report_log_thqh021_20261104 (
    id uuid,
    line_hash character varying(64) COLLATE pg_catalog."C",
    file_month character varying(7) COLLATE pg_catalog."C",
    seq bigint,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text,
    created_at_utc timestamp without time zone
);

CREATE TABLE public._bak_report_sheet_thqh021_20261104 (
    id uuid,
    form_id uuid,
    period character varying(16) COLLATE pg_catalog."C",
    current_version integer,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128),
    row_version integer,
    created_at_utc timestamp without time zone,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public._bk_aspnetusers_20261102_tranyen (
    "Id" uuid,
    tenant_id uuid,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean,
    "TwoFactorEnabled" boolean,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean,
    "AccessFailedCount" integer
);

CREATE TABLE public._bk_aspnetusers_20261112_matkhau (
    "Id" uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "PasswordHash" text
);

CREATE TABLE public._bk_aspnetusers_20261112b_matkhau (
    "Id" uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "PasswordHash" text,
    "SecurityStamp" text
);

CREATE TABLE public._bk_aspnetusers_20261117_dean_mk (
    "Id" uuid,
    tenant_id uuid,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean,
    "TwoFactorEnabled" boolean,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean,
    "AccessFailedCount" integer
);

CREATE TABLE public._bk_aspnetusers_20261117_xhcn (
    "Id" uuid,
    tenant_id uuid,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean,
    "TwoFactorEnabled" boolean,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean,
    "AccessFailedCount" integer
);

CREATE TABLE public._bk_aspnetusers_20261120_doiten (
    "Id" uuid,
    tenant_id uuid,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean,
    "TwoFactorEnabled" boolean,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean,
    "AccessFailedCount" integer
);

CREATE TABLE public._bk_aspnetusers_20261120_plc (
    "Id" uuid,
    tenant_id uuid,
    display_name character varying(256),
    title character varying(256),
    avatar_url character varying(512),
    cover_image_url character varying(512),
    gender integer,
    birth_date date,
    external_ref character varying(128) COLLATE pg_catalog."C",
    employee_id character varying(64),
    avatar_synced_at timestamp with time zone,
    must_change_password boolean,
    cccd_protected character varying(1024),
    cccd_last4 character varying(4),
    permission_group_code character varying(64),
    search_text character varying(1024),
    status integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid,
    "UserName" character varying(256) COLLATE pg_catalog."C",
    "NormalizedUserName" character varying(256) COLLATE pg_catalog."C",
    "Email" character varying(256) COLLATE pg_catalog."C",
    "NormalizedEmail" character varying(256) COLLATE pg_catalog."C",
    "EmailConfirmed" boolean,
    "PasswordHash" text,
    "SecurityStamp" text,
    "ConcurrencyStamp" text,
    "PhoneNumber" text,
    "PhoneNumberConfirmed" boolean,
    "TwoFactorEnabled" boolean,
    "LockoutEnd" timestamp with time zone,
    "LockoutEnabled" boolean,
    "AccessFailedCount" integer
);

CREATE TABLE public._bk_auth_session_20261102_tranyen (
    id uuid,
    tenant_id uuid,
    user_id uuid,
    client character varying(16),
    refresh_hash character varying(64),
    previous_refresh_hash character varying(64),
    created_at_utc timestamp without time zone,
    last_refreshed_at_utc timestamp without time zone,
    expires_at_utc timestamp without time zone,
    revoked_at_utc timestamp without time zone,
    revoke_reason character varying(64),
    idp_sub character varying(255),
    idp_sid character varying(255),
    id_token_enc character varying(8000),
    ip_address character varying(45),
    user_agent character varying(512)
);

CREATE TABLE public._bk_hannop_plc_ty_20261125 (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_ioc_permission_group_20261117_skhcn (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer,
    report_store character varying(32),
    root_org_unit_id uuid
);

CREATE TABLE public._bk_org_position_20261120_plc (
    id uuid,
    tenant_id uuid,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256),
    level integer,
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_position_20261124_plc (
    id uuid,
    tenant_id uuid,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256),
    level integer,
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_title_20261102_tranyen (
    id uuid,
    tenant_id uuid,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256),
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_title_20261120_plc (
    id uuid,
    tenant_id uuid,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256),
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_unit_20261102_phongban (
    id uuid,
    tenant_id uuid,
    name character varying(256),
    code character varying(128) COLLATE pg_catalog."C",
    parent_id uuid,
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_unit_20261120_plc (
    id uuid,
    tenant_id uuid,
    name character varying(256),
    code character varying(128) COLLATE pg_catalog."C",
    parent_id uuid,
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_org_unit_20261126_plc (
    id uuid,
    tenant_id uuid,
    name character varying(256),
    code character varying(128) COLLATE pg_catalog."C",
    parent_id uuid,
    sort_order integer,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_permission_group_20261021_pctt (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer
);

CREATE TABLE public._bk_permission_group_20261030_plc (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer,
    report_store character varying(32),
    root_org_unit_id uuid
);

CREATE TABLE public._bk_permission_group_20261105_cam (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer,
    report_store character varying(32),
    root_org_unit_id uuid
);

CREATE TABLE public._bk_permission_group_20261105_skhcn (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer,
    report_store character varying(32),
    root_org_unit_id uuid
);

CREATE TABLE public._bk_report_form_gcs031_20261117 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    display_code character varying(40),
    name character varying(1000),
    dept_code character varying(40),
    dept_name character varying(256),
    group_code character varying(40),
    group_name character varying(1000),
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16),
    base_period character varying(16) COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean,
    formulas_json text,
    carry_json text,
    sort_order integer,
    created_at_utc timestamp without time zone,
    updated_at_utc timestamp without time zone,
    cau_hinh_json text,
    cong_thuc_v integer,
    lock_reason text,
    locked_at_utc timestamp without time zone,
    locked_by text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean,
    hoi_khi_tong_da_duyet boolean
);

CREATE TABLE public._bk_report_form_gcs03_20261113 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cau_hinh_json text,
    cong_thuc_v integer
);

CREATE TABLE public._bk_report_form_ngung_20261116 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    ngung_at_utc timestamp without time zone
);

CREATE TABLE public._bk_report_han_nop_20261113 (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_report_han_nop_20261113b (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_report_han_nop_20261116 (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_report_han_nop_20261116b (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_report_han_nop_20261116c (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public._bk_user_org_unit_20261102_phongban (
    id uuid,
    tenant_id uuid,
    user_id uuid,
    org_unit_id uuid,
    position_id uuid,
    title_id uuid,
    is_primary boolean,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_user_org_unit_20261102_tranyen (
    id uuid,
    tenant_id uuid,
    user_id uuid,
    org_unit_id uuid,
    position_id uuid,
    title_id uuid,
    is_primary boolean,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_user_org_unit_20261120_plc (
    id uuid,
    tenant_id uuid,
    user_id uuid,
    org_unit_id uuid,
    position_id uuid,
    title_id uuid,
    is_primary boolean,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_user_org_unit_20261124_plc (
    id uuid,
    tenant_id uuid,
    user_id uuid,
    org_unit_id uuid,
    position_id uuid,
    title_id uuid,
    is_primary boolean,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public._bk_userlogins_20261018 (
    "LoginProvider" text,
    "ProviderKey" text,
    "ProviderDisplayName" text,
    "UserId" uuid
);

CREATE TABLE public._bk_userlogins_20261102_tranyen (
    "LoginProvider" text,
    "ProviderKey" text,
    "ProviderDisplayName" text,
    "UserId" uuid
);

CREATE TABLE public.access_daily (
    day date NOT NULL,
    kind character varying(16) NOT NULL,
    key character varying(64) NOT NULL,
    metric character varying(32) NOT NULL,
    count bigint NOT NULL
);

CREATE TABLE public.app_log (
    id bigint NOT NULL,
    timestamp_utc timestamp without time zone NOT NULL,
    level smallint NOT NULL,
    source character varying(256) NOT NULL,
    message text NOT NULL,
    exception text,
    trace_id character varying(64),
    user_name character varying(64),
    properties jsonb
);

CREATE TABLE public.audit_record (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    actor_user_id uuid,
    action character varying(128) NOT NULL COLLATE pg_catalog."C",
    target_type character varying(64) NOT NULL COLLATE pg_catalog."C",
    target_id character varying(128),
    result character varying(32) NOT NULL COLLATE pg_catalog."C",
    detail character varying(2000),
    created_at_utc timestamp without time zone NOT NULL,
    scope_store character varying(32)
);

CREATE TABLE public.auth_session (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    client character varying(16) NOT NULL,
    refresh_hash character varying(64) NOT NULL,
    previous_refresh_hash character varying(64),
    created_at_utc timestamp without time zone NOT NULL,
    last_refreshed_at_utc timestamp without time zone,
    expires_at_utc timestamp without time zone NOT NULL,
    revoked_at_utc timestamp without time zone,
    revoke_reason character varying(64),
    idp_sub character varying(255),
    idp_sid character varying(255),
    id_token_enc character varying(8000),
    ip_address character varying(45),
    user_agent character varying(512)
);

CREATE TABLE public.background_job_run (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    job_name character varying(64) NOT NULL,
    trigger character varying(16) NOT NULL,
    actor_user_id uuid,
    started_at_utc timestamp without time zone NOT NULL,
    finished_at_utc timestamp without time zone,
    outcome smallint,
    message character varying(2000),
    metrics jsonb
);

CREATE TABLE public.bk_ioc_permission_group_20261020_stclink (
    code character varying(64),
    name character varying(128),
    allow_all boolean,
    allowed_paths json,
    screens json,
    home character varying(256),
    edit json,
    approve json,
    sort_order integer
);

CREATE TABLE public.bk_report_form_config_20261028_nhan_cot (
    id uuid,
    kho character varying(16) COLLATE pg_catalog."C",
    form_code character varying(40) COLLATE pg_catalog."C",
    version integer,
    action character varying(32) COLLATE pg_catalog."C",
    reason character varying(1000),
    summary character varying(2000),
    content_json text,
    created_at_utc timestamp without time zone,
    created_by character varying(256)
);

CREATE TABLE public.bk_report_form_formulas_20261019 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    at timestamp with time zone
);

CREATE TABLE public.bk_report_form_formulas_20261020_bat54 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    at timestamp with time zone
);

CREATE TABLE public.bk_report_form_formulas_20261020_lk18 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    at timestamp with time zone
);

CREATE TABLE public.bk_report_form_formulas_20261022_kycu (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_form_formulas_20261022_ns021 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_form_formulas_20261022_tieude (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_form_formulas_20261028_tieude_ns011 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_form_formulas_20261028_vp021_nhom (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_form_formulas_20261028_vp022_indam (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_form_formulas_20261106_hcsn012 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_form_formulas_20261110_kt021 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_form_formulas_20261110_oda (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_form_formulas_20261118_kt011 (
    code character varying(40) COLLATE pg_catalog."C",
    formulas_json text,
    cong_thuc_v integer
);

CREATE TABLE public.bk_report_han_nop_20261029_gcs (
    id uuid,
    kho character varying(32) COLLATE pg_catalog."C",
    ma_bieu character varying(40) COLLATE pg_catalog."C",
    bat boolean,
    chu_ky character varying(8) COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5),
    bao_cao_ky_truoc boolean,
    bang_bat_buoc text,
    nguoi_thuc_hien text,
    lanh_dao_phu_trach text,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone,
    hieu_luc_tu date
);

CREATE TABLE public.bk_report_sheet_submitted_to_20261118 (
    id uuid,
    code character varying(40) COLLATE pg_catalog."C",
    period character varying(16) COLLATE pg_catalog."C",
    submitted_to character varying(256),
    index_raw_json text
);

CREATE TABLE public.bk_report_static_20261019_thqh11 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_static_20261022_dash5 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_static_20261022_ldcb (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_static_20261022_toi (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.bk_report_version_v0_20261028_nhan_cot (
    id uuid,
    sheet_id uuid,
    version integer,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean,
    is_live boolean,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone,
    updated_at_utc timestamp without time zone
);

CREATE TABLE public.dl_ban_ghi (
    id uuid NOT NULL,
    loai character varying(64) NOT NULL COLLATE pg_catalog."C",
    ma character varying(128) NOT NULL COLLATE pg_catalog."C",
    thuoc_tinh jsonb NOT NULL,
    lat double precision,
    lng double precision,
    thu_tu integer NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_bo (
    id uuid NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    bo character varying(64) NOT NULL COLLATE pg_catalog."C",
    mock boolean NOT NULL,
    nguon text NOT NULL,
    ngay character varying(32) NOT NULL,
    phien_ban integer NOT NULL,
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_canh_bao (
    id uuid NOT NULL,
    ma character varying(128) NOT NULL COLLATE pg_catalog."C",
    muc character varying(64),
    linh_vuc character varying(128),
    tieu_de character varying(500) NOT NULL,
    noi_dung character varying(4000),
    thoi_gian character varying(64),
    vi_tri jsonb,
    lien_ket character varying(500),
    trang_thai character varying(64),
    thu_tu integer NOT NULL,
    thuoc_tinh jsonb NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_chi_tieu (
    id uuid NOT NULL,
    ma character varying(128) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    don_vi_tinh character varying(64),
    linh_vuc character varying(128),
    nhom character varying(128),
    ke_hoach numeric,
    nguong jsonb NOT NULL,
    thu_tu integer NOT NULL,
    thuoc_tinh jsonb NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_don_vi (
    id uuid NOT NULL,
    ma character varying(128) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    cap character varying(64),
    ma_cha character varying(128) COLLATE pg_catalog."C",
    thu_tu integer NOT NULL,
    thuoc_tinh jsonb NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_gia_tri (
    id uuid NOT NULL,
    ma_chi_tieu character varying(128) NOT NULL COLLATE pg_catalog."C",
    ma_don_vi character varying(128) COLLATE pg_catalog."C",
    ky character varying(32) NOT NULL COLLATE pg_catalog."C",
    so numeric,
    chu character varying(1000),
    ghi_chu character varying(1000),
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    cap_nhat_luc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL
);

CREATE TABLE public.dl_phieu (
    id bigint NOT NULL,
    slug text NOT NULL COLLATE pg_catalog."C",
    loai text NOT NULL COLLATE pg_catalog."C",
    phong text COLLATE pg_catalog."C",
    du_lieu jsonb NOT NULL,
    canh_bao text,
    tao_boi text NOT NULL,
    tao_luc timestamp with time zone NOT NULL
);

CREATE TABLE public.ioc_permission_group (
    code character varying(64) NOT NULL,
    name character varying(128) NOT NULL,
    allow_all boolean NOT NULL,
    allowed_paths json NOT NULL,
    screens json NOT NULL,
    home character varying(256),
    edit json NOT NULL,
    approve json NOT NULL,
    sort_order integer NOT NULL,
    report_store character varying(32),
    root_org_unit_id uuid
);

CREATE TABLE public.ioc_site (
    slug character varying(64) NOT NULL,
    enabled boolean NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    updated_by character varying(128),
    tro_ly_bat boolean DEFAULT true NOT NULL
);

CREATE TABLE public.ioc_site_don_vi (
    site_slug character varying(64) NOT NULL,
    ma character varying(64) NOT NULL,
    ten character varying(200) NOT NULL,
    sort_order integer NOT NULL
);

CREATE TABLE public.ioc_site_don_vi_gan (
    site_slug character varying(64) NOT NULL,
    kind character varying(8) NOT NULL,
    key character varying(128) NOT NULL,
    don_vi_ma character varying(64) NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    updated_by character varying(128)
);

CREATE TABLE public.ioc_site_screen (
    site_slug character varying(64) NOT NULL,
    screen_code character varying(64) NOT NULL,
    users json NOT NULL,
    phongs json NOT NULL,
    groups json NOT NULL,
    blocks json,
    updated_at timestamp with time zone NOT NULL,
    updated_by character varying(128)
);

CREATE TABLE public.ioc_site_thiet_lap (
    slug character varying(64) NOT NULL,
    ky_menu character varying(80) NOT NULL,
    vietmap_key character varying(128),
    nguong_ngheo_vang double precision NOT NULL,
    nguong_bhyt_do double precision NOT NULL,
    nguong_bhyt_vang double precision NOT NULL,
    nguong_vneid_vang double precision NOT NULL,
    so_ngay_giu_phan_anh integer NOT NULL,
    ngheo_toan_xa double precision,
    ho_can_ngheo_toan_xa integer,
    bhyt_toan_xa double precision,
    nguoi_co_cong_toan_xa integer,
    btxh_toan_xa integer,
    dinh_danh_toan_xa double precision,
    updated_at timestamp with time zone NOT NULL,
    updated_by character varying(128)
);

CREATE TABLE public.ioc_so_lieu_trang_ghi_de (
    id uuid NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    bo character varying(64) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    tai_lieu text NOT NULL,
    kich_thuoc integer NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    ly_do character varying(1000) NOT NULL
);

CREATE TABLE public.ioc_so_lieu_trang_lich_su (
    id uuid NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    bo character varying(64) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    thao_tac character varying(16) NOT NULL COLLATE pg_catalog."C",
    khoi_phuc_tu integer,
    tai_lieu text,
    kich_thuoc integer,
    boi character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    ly_do character varying(1000) NOT NULL,
    CONSTRAINT ck_ioc_so_lieu_trang_lich_su_thao_tac CHECK (((thao_tac)::text = ANY ((ARRAY['ghi'::character varying, 'khoi_phuc'::character varying, 'xoa'::character varying])::text[])))
);

CREATE TABLE public.ioc_so_lieu_trang_lien_ket (
    id uuid NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    bo character varying(64) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    noi_dung text NOT NULL,
    so_lien_ket integer NOT NULL,
    kich_thuoc integer NOT NULL,
    cap_nhat_boi character varying(256) NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    ly_do character varying(1000) NOT NULL
);

CREATE TABLE public.ioc_so_lieu_trang_lien_ket_lich_su (
    id uuid NOT NULL,
    slug character varying(64) NOT NULL COLLATE pg_catalog."C",
    bo character varying(64) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    thao_tac character varying(16) NOT NULL COLLATE pg_catalog."C",
    khoi_phuc_tu integer,
    noi_dung text,
    kich_thuoc integer,
    boi character varying(256) NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    ly_do character varying(1000) NOT NULL,
    CONSTRAINT ck_ioc_so_lieu_trang_lien_ket_lich_su_thao_tac CHECK (((thao_tac)::text = ANY ((ARRAY['ghi'::character varying, 'khoi_phuc'::character varying, 'xoa'::character varying])::text[])))
);

CREATE TABLE public.ioc_user_home_page (
    user_id uuid NOT NULL,
    group_code character varying(64) NOT NULL,
    path character varying(256) NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    updated_by character varying(128)
);

CREATE TABLE public.ioc_xa (
    ma character varying(64) NOT NULL,
    ma_dvhc character varying(16),
    ten character varying(128) NOT NULL,
    loai character varying(8) NOT NULL,
    ten_ubnd character varying(256) NOT NULL,
    route_goc character varying(128) NOT NULL,
    trang_thai character varying(16) NOT NULL,
    phan_he json NOT NULL,
    tao_luc timestamp with time zone NOT NULL,
    tao_boi character varying(128),
    sua_luc timestamp with time zone NOT NULL,
    sua_boi character varying(128),
    CONSTRAINT "CK_ioc_xa_loai" CHECK (((loai)::text = ANY ((ARRAY['xa'::character varying, 'phuong'::character varying])::text[]))),
    CONSTRAINT "CK_ioc_xa_trang_thai" CHECK (((trang_thai)::text = ANY ((ARRAY['dang_tao'::character varying, 'hoat_dong'::character varying, 'tam_dung'::character varying])::text[])))
);

CREATE TABLE public.khcn_bao_cao (
    id integer NOT NULL,
    phien_ban integer NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    du_lieu text NOT NULL
);

CREATE TABLE public.khcn_bao_cao_phien_ban (
    phien_ban integer NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    du_lieu text NOT NULL
);

CREATE TABLE public.khcn_nhat_ky (
    id bigint NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    ip character varying(64),
    hanh_dong character varying(32) NOT NULL,
    tu integer NOT NULL,
    den integer NOT NULL,
    ly_do text,
    so_byte integer NOT NULL
);

CREATE TABLE public.org_position (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256) NOT NULL,
    level integer NOT NULL,
    sort_order integer NOT NULL,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public.org_title (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    code character varying(128) COLLATE pg_catalog."C",
    name character varying(256) NOT NULL,
    sort_order integer NOT NULL,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public.org_unit (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    name character varying(256) NOT NULL,
    code character varying(128) COLLATE pg_catalog."C",
    parent_id uuid,
    sort_order integer NOT NULL,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);

CREATE TABLE public.org_unit_admin (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    org_unit_id uuid NOT NULL,
    granted_at_utc timestamp without time zone NOT NULL,
    granted_by_user_id uuid
);

CREATE TABLE public.platform_file (
    id uuid NOT NULL,
    ten character varying(255) NOT NULL,
    kieu_noi_dung character varying(128) NOT NULL,
    co bigint NOT NULL,
    sha256 character varying(64) NOT NULL,
    chu_so_huu character varying(64) NOT NULL COLLATE pg_catalog."C",
    pham_vi character varying(128) NOT NULL COLLATE pg_catalog."C",
    nguoi_tai_id uuid,
    nguoi_tai character varying(128),
    tai_luc_utc timestamp without time zone NOT NULL,
    duong_dan character varying(256) NOT NULL,
    xoa_luc_utc timestamp without time zone,
    xoa_boi character varying(128)
);

CREATE TABLE public.platform_module_state (
    tenant_id uuid NOT NULL,
    is_enabled boolean NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by_user_id uuid
);

CREATE TABLE public.platform_provisioning (
    id uuid NOT NULL,
    schema_version character varying(64) NOT NULL,
    provisioned_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.platform_setting (
    key character varying(128) NOT NULL COLLATE pg_catalog."C",
    value text NOT NULL,
    is_secret boolean NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by_user_id uuid
);

CREATE TABLE public.platform_tenant (
    id uuid NOT NULL,
    code character varying(64) NOT NULL COLLATE pg_catalog."C",
    display_name character varying(256) NOT NULL,
    keycloak_realm character varying(128) NOT NULL,
    keycloak_client_id character varying(128) NOT NULL,
    status integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.platform_thong_bao (
    ma character varying(64) NOT NULL COLLATE pg_catalog."C",
    tieu_de character varying(200),
    noi_dung character varying(1000),
    bat boolean NOT NULL,
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp without time zone NOT NULL
);

CREATE TABLE public.provisioning_request (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    response_json character varying(8000) NOT NULL,
    processed_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_bc_flow (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    khoa character varying(64) NOT NULL COLLATE pg_catalog."C",
    phong character varying(20) NOT NULL COLLATE pg_catalog."C",
    status character varying(16) NOT NULL COLLATE pg_catalog."C",
    snapshot_json text,
    history_json text NOT NULL,
    submitted_by character varying(256),
    submitted_at_utc timestamp without time zone,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_canh_bao_cai_dat (
    kho character varying(32) NOT NULL COLLATE pg_catalog."C",
    cai_dat_json text NOT NULL,
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone NOT NULL
);

CREATE TABLE public.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE public.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_chuoi_duyet (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    goc_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    keo_theo_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    enabled boolean NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_datasource (
    id uuid NOT NULL,
    name character varying(200) NOT NULL,
    kind character varying(16) NOT NULL COLLATE pg_catalog."C",
    host character varying(255) NOT NULL,
    port integer NOT NULL,
    database character varying(128) NOT NULL,
    schema character varying(128) NOT NULL,
    user_name character varying(128) NOT NULL,
    password_protected character varying(2000),
    ssl boolean NOT NULL,
    last_test_at_utc timestamp without time zone,
    last_test_ok boolean,
    last_test_message character varying(1000),
    created_at_utc timestamp without time zone NOT NULL,
    created_by character varying(256),
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    lock_reason text,
    locked_at_utc timestamp without time zone,
    locked_by text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE public.report_form_acl (
    id uuid NOT NULL,
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    user_name character varying(256) NOT NULL COLLATE pg_catalog."C",
    quyen character varying(8) NOT NULL COLLATE pg_catalog."C",
    created_at_utc timestamp without time zone NOT NULL,
    created_by character varying(256),
    cap_them boolean DEFAULT false NOT NULL,
    het_han_utc timestamp without time zone,
    kho character varying(16) DEFAULT 'stc'::character varying NOT NULL COLLATE pg_catalog."C",
    ly_do character varying(500)
);

CREATE TABLE public.report_form_config (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    version integer NOT NULL,
    action character varying(32) NOT NULL COLLATE pg_catalog."C",
    reason character varying(1000),
    summary character varying(2000),
    content_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    created_by character varying(256)
);

CREATE TABLE public.report_form_phien_ban (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    ap_tu_ky character varying(16) COLLATE pg_catalog."C",
    ap_tu_ngay date,
    den_truoc_ky character varying(16) NOT NULL COLLATE pg_catalog."C",
    den_truoc_ngay date NOT NULL,
    mau_json text NOT NULL,
    cong_thuc_json text,
    cong_thuc_v integer NOT NULL,
    config_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    created_by character varying(256)
);

CREATE TABLE public.report_form_query (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    datasource_id uuid,
    sql text NOT NULL,
    mapping_json text NOT NULL,
    cache_minutes integer NOT NULL,
    allow_lock boolean NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_form_target (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    datasource_id uuid NOT NULL,
    schema character varying(64) NOT NULL,
    table_name character varying(64) NOT NULL,
    view_approved boolean NOT NULL,
    view_data boolean NOT NULL,
    write_mode character varying(16) NOT NULL COLLATE pg_catalog."C",
    status character varying(16) NOT NULL COLLATE pg_catalog."C",
    status_message character varying(4000),
    applied_columns_json text,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_han_nop (
    id uuid NOT NULL,
    kho character varying(32) NOT NULL COLLATE pg_catalog."C",
    ma_bieu character varying(40) NOT NULL COLLATE pg_catalog."C",
    bat boolean NOT NULL,
    chu_ky character varying(8) NOT NULL COLLATE pg_catalog."C",
    thu smallint,
    ngay smallint,
    thang smallint,
    gio character varying(5) NOT NULL,
    bao_cao_ky_truoc boolean NOT NULL,
    bang_bat_buoc text,
    nguoi_thuc_hien text NOT NULL,
    lanh_dao_phu_trach text NOT NULL,
    ghi_chu character varying(500),
    cap_nhat_boi character varying(128),
    cap_nhat_luc timestamp with time zone NOT NULL,
    hieu_luc_tu date DEFAULT '2026-10-22'::date NOT NULL
);

CREATE TABLE public.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_query_run (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    phong character varying(40) NOT NULL,
    ok boolean NOT NULL,
    rows integer NOT NULL,
    duration_ms integer NOT NULL,
    message character varying(4000),
    result_json text,
    at_utc timestamp without time zone NOT NULL,
    by character varying(256)
);

CREATE TABLE public.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE public.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_target_log (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    form_code character varying(40) NOT NULL COLLATE pg_catalog."C",
    kind character varying(16) NOT NULL COLLATE pg_catalog."C",
    period character varying(16),
    rows integer NOT NULL,
    duration_ms integer NOT NULL,
    ok boolean NOT NULL,
    message character varying(4000),
    sql_text text,
    at_utc timestamp without time zone NOT NULL,
    by character varying(256)
);

CREATE TABLE public.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE public.report_workflow (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    name character varying(200) NOT NULL,
    version integer NOT NULL,
    steps_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.report_workflow_assignment (
    id uuid NOT NULL,
    kho character varying(16) NOT NULL COLLATE pg_catalog."C",
    scope character varying(48) NOT NULL COLLATE pg_catalog."C",
    workflow_id uuid NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    updated_by character varying(256)
);

CREATE TABLE public.ttcntt_bao_cao (
    id integer NOT NULL,
    phien_ban integer NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    du_lieu text NOT NULL
);

CREATE TABLE public.ttcntt_bao_cao_phien_ban (
    phien_ban integer NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    du_lieu text NOT NULL
);

CREATE TABLE public.ttcntt_nhat_ky (
    id bigint NOT NULL,
    luc timestamp(6) without time zone NOT NULL,
    boi character varying(256) NOT NULL,
    ten character varying(256) NOT NULL,
    ip character varying(64),
    hanh_dong character varying(32) NOT NULL,
    tu integer NOT NULL,
    den integer NOT NULL,
    ly_do text,
    so_byte integer NOT NULL
);

CREATE TABLE public.user_org_unit (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    org_unit_id uuid NOT NULL,
    position_id uuid,
    title_id uuid,
    is_primary boolean DEFAULT false NOT NULL,
    deleted_at_utc timestamp without time zone,
    deleted_by_user_id uuid
);


-- ============================================================
-- SCHEMA: skhcn  (14 tables)
-- ============================================================

CREATE TABLE skhcn.bieu (
    id uuid NOT NULL,
    ma_bieu character varying(16) NOT NULL COLLATE pg_catalog."C",
    nam integer NOT NULL,
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    du_lieu text,
    du_lieu_duyet text,
    nhap_boi character varying(64),
    nhap_luc_utc timestamp without time zone,
    trinh_boi character varying(64),
    trinh_luc_utc timestamp without time zone,
    duyet_boi character varying(64),
    duyet_luc_utc timestamp without time zone,
    ly_do_tra_lai character varying(2000),
    CONSTRAINT ck_bieu_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'cho_duyet'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying])::text[])))
);

CREATE TABLE skhcn.chi_tieu (
    id uuid NOT NULL,
    ma character varying(48) NOT NULL COLLATE pg_catalog."C",
    nhom_id uuid,
    khoi character varying(16) NOT NULL COLLATE pg_catalog."C",
    stt character varying(16) NOT NULL,
    ten character varying(1000) NOT NULL,
    csdl character varying(500),
    don_vi_tinh character varying(64),
    loai_ky character varying(8) NOT NULL COLLATE pg_catalog."C",
    thu_tu integer NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone,
    cach_tong_hop character varying(16) COLLATE pg_catalog."C",
    sua_tay_boi character varying(64),
    sua_tay_luc_utc timestamp without time zone,
    CONSTRAINT ck_chi_tieu_cach_tong_hop CHECK (((cach_tong_hop IS NULL) OR ((cach_tong_hop)::text = ANY ((ARRAY['cong_ky'::character varying, 'ky_cuoi'::character varying, 'luy_ke_nam'::character varying])::text[])))),
    CONSTRAINT ck_chi_tieu_loai_ky CHECK (((loai_ky)::text = ANY ((ARRAY['ngay'::character varying, 'thang'::character varying, 'quy'::character varying, 'nam'::character varying])::text[])))
);

CREATE TABLE skhcn.giam_sat_cai_dat (
    id integer NOT NULL,
    bat boolean NOT NULL,
    cai_dat_json text,
    cap_nhat_boi character varying(64),
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_giam_sat_cai_dat_mot_dong CHECK ((id = 1))
);

CREATE TABLE skhcn.han_nop (
    loai_ky character varying(8) NOT NULL COLLATE pg_catalog."C",
    so_ngay_sau integer NOT NULL,
    gio integer NOT NULL,
    cap_nhat_boi character varying(64),
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_han_nop_gio CHECK ((((gio >= 0) AND (gio <= 24)) AND ((so_ngay_sau >= 0) AND (so_ngay_sau <= 120)))),
    CONSTRAINT ck_han_nop_loai_ky CHECK (((loai_ky)::text = ANY ((ARRAY['ngay'::character varying, 'thang'::character varying, 'quy'::character varying, 'nam'::character varying])::text[])))
);

CREATE TABLE skhcn.ke_hoach (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    nam integer NOT NULL,
    ky character varying(4) NOT NULL COLLATE pg_catalog."C",
    gia_tri_so numeric,
    gia_tri_chu character varying(2000),
    ghi_chu character varying(2000),
    phien_ban integer NOT NULL,
    cap_nhat_boi character varying(64),
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    duyet_boi character varying(64),
    duyet_luc_utc timestamp without time zone,
    gia_tri_chu_duyet character varying(2000),
    gia_tri_so_duyet numeric,
    ly_do_tra_lai character varying(2000),
    trang_thai character varying(16) DEFAULT 'nhap'::character varying NOT NULL COLLATE pg_catalog."C",
    trinh_boi character varying(64),
    trinh_luc_utc timestamp without time zone,
    CONSTRAINT ck_ke_hoach_ky CHECK (((ky)::text = ANY ((ARRAY['nam'::character varying, 'q1'::character varying, 'q2'::character varying, 'q3'::character varying, 'q4'::character varying])::text[]))),
    CONSTRAINT ck_ke_hoach_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'cho_duyet'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying])::text[])))
);

CREATE TABLE skhcn.ke_hoach_lich_su (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    nam integer NOT NULL,
    ky character varying(4) NOT NULL COLLATE pg_catalog."C",
    gia_tri_so_cu numeric,
    gia_tri_chu_cu character varying(2000),
    gia_tri_so_moi numeric,
    gia_tri_chu_moi character varying(2000),
    ghi_chu character varying(2000),
    boi character varying(64),
    luc_utc timestamp without time zone NOT NULL,
    hanh_dong character varying(16) DEFAULT 'luu'::character varying NOT NULL COLLATE pg_catalog."C",
    trang_thai character varying(16) COLLATE pg_catalog."C"
);

CREATE TABLE skhcn.ky_khoa (
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    ly_do character varying(500),
    boi character varying(64),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE skhcn.minh_chung (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    tep_id uuid NOT NULL,
    ten character varying(255) NOT NULL,
    co bigint NOT NULL,
    boi character varying(64),
    luc_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone
);

CREATE TABLE skhcn.nhom (
    id uuid NOT NULL,
    ma character varying(48) NOT NULL COLLATE pg_catalog."C",
    khoi character varying(16) NOT NULL COLLATE pg_catalog."C",
    stt character varying(16) NOT NULL,
    ten character varying(500) NOT NULL,
    csdl character varying(500),
    thu_tu integer NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    so_nhom_goc integer,
    sua_tay_boi character varying(64),
    sua_tay_luc_utc timestamp without time zone
);

CREATE TABLE skhcn.phan_cong (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    vai_tro character varying(8) NOT NULL COLLATE pg_catalog."C",
    tai_khoan character varying(64) NOT NULL COLLATE pg_catalog."C",
    ho_ten character varying(128) NOT NULL,
    ghi_chu character varying(256),
    tu_luc_utc timestamp without time zone NOT NULL,
    den_luc_utc timestamp without time zone,
    boi character varying(64),
    nguon character varying(16) DEFAULT 'tep'::character varying NOT NULL COLLATE pg_catalog."C",
    CONSTRAINT ck_phan_cong_nguon CHECK (((nguon)::text = ANY ((ARRAY['tep'::character varying, 'quan_tri'::character varying])::text[]))),
    CONSTRAINT ck_phan_cong_vai_tro CHECK (((vai_tro)::text = ANY ((ARRAY['nhap'::character varying, 'duyet'::character varying])::text[])))
);

CREATE TABLE skhcn.so_lieu (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    gia_tri_so numeric,
    gia_tri_chu character varying(2000),
    ghi_chu character varying(2000),
    gia_tri_so_duyet numeric,
    gia_tri_chu_duyet character varying(2000),
    nhap_boi character varying(64),
    nhap_luc_utc timestamp without time zone,
    trinh_boi character varying(64),
    trinh_luc_utc timestamp without time zone,
    duyet_boi character varying(64),
    duyet_luc_utc timestamp without time zone,
    ly_do_tra_lai character varying(2000),
    loai_so_lieu character varying(16) DEFAULT 'chinh_thuc'::character varying NOT NULL COLLATE pg_catalog."C",
    loai_so_lieu_duyet character varying(16) COLLATE pg_catalog."C",
    nop_lan_dau_utc timestamp without time zone,
    CONSTRAINT ck_so_lieu_loai_so_lieu CHECK (((loai_so_lieu)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_so_lieu_loai_so_lieu_duyet CHECK (((loai_so_lieu_duyet)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_so_lieu_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'cho_duyet'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying])::text[])))
);

CREATE TABLE skhcn.so_lieu_lich_su (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    hanh_dong character varying(16) NOT NULL COLLATE pg_catalog."C",
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    gia_tri_so numeric,
    gia_tri_chu character varying(2000),
    ghi_chu character varying(2000),
    boi character varying(64),
    luc_utc timestamp without time zone NOT NULL,
    loai_so_lieu character varying(16) COLLATE pg_catalog."C",
    CONSTRAINT ck_so_lieu_lich_su_hanh_dong CHECK (((hanh_dong)::text = ANY ((ARRAY['luu'::character varying, 'trinh'::character varying, 'thu_hoi'::character varying, 'duyet'::character varying, 'tra_lai'::character varying])::text[])))
);

CREATE TABLE skhcn.thong_bao (
    id uuid NOT NULL,
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    tieu_de character varying(300) NOT NULL,
    noi_dung character varying(4000),
    ngay date,
    nguoi_gui character varying(64),
    nguoi_gui_ten character varying(128),
    luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_thong_bao_loai CHECK (((loai)::text = ANY ((ARRAY['don_doc'::character varying, 'trinh'::character varying, 'tra_lai'::character varying, 'phan_cong'::character varying])::text[])))
);

CREATE TABLE skhcn.thong_bao_nguoi_nhan (
    id uuid NOT NULL,
    thong_bao_id uuid NOT NULL,
    tai_khoan character varying(64) NOT NULL COLLATE pg_catalog."C",
    da_doc_luc_utc timestamp without time zone
);


-- ============================================================
-- SCHEMA: snnmt  (8 tables)
-- ============================================================

CREATE TABLE snnmt.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE snnmt.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE snnmt.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    locked_at_utc timestamp without time zone,
    locked_by text,
    lock_reason text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE snnmt.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE snnmt.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE snnmt.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE snnmt.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE snnmt.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);


-- ============================================================
-- SCHEMA: syt  (8 tables)
-- ============================================================

CREATE TABLE syt.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE syt.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE syt.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    lock_reason text,
    locked_at_utc timestamp without time zone,
    locked_by text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE syt.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE syt.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE syt.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE syt.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE syt.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);


-- ============================================================
-- SCHEMA: tinh_uy  (31 tables)
-- ============================================================

CREATE TABLE tinh_uy.don_vi (
    id uuid NOT NULL,
    parent_id uuid,
    ma character varying(64) NOT NULL COLLATE pg_catalog."C",
    ten character varying(256) NOT NULL,
    ten_ngan character varying(64),
    cap character varying(16) NOT NULL COLLATE pg_catalog."C",
    org_unit_id uuid,
    thu_tu integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_don_vi_cap CHECK (((cap)::text = ANY ((ARRAY['khoi'::character varying, 'co_quan'::character varying, 'phong'::character varying])::text[])))
);

CREATE TABLE tinh_uy.fact_data_model (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT tu_chi_tieu_ky_id_not_null NOT NULL,
    stt character varying(16) CONSTRAINT tu_chi_tieu_ky_stt_not_null NOT NULL,
    chi_tieu text CONSTRAINT tu_chi_tieu_ky_chi_tieu_not_null NOT NULL,
    dvt character varying(64),
    loai_ky_so_lieu character varying(64),
    loai_so_lieu character varying(16),
    ke_hoach_nam numeric,
    ke_hoach_nam_chu text,
    chu_tri character varying(256),
    gia_tri numeric,
    gia_tri_chu text,
    ky_so_lieu character varying(64) CONSTRAINT tu_chi_tieu_ky_ky_so_lieu_not_null NOT NULL,
    chi_tieu_id uuid,
    chi_tieu_cha_id uuid,
    stt_cha character varying(16),
    linh_vuc_id uuid,
    linh_vuc character varying(256),
    khoi_id uuid,
    khoi character varying(256),
    don_vi_chu_tri_id uuid,
    don_vi_cha_id uuid,
    don_vi_cha character varying(256),
    ky_id uuid,
    ky_ma character varying(16) CONSTRAINT tu_chi_tieu_ky_ky_ma_not_null NOT NULL,
    loai_ky character varying(8),
    nam integer,
    ap_dung boolean DEFAULT true CONSTRAINT tu_chi_tieu_ky_ap_dung_not_null NOT NULL,
    ke_hoach_id uuid,
    bao_cao_id uuid,
    so_lieu_id uuid,
    nguoi_duyet character varying(128),
    duyet_luc timestamp with time zone,
    thu_tu integer,
    cap_nhat_luc timestamp with time zone DEFAULT now() CONSTRAINT tu_chi_tieu_ky_cap_nhat_luc_not_null NOT NULL,
    chi_tieu_ma character varying(32),
    chi_tieu_cha text,
    linh_vuc_ma character varying(16),
    khoi_ma character varying(16),
    don_vi_chu_tri_ma character varying(64),
    don_vi_cha_ma character varying(64),
    nguon_ghi character varying(32),
    CONSTRAINT tu_chi_tieu_ky_check CHECK ((((gia_tri IS NULL) AND (gia_tri_chu IS NULL)) = (loai_so_lieu IS NULL))),
    CONSTRAINT tu_chi_tieu_ky_loai_so_lieu_check CHECK (((loai_so_lieu)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bai_nop (
    id uuid NOT NULL,
    bao_cao_th_id uuid NOT NULL,
    muc_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    noi_dung text NOT NULL,
    phien_ban integer NOT NULL,
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    xong boolean NOT NULL,
    gui_luc_utc timestamp without time zone,
    gui_boi character varying(256),
    tiep_nhan_luc_utc timestamp without time zone,
    tiep_nhan_boi character varying(256),
    nguoi_sua character varying(256),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_bai_nop_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'da_gui'::character varying, 'yeu_cau_bo_sung'::character varying, 'da_tiep_nhan'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bai_nop_tep (
    id uuid NOT NULL,
    bai_nop_id uuid NOT NULL,
    tep_id uuid NOT NULL,
    ten character varying(255) NOT NULL,
    kieu_noi_dung character varying(128) NOT NULL,
    co bigint NOT NULL,
    nguoi_tai_id uuid,
    nguoi_tai character varying(256),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_bai_nop_y_kien (
    id uuid NOT NULL,
    bai_nop_id uuid NOT NULL,
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    noi_dung character varying(2000),
    nguoi_id uuid,
    nguoi character varying(256),
    luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_bai_nop_y_kien_loai CHECK (((loai)::text = ANY ((ARRAY['tiep_nhan'::character varying, 'yeu_cau_bo_sung'::character varying, 'huy_tiep_nhan'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bao_cao (
    id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    loai_so_lieu character varying(16) COLLATE pg_catalog."C",
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    nguoi_trinh character varying(128),
    trinh_luc_utc timestamp without time zone,
    nguoi_duyet character varying(128),
    duyet_luc_utc timestamp without time zone,
    ly_do_tra_lai text,
    gui_luc_utc timestamp without time zone,
    created_at_utc timestamp without time zone NOT NULL,
    phien_ban integer DEFAULT 1 NOT NULL,
    nguoi_duyet_chi_dinh character varying(256),
    nguoi_duyet_chi_dinh_id uuid,
    de_nghi_dinh_chinh_boi character varying(128),
    de_nghi_dinh_chinh_luc_utc timestamp without time zone,
    de_nghi_dinh_chinh_ly_do character varying(2000),
    dinh_chinh_boi character varying(128),
    dinh_chinh_luc_utc timestamp without time zone,
    CONSTRAINT ck_tu_bao_cao_loai_so_lieu CHECK (((loai_so_lieu)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_tu_bao_cao_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'cho_duyet'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying, 'da_gui'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bao_cao_nhat_ky (
    id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    hanh_dong character varying(32) NOT NULL COLLATE pg_catalog."C",
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    phien_ban integer NOT NULL,
    nguoi_id uuid,
    nguoi character varying(128),
    luc_utc timestamp without time zone NOT NULL,
    ghi_chu text,
    CONSTRAINT ck_tu_bao_cao_nhat_ky_hanh_dong CHECK (((hanh_dong)::text = ANY ((ARRAY['luu_nhap'::character varying, 'trinh'::character varying, 'thu_hoi'::character varying, 'duyet'::character varying, 'tra_lai'::character varying, 'gui'::character varying, 'mo_lai'::character varying, 'de_nghi_dinh_chinh'::character varying, 'chap_nhan_dinh_chinh'::character varying, 'tu_choi_dinh_chinh'::character varying, 'dinh_chinh'::character varying])::text[]))),
    CONSTRAINT ck_tu_bao_cao_nhat_ky_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['nhap'::character varying, 'cho_duyet'::character varying, 'da_duyet'::character varying, 'tra_lai'::character varying, 'da_gui'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bao_cao_th (
    id uuid NOT NULL,
    ten character varying(500) NOT NULL,
    hinh_thuc character varying(16) NOT NULL COLLATE pg_catalog."C",
    mau_id uuid,
    ky_ma character varying(16) NOT NULL,
    han date NOT NULL,
    han_don_vi date,
    nguoi_phu_trach_id uuid,
    nguoi_phu_trach character varying(256),
    trang_thai character varying(16) NOT NULL COLLATE pg_catalog."C",
    noi_dung text,
    muc_json jsonb,
    so_chot jsonb,
    chot_luc_utc timestamp without time zone,
    chot_boi_id uuid,
    chot_boi character varying(256),
    phien_ban integer NOT NULL,
    y_kien character varying(2000),
    trinh_luc_utc timestamp without time zone,
    trinh_boi character varying(256),
    duyet_luc_utc timestamp without time zone,
    duyet_boi character varying(256),
    ban_hanh_luc_utc timestamp without time zone,
    ban_hanh_boi character varying(256),
    tep_word_id uuid,
    de_cuong_tep_id uuid,
    de_cuong_ten character varying(255),
    de_cuong_co bigint,
    yeu_cau_chung jsonb,
    giao_luc_utc timestamp without time zone,
    giao_boi character varying(256),
    nguoi_tao character varying(256),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_bao_cao_th_hinh_thuc CHECK (((hinh_thuc)::text = ANY ((ARRAY['mau'::character varying, 'de_cuong'::character varying])::text[]))),
    CONSTRAINT ck_tu_bao_cao_th_trang_thai CHECK (((trang_thai)::text = ANY ((ARRAY['chua_sinh'::character varying, 'cho_bo_sung'::character varying, 'cho_duyet'::character varying, 'cho_ban_hanh'::character varying, 'da_ban_hanh'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_bao_cao_th_phien_ban (
    id uuid NOT NULL,
    bao_cao_th_id uuid NOT NULL,
    so integer NOT NULL,
    noi_dung text,
    muc_json jsonb,
    ghi_chu character varying(500) NOT NULL,
    nguoi_id uuid,
    nguoi character varying(256),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_cai_dat (
    khoa character varying(64) NOT NULL COLLATE pg_catalog."C",
    gia_tri text NOT NULL,
    cap_nhat_luc_utc timestamp without time zone NOT NULL,
    cap_nhat_boi character varying(128)
);

CREATE TABLE tinh_uy.tu_chi_tieu (
    id uuid NOT NULL,
    ma character varying(32) NOT NULL COLLATE pg_catalog."C",
    parent_id uuid,
    nhom_id uuid NOT NULL,
    nhom_phu character varying(128),
    stt character varying(16) NOT NULL COLLATE pg_catalog."C",
    thu_tu integer NOT NULL,
    ten text NOT NULL,
    dvt character varying(64),
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    tinh_chat character varying(16) NOT NULL COLLATE pg_catalog."C",
    kieu_gia_tri character varying(8) NOT NULL COLLATE pg_catalog."C",
    chieu smallint NOT NULL,
    cach_tong_hop character varying(16) NOT NULL COLLATE pg_catalog."C",
    tong_hop_don_vi character varying(16) NOT NULL COLLATE pg_catalog."C",
    thuoc_bieu_01 boolean NOT NULL,
    muc_tieu_nq text,
    muc_tieu_nq_so numeric,
    van_ban_giao jsonb,
    ghi_chu text,
    nguon_goc text,
    hieu_luc_tu date,
    hieu_luc_den date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    deleted_at_utc timestamp without time zone,
    phien_ban integer DEFAULT 1 NOT NULL,
    CONSTRAINT ck_tu_chi_tieu_cach_tong_hop CHECK (((cach_tong_hop)::text = ANY ((ARRAY['tong'::character varying, 'binh_quan'::character varying, 'khong'::character varying])::text[]))),
    CONSTRAINT ck_tu_chi_tieu_chieu CHECK ((chieu = ANY (ARRAY[1, '-1'::integer]))),
    CONSTRAINT ck_tu_chi_tieu_kieu_gia_tri CHECK (((kieu_gia_tri)::text = ANY ((ARRAY['so'::character varying, 'chu'::character varying])::text[]))),
    CONSTRAINT ck_tu_chi_tieu_loai CHECK (((loai)::text = ANY ((ARRAY['chi_tieu'::character varying, 'thanh_phan'::character varying])::text[]))),
    CONSTRAINT ck_tu_chi_tieu_tinh_chat CHECK (((tinh_chat)::text = ANY ((ARRAY['tien_do'::character varying, 'nam_tinh_hinh'::character varying, 'toc_do'::character varying])::text[]))),
    CONSTRAINT ck_tu_chi_tieu_tong_hop_don_vi CHECK (((tong_hop_don_vi)::text = ANY ((ARRAY['tong'::character varying, 'binh_quan'::character varying, 'khong'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_chi_tieu_chu_yeu (
    id uuid NOT NULL,
    nguoi_id uuid NOT NULL,
    pham_vi character varying(300) NOT NULL,
    chi_tieu jsonb NOT NULL,
    nguoi character varying(256),
    cap_nhat_luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_chi_tieu_loai_ky (
    chi_tieu_id uuid NOT NULL,
    loai_ky character varying(8) NOT NULL COLLATE pg_catalog."C",
    CONSTRAINT ck_tu_chi_tieu_loai_ky_loai_ky CHECK (((loai_ky)::text = ANY ((ARRAY['ngay'::character varying, 'tuan'::character varying, 'thang'::character varying, 'quy'::character varying, '6thang'::character varying, '9thang'::character varying, 'nam'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_de_cuong_giao (
    id uuid NOT NULL,
    muc_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    han date NOT NULL
);

CREATE TABLE tinh_uy.tu_de_cuong_muc (
    id uuid NOT NULL,
    bao_cao_th_id uuid NOT NULL,
    ma character varying(32) NOT NULL COLLATE pg_catalog."C",
    tieu_de character varying(500) NOT NULL,
    yeu_cau jsonb,
    thu_tu integer NOT NULL,
    cha_id uuid
);

CREATE TABLE tinh_uy.tu_don_doc (
    id uuid NOT NULL,
    loai character varying(4) NOT NULL COLLATE pg_catalog."C",
    khoa character varying(300) NOT NULL,
    thoi_diem character varying(32) NOT NULL,
    nguoi_id uuid,
    nguoi character varying(256),
    luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_don_doc_loai CHECK (((loai)::text = ANY ((ARRAY['cb'::character varying, 'gs'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_giao_chi_tieu (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    vai_tro character varying(16) NOT NULL COLLATE pg_catalog."C",
    can_bo_id uuid,
    tu_ngay date,
    den_ngay date,
    CONSTRAINT ck_tu_giao_chi_tieu_vai_tro CHECK (((vai_tro)::text = ANY ((ARRAY['chu_tri'::character varying, 'phoi_hop'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_ke_hoach (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    don_vi_id uuid,
    nam integer NOT NULL,
    gia_tri_so numeric,
    gia_tri_chu text,
    van_ban text,
    nguon character varying(16) NOT NULL COLLATE pg_catalog."C",
    hieu_luc_tu_utc timestamp without time zone NOT NULL,
    nguoi_giao character varying(128),
    ghi_chu text,
    CONSTRAINT ck_tu_ke_hoach_gia_tri CHECK (((gia_tri_so IS NOT NULL) OR (gia_tri_chu IS NOT NULL))),
    CONSTRAINT ck_tu_ke_hoach_nguon CHECK (((nguon)::text = ANY ((ARRAY['giao_chi_tieu'::character varying, 'bao_cao_ky'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_ke_hoach_dieu_chinh (
    id uuid NOT NULL,
    chi_tieu_khoa character varying(32) NOT NULL,
    gia_tri numeric NOT NULL,
    van_ban character varying(500) NOT NULL,
    ghi_chu character varying(1000),
    thoi_diem character varying(32) NOT NULL,
    nguoi_id uuid,
    nguoi character varying(256),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_ky (
    ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    id uuid NOT NULL,
    loai_ky character varying(8) NOT NULL COLLATE pg_catalog."C",
    nam integer NOT NULL,
    ten character varying(64) NOT NULL,
    tu_ngay date NOT NULL,
    den_ngay date NOT NULL,
    han_nop_utc timestamp without time zone,
    mo_nhap boolean NOT NULL,
    CONSTRAINT ck_tu_ky_loai_ky CHECK (((loai_ky)::text = ANY ((ARRAY['ngay'::character varying, 'tuan'::character varying, 'thang'::character varying, 'quy'::character varying, '6thang'::character varying, '9thang'::character varying, 'nam'::character varying])::text[]))),
    CONSTRAINT ck_tu_ky_ngay CHECK ((den_ngay >= tu_ngay))
);

CREATE TABLE tinh_uy.tu_lien_ket_stc (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    ma_bieu character varying(40) NOT NULL COLLATE pg_catalog."C",
    dong character varying(128) NOT NULL COLLATE pg_catalog."C",
    cot character varying(128) NOT NULL COLLATE pg_catalog."C",
    he_so numeric NOT NULL,
    loai_ky character varying(64),
    ghi_chu character varying(1000),
    nguoi_sua character varying(128),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_mau_bao_cao (
    id uuid NOT NULL,
    ma character varying(64) NOT NULL COLLATE pg_catalog."C",
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    ten character varying(500) NOT NULL,
    loai_ky character varying(64),
    co_quan character varying(256),
    noi_dung text NOT NULL,
    phien_ban integer NOT NULL,
    nguoi_sua character varying(256),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    xoa_luc_utc timestamp without time zone,
    CONSTRAINT ck_tu_mau_bao_cao_loai CHECK (((loai)::text = ANY ((ARRAY['mau'::character varying, 'excel'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_minh_chung (
    id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    tep_id uuid NOT NULL,
    ten character varying(255) NOT NULL,
    kieu_noi_dung character varying(128) NOT NULL,
    co bigint NOT NULL,
    nguoi_tai_id uuid,
    nguoi_tai character varying(128),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_nhom (
    id uuid NOT NULL,
    parent_id uuid,
    ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    ten character varying(256) NOT NULL,
    thu_tu integer NOT NULL
);

CREATE TABLE tinh_uy.tu_phan_cong_lich_su (
    id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    can_bo_id uuid,
    can_bo character varying(256),
    nguoi_duyet_id uuid,
    nguoi_duyet character varying(256),
    yeu_cau character varying(1000),
    nguoi_giao_id uuid,
    nguoi_giao character varying(256),
    luc_utc timestamp without time zone NOT NULL
);

CREATE TABLE tinh_uy.tu_so_lieu (
    id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    ky_ma character varying(16) NOT NULL COLLATE pg_catalog."C",
    loai_so_lieu character varying(16) NOT NULL COLLATE pg_catalog."C",
    gia_tri_so numeric,
    gia_tri_chu text,
    gia_tri_so_duyet numeric,
    gia_tri_chu_duyet text,
    chi_so_phu jsonb,
    duyet_luc_utc timestamp without time zone,
    tinh_trang character varying(16) NOT NULL COLLATE pg_catalog."C",
    nguon character varying(32) NOT NULL COLLATE pg_catalog."C",
    giai_trinh text,
    nguoi_nhap character varying(128),
    nhap_luc_utc timestamp without time zone NOT NULL,
    loai_so_lieu_duyet character varying(16) COLLATE pg_catalog."C",
    ly_do_tra_lai character varying(2000),
    tra_lai_boi character varying(128),
    tra_lai_luc_utc timestamp without time zone,
    CONSTRAINT ck_tu_so_lieu_loai_so_lieu CHECK (((loai_so_lieu)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_tu_so_lieu_loai_so_lieu_duyet CHECK (((loai_so_lieu_duyet)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_tu_so_lieu_nguon CHECK (((nguon)::text = ANY ((ARRAY['nhap_tay'::character varying, 'tong_hop_phong'::character varying, 'dong_bo_csdl'::character varying, 'uoc_tinh_don_vi'::character varying, 'bao_cao_tinh_uy'::character varying])::text[]))),
    CONSTRAINT ck_tu_so_lieu_tinh_trang CHECK (((tinh_trang)::text = ANY ((ARRAY['da_nhap'::character varying, 'khong_ap_dung'::character varying, 'lay_tu_nguon'::character varying, 'tu_tong_hop'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_so_lieu_lich_su (
    id uuid NOT NULL,
    so_lieu_id uuid NOT NULL,
    bao_cao_id uuid NOT NULL,
    gia_tri_so_cu numeric,
    gia_tri_chu_cu text,
    gia_tri_so_moi numeric,
    gia_tri_chu_moi text,
    loai_so_lieu_cu character varying(16) COLLATE pg_catalog."C",
    loai_so_lieu_moi character varying(16) COLLATE pg_catalog."C",
    nguoi_id uuid,
    nguoi character varying(128),
    luc_utc timestamp without time zone NOT NULL,
    ghi_chu text,
    CONSTRAINT ck_tu_so_lieu_lich_su_loai_cu CHECK (((loai_so_lieu_cu)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[]))),
    CONSTRAINT ck_tu_so_lieu_lich_su_loai_moi CHECK (((loai_so_lieu_moi)::text = ANY ((ARRAY['uoc_tinh'::character varying, 'chinh_thuc'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_thong_bao (
    id uuid NOT NULL,
    loai character varying(32) NOT NULL COLLATE pg_catalog."C",
    tieu_de character varying(500) NOT NULL,
    noi_dung character varying(4000),
    khoa character varying(300),
    ky_ma character varying(16),
    chi_tieu_id uuid,
    du_lieu jsonb,
    nguoi_gui_id uuid,
    nguoi_gui character varying(256),
    thoi_diem character varying(32) NOT NULL,
    luc_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_thong_bao_loai CHECK (((loai)::text = ANY ((ARRAY['don_doc'::character varying, 'nhac_nop'::character varying, 'tra_lai'::character varying, 'dieu_chinh_ke_hoach'::character varying, 'yeu_cau_bo_sung'::character varying, 'giao_muc_de_cuong'::character varying, 'tiep_nhan_bai_nop'::character varying, 'giao_chi_tieu'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_thong_bao_nguoi_nhan (
    id uuid NOT NULL,
    thong_bao_id uuid NOT NULL,
    don_vi_id uuid NOT NULL,
    can_bo_id uuid,
    da_doc_luc_utc timestamp without time zone,
    da_doc_boi_id uuid,
    da_doc_boi character varying(256),
    phan_hoi character varying(2000),
    phan_hoi_luc_utc timestamp without time zone,
    phan_hoi_boi_id uuid,
    phan_hoi_boi character varying(256)
);

CREATE TABLE tinh_uy.tu_van_ban (
    id uuid NOT NULL,
    so_hieu character varying(128) NOT NULL,
    loai character varying(16) NOT NULL COLLATE pg_catalog."C",
    ngay_ban_hanh date,
    trich_yeu character varying(1000) NOT NULL,
    co_quan_ban_hanh character varying(256),
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    CONSTRAINT ck_tu_van_ban_loai CHECK (((loai)::text = ANY ((ARRAY['nq_dai_hoi'::character varying, 'nq_trung_uong'::character varying, 'nq_tinh_uy'::character varying, 'bieu_01'::character varying, 'de_an'::character varying, 'ke_hoach'::character varying, 'khac'::character varying])::text[])))
);

CREATE TABLE tinh_uy.tu_van_ban_chi_tieu (
    van_ban_id uuid NOT NULL,
    chi_tieu_id uuid NOT NULL,
    muc_tieu_so numeric,
    muc_tieu_chu character varying(500),
    thu_tu integer NOT NULL
);


-- ============================================================
-- SCHEMA: xatranyen  (9 tables)
-- ============================================================

CREATE TABLE xatranyen._bk_report_static_20261126 (
    key character varying(32) COLLATE pg_catalog."C",
    "json" text,
    updated_at_utc timestamp without time zone
);

CREATE TABLE xatranyen.report_cell (
    id uuid NOT NULL,
    row_id uuid NOT NULL,
    col_key character varying(160) NOT NULL COLLATE pg_catalog."C",
    num_value numeric(28,6),
    text_value text
);

CREATE TABLE xatranyen.report_cell_change (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    sheet_key character varying(64) NOT NULL,
    version integer NOT NULL,
    row_ref character varying(32) NOT NULL COLLATE pg_catalog."C",
    row_name character varying(120),
    col_key character varying(160) COLLATE pg_catalog."C",
    col_label character varying(240),
    kind character varying(16) NOT NULL,
    old_value text,
    new_value text,
    action character varying(32) NOT NULL,
    user_name character varying(128) NOT NULL,
    user_display character varying(256),
    at_utc timestamp without time zone NOT NULL
);

CREATE TABLE xatranyen.report_form (
    id uuid NOT NULL,
    code character varying(40) NOT NULL COLLATE pg_catalog."C",
    display_code character varying(40) NOT NULL,
    name character varying(1000) NOT NULL,
    dept_code character varying(40) NOT NULL,
    dept_name character varying(256) NOT NULL,
    group_code character varying(40) NOT NULL,
    group_name character varying(1000) NOT NULL,
    unit character varying(64),
    kind character varying(32),
    period_type character varying(16) NOT NULL,
    base_period character varying(16) NOT NULL COLLATE pg_catalog."C",
    allowed_period_types character varying(64),
    is_free boolean NOT NULL,
    formulas_json text,
    carry_json text,
    sort_order integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL,
    cau_hinh_json text,
    cong_thuc_v integer DEFAULT 0 NOT NULL,
    lock_reason text,
    locked_at_utc timestamp without time zone,
    locked_by text,
    ngung_at_utc timestamp without time zone,
    tu_dinh_chinh boolean DEFAULT false NOT NULL,
    hoi_khi_tong_da_duyet boolean DEFAULT false NOT NULL
);

CREATE TABLE xatranyen.report_log (
    id uuid NOT NULL,
    line_hash character varying(64) NOT NULL COLLATE pg_catalog."C",
    file_month character varying(7) NOT NULL COLLATE pg_catalog."C",
    seq bigint NOT NULL,
    ts_utc timestamp without time zone,
    user_name character varying(128),
    sheet_key character varying(64),
    action character varying(32),
    from_version integer,
    to_version integer,
    raw_json text NOT NULL,
    created_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE xatranyen.report_row (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    ordinal integer NOT NULL,
    kind character varying(32),
    level integer,
    extra_json text
);

CREATE TABLE xatranyen.report_sheet (
    id uuid NOT NULL,
    form_id uuid NOT NULL,
    period character varying(16) NOT NULL COLLATE pg_catalog."C",
    current_version integer NOT NULL,
    approved_version integer,
    status character varying(16),
    changed_at_utc timestamp without time zone,
    changed_by character varying(128),
    submitted_version integer,
    submitted_at_utc timestamp without time zone,
    submitted_by character varying(128),
    submitted_to character varying(256),
    approved_at_utc timestamp without time zone,
    approved_by character varying(128),
    returned_at_utc timestamp without time zone,
    returned_by character varying(128),
    note character varying(1000),
    index_order integer,
    index_raw_json text,
    source character varying(128) NOT NULL,
    row_version integer NOT NULL,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE xatranyen.report_static (
    key character varying(32) NOT NULL COLLATE pg_catalog."C",
    "json" text NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

CREATE TABLE xatranyen.report_version (
    id uuid NOT NULL,
    sheet_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot bytea,
    snapshot_sha256 character varying(64),
    in_versions_dir boolean NOT NULL,
    is_live boolean NOT NULL,
    meta_raw_json text,
    meta_order integer,
    at_utc timestamp without time zone,
    by_user character varying(128),
    action character varying(32),
    ngay_so_lieu date,
    created_at_utc timestamp without time zone NOT NULL,
    updated_at_utc timestamp without time zone NOT NULL
);

