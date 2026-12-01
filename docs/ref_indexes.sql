-- INDEXES (260 total)

-- bao_cao_tm.IX_bctm_bao_cao_mau_id
CREATE INDEX "IX_bctm_bao_cao_mau_id" ON bao_cao_tm.bctm_bao_cao USING btree (mau_id);


-- bao_cao_tm.IX_bctm_bao_cao_site_trang_thai
CREATE INDEX "IX_bctm_bao_cao_site_trang_thai" ON bao_cao_tm.bctm_bao_cao USING btree (site, trang_thai);


-- bao_cao_tm.IX_bctm_bao_cao_site_updated_at_utc
CREATE INDEX "IX_bctm_bao_cao_site_updated_at_utc" ON bao_cao_tm.bctm_bao_cao USING btree (site, updated_at_utc);


-- bao_cao_tm.IX_bctm_mau_site_xoa_luc_utc
CREATE INDEX "IX_bctm_mau_site_xoa_luc_utc" ON bao_cao_tm.bctm_mau USING btree (site, xoa_luc_utc);


-- bao_cao_tm.IX_bctm_muc_bao_cao_id_ma
CREATE UNIQUE INDEX "IX_bctm_muc_bao_cao_id_ma" ON bao_cao_tm.bctm_muc USING btree (bao_cao_id, ma);


-- bao_cao_tm.IX_bctm_muc_cha_id
CREATE INDEX "IX_bctm_muc_cha_id" ON bao_cao_tm.bctm_muc USING btree (cha_id);


-- bao_cao_tm.IX_bctm_muc_tep_muc_id
CREATE INDEX "IX_bctm_muc_tep_muc_id" ON bao_cao_tm.bctm_muc_tep USING btree (muc_id);


-- bao_cao_tm.IX_bctm_phien_ban_bao_cao_id_so
CREATE UNIQUE INDEX "IX_bctm_phien_ban_bao_cao_id_so" ON bao_cao_tm.bctm_phien_ban USING btree (bao_cao_id, so);


-- ioc_dean_xhcn.IX_de_an_nhat_ky_luc_utc
CREATE INDEX "IX_de_an_nhat_ky_luc_utc" ON ioc_dean_xhcn.de_an_nhat_ky USING btree (luc_utc);


-- ioc_dean_xhcn.IX_de_an_nhat_ky_ma_nv_luc_utc
CREATE INDEX "IX_de_an_nhat_ky_ma_nv_luc_utc" ON ioc_dean_xhcn.de_an_nhat_ky USING btree (ma_nv, luc_utc);


-- ioc_dean_xhcn.IX_de_an_phan_quyen_loai_doi_tuong_khoa_doi_tuong_vai_tro
CREATE UNIQUE INDEX "IX_de_an_phan_quyen_loai_doi_tuong_khoa_doi_tuong_vai_tro" ON ioc_dean_xhcn.de_an_phan_quyen USING btree (loai_doi_tuong, khoa_doi_tuong, vai_tro);


-- ioc_dean_xhcn.IX_de_an_y_kien_ma_nv_luc_utc
CREATE INDEX "IX_de_an_y_kien_ma_nv_luc_utc" ON ioc_dean_xhcn.de_an_y_kien USING btree (ma_nv, luc_utc);


-- ioc_dean_xhcn.IX_xh_bao_cao_ky_ma
CREATE INDEX "IX_xh_bao_cao_ky_ma" ON ioc_dean_xhcn.xh_bao_cao USING btree (ky_ma);


-- ioc_dean_xhcn.IX_xh_bao_cao_lich_su_loai_ma_phan_ky_ma_luc_utc
CREATE INDEX "IX_xh_bao_cao_lich_su_loai_ma_phan_ky_ma_luc_utc" ON ioc_dean_xhcn.xh_bao_cao_lich_su USING btree (loai, ma, phan, ky_ma, luc_utc);


-- ioc_dean_xhcn.IX_xh_bao_cao_loai_ma_phan_ky_ma
CREATE UNIQUE INDEX "IX_xh_bao_cao_loai_ma_phan_ky_ma" ON ioc_dean_xhcn.xh_bao_cao USING btree (loai, ma, phan, ky_ma);


-- ioc_dean_xhcn.IX_xh_don_doc_ky_ma_loai_ma
CREATE INDEX "IX_xh_don_doc_ky_ma_loai_ma" ON ioc_dean_xhcn.xh_don_doc USING btree (ky_ma, loai, ma);


-- ioc_dean_xhcn.IX_xh_don_doc_ma_cq_nhan_luc_utc
CREATE INDEX "IX_xh_don_doc_ma_cq_nhan_luc_utc" ON ioc_dean_xhcn.xh_don_doc USING btree (ma_cq_nhan, luc_utc);


-- ioc_dean_xhcn.IX_xh_ke_hoach_lich_su_tt_dia_ban_luc_utc
CREATE INDEX "IX_xh_ke_hoach_lich_su_tt_dia_ban_luc_utc" ON ioc_dean_xhcn.xh_ke_hoach_lich_su USING btree (tt, dia_ban, luc_utc);


-- ioc_dean_xhcn.IX_xh_ke_hoach_tt_dia_ban_nam
CREATE UNIQUE INDEX "IX_xh_ke_hoach_tt_dia_ban_nam" ON ioc_dean_xhcn.xh_ke_hoach USING btree (tt, dia_ban, nam);


-- ioc_dean_xhcn.IX_xh_moc_ma_nv_thu_tu
CREATE UNIQUE INDEX "IX_xh_moc_ma_nv_thu_tu" ON ioc_dean_xhcn.xh_moc USING btree (ma_nv, thu_tu);


-- ioc_dieu_hanh.IX_asxh_cau_hinh_ma_co_quan
CREATE UNIQUE INDEX "IX_asxh_cau_hinh_ma_co_quan" ON ioc_dieu_hanh.asxh_cau_hinh USING btree (ma_co_quan);


-- ioc_dieu_hanh.IX_asxh_dong_ma_co_quan_don_vi_chuan
CREATE INDEX "IX_asxh_dong_ma_co_quan_don_vi_chuan" ON ioc_dieu_hanh.asxh_dong USING btree (ma_co_quan, don_vi_chuan);


-- ioc_dieu_hanh.IX_asxh_dong_tep_id_stt
CREATE INDEX "IX_asxh_dong_tep_id_stt" ON ioc_dieu_hanh.asxh_dong USING btree (tep_id, stt);


-- ioc_dieu_hanh.IX_asxh_tep_ma_co_quan_loai
CREATE INDEX "IX_asxh_tep_ma_co_quan_loai" ON ioc_dieu_hanh.asxh_tep USING btree (ma_co_quan, loai);


-- ioc_dieu_hanh.IX_asxh_tep_ma_co_quan_ma_tep
CREATE UNIQUE INDEX "IX_asxh_tep_ma_co_quan_ma_tep" ON ioc_dieu_hanh.asxh_tep USING btree (ma_co_quan, ma_tep);


-- ioc_dieu_hanh.IX_cap_xa_thiet_lap_ma_co_quan
CREATE UNIQUE INDEX "IX_cap_xa_thiet_lap_ma_co_quan" ON ioc_dieu_hanh.cap_xa_thiet_lap USING btree (ma_co_quan);


-- ioc_dieu_hanh.IX_danh_muc_ma_co_quan_loai_ma
CREATE UNIQUE INDEX "IX_danh_muc_ma_co_quan_loai_ma" ON ioc_dieu_hanh.danh_muc USING btree (ma_co_quan, loai, ma);


-- ioc_dieu_hanh.IX_nhiem_vu_ma_co_quan_ngay_giao
CREATE INDEX "IX_nhiem_vu_ma_co_quan_ngay_giao" ON ioc_dieu_hanh.nhiem_vu USING btree (ma_co_quan, ngay_giao);


-- ioc_dieu_hanh.IX_nhiem_vu_ma_co_quan_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_nhiem_vu_ma_co_quan_nguon_ma_nguon" ON ioc_dieu_hanh.nhiem_vu USING btree (ma_co_quan, nguon, ma_nguon);


-- ioc_dieu_hanh.IX_nhiem_vu_tep_ma_co_quan_ma_nhiem_vu
CREATE INDEX "IX_nhiem_vu_tep_ma_co_quan_ma_nhiem_vu" ON ioc_dieu_hanh.nhiem_vu_tep USING btree (ma_co_quan, ma_nhiem_vu);


-- ioc_dieu_hanh.IX_nhiem_vu_tep_ma_co_quan_ma_tep
CREATE UNIQUE INDEX "IX_nhiem_vu_tep_ma_co_quan_ma_tep" ON ioc_dieu_hanh.nhiem_vu_tep USING btree (ma_co_quan, ma_tep);


-- ioc_dieu_hanh.IX_phan_anh_ma_co_quan_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_phan_anh_ma_co_quan_nguon_ma_nguon" ON ioc_dieu_hanh.phan_anh USING btree (ma_co_quan, nguon, ma_nguon);


-- ioc_dieu_hanh.IX_phan_anh_ma_co_quan_thoi_diem_tiep_nhan_utc
CREATE INDEX "IX_phan_anh_ma_co_quan_thoi_diem_tiep_nhan_utc" ON ioc_dieu_hanh.phan_anh USING btree (ma_co_quan, thoi_diem_tiep_nhan_utc);


-- ioc_phuonglaocai_bieu.IX_dong_bo_log_luc_utc
CREATE INDEX "IX_dong_bo_log_luc_utc" ON ioc_phuonglaocai_bieu.dong_bo_log USING btree (luc_utc);


-- ioc_phuonglaocai_bieu.IX_phan_anh_da_xoa_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_phan_anh_da_xoa_nguon_ma_nguon" ON ioc_phuonglaocai_bieu.phan_anh_da_xoa USING btree (nguon, ma_nguon);


-- ioc_phuonglaocai_bieu.IX_phan_anh_hien_truong_ngay_tiep_nhan
CREATE INDEX "IX_phan_anh_hien_truong_ngay_tiep_nhan" ON ioc_phuonglaocai_bieu.phan_anh_hien_truong USING btree (ngay_tiep_nhan);


-- ioc_phuonglaocai_bieu.IX_phan_anh_hien_truong_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_phan_anh_hien_truong_nguon_ma_nguon" ON ioc_phuonglaocai_bieu.phan_anh_hien_truong USING btree (nguon, ma_nguon);


-- ioc_stc_bieu.ix_cd_cau_doan
CREATE INDEX ix_cd_cau_doan ON ioc_stc_bieu.cd_cau USING btree (doan_id);


-- ioc_stc_bieu.ix_cd_cau_tuyen
CREATE INDEX ix_cd_cau_tuyen ON ioc_stc_bieu.cd_cau USING btree (tuyen_id);


-- ioc_stc_bieu.ix_cd_doan_tuyen_tuyen
CREATE INDEX ix_cd_doan_tuyen_tuyen ON ioc_stc_bieu.cd_doan_tuyen USING btree (tuyen_id);


-- ioc_stc_bieu.ix_tsc_bien_dong_loai
CREATE INDEX ix_tsc_bien_dong_loai ON ioc_stc_bieu.tsc_bien_dong USING btree (loai_bien_dong);


-- ioc_stc_bieu.ix_tsc_bien_dong_ts
CREATE INDEX ix_tsc_bien_dong_ts ON ioc_stc_bieu.tsc_bien_dong USING btree (parent_ma_tai_san);


-- ioc_stc_bieu.ix_tsc_hmkh_ts
CREATE INDEX ix_tsc_hmkh_ts ON ioc_stc_bieu.tsc_hao_mon_khau_hao USING btree (parent_ma_tai_san);


-- ioc_stc_bieu.ix_tsc_kiem_ke_ts
CREATE INDEX ix_tsc_kiem_ke_ts ON ioc_stc_bieu.tsc_kiem_ke USING btree (parent_ma_tai_san);


-- ioc_stc_bieu.ix_tsc_tai_san_don_vi
CREATE INDEX ix_tsc_tai_san_don_vi ON ioc_stc_bieu.tsc_tai_san USING btree (thong_tin_chung_ma_don_vi);


-- ioc_stc_bieu.ix_tsc_tai_san_loai
CREATE INDEX ix_tsc_tai_san_loai ON ioc_stc_bieu.tsc_tai_san USING btree (thong_tin_chung_ma_loai_tai_san);


-- ioc_stc_bieu.ix_tsc_tai_san_ma
CREATE INDEX ix_tsc_tai_san_ma ON ioc_stc_bieu.tsc_tai_san USING btree (ma_tai_san);


-- ioc_xatranyen_bieu.IX_canh_bao_mo_ma_quy_tac_khoa
CREATE UNIQUE INDEX "IX_canh_bao_mo_ma_quy_tac_khoa" ON ioc_xatranyen_bieu.canh_bao_mo USING btree (ma_quy_tac, khoa) WHERE (dong_utc IS NULL);


-- ioc_xatranyen_bieu.IX_canh_bao_mo_phat_sinh_utc
CREATE INDEX "IX_canh_bao_mo_phat_sinh_utc" ON ioc_xatranyen_bieu.canh_bao_mo USING btree (phat_sinh_utc);


-- ioc_xatranyen_bieu.IX_canh_bao_quy_tac_phan_he
CREATE INDEX "IX_canh_bao_quy_tac_phan_he" ON ioc_xatranyen_bieu.canh_bao_quy_tac USING btree (phan_he);


-- ioc_xatranyen_bieu.IX_dong_bo_log_luc_utc
CREATE INDEX "IX_dong_bo_log_luc_utc" ON ioc_xatranyen_bieu.dong_bo_log USING btree (luc_utc);


-- ioc_xatranyen_bieu.IX_nguon_ngoai_so_loai_do_luc_utc
CREATE UNIQUE INDEX "IX_nguon_ngoai_so_loai_do_luc_utc" ON ioc_xatranyen_bieu.nguon_ngoai_so USING btree (loai, do_luc_utc);


-- ioc_xatranyen_bieu.IX_phan_anh_da_xoa_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_phan_anh_da_xoa_nguon_ma_nguon" ON ioc_xatranyen_bieu.phan_anh_da_xoa USING btree (nguon, ma_nguon);


-- ioc_xatranyen_bieu.IX_phan_anh_hien_truong_ngay_tiep_nhan
CREATE INDEX "IX_phan_anh_hien_truong_ngay_tiep_nhan" ON ioc_xatranyen_bieu.phan_anh_hien_truong USING btree (ngay_tiep_nhan);


-- ioc_xatranyen_bieu.IX_phan_anh_hien_truong_nguon_ma_nguon
CREATE UNIQUE INDEX "IX_phan_anh_hien_truong_nguon_ma_nguon" ON ioc_xatranyen_bieu.phan_anh_hien_truong USING btree (nguon, ma_nguon);


-- khcnbc.report_cell_change_sheet_id_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_at_utc_idx ON khcnbc.report_cell_change USING btree (sheet_id, at_utc DESC);


-- khcnbc.report_cell_change_sheet_id_row_ref_col_key_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_row_ref_col_key_at_utc_idx ON khcnbc.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- khcnbc.report_cell_change_user_name_at_utc_idx
CREATE INDEX report_cell_change_user_name_at_utc_idx ON khcnbc.report_cell_change USING btree (user_name, at_utc DESC);


-- khcnbc.report_cell_row_id_col_key_idx
CREATE UNIQUE INDEX report_cell_row_id_col_key_idx ON khcnbc.report_cell USING btree (row_id, col_key);


-- khcnbc.report_form_code_idx
CREATE UNIQUE INDEX report_form_code_idx ON khcnbc.report_form USING btree (code);


-- khcnbc.report_log_file_month_ts_utc_seq_idx
CREATE INDEX report_log_file_month_ts_utc_seq_idx ON khcnbc.report_log USING btree (file_month, ts_utc, seq);


-- khcnbc.report_log_line_hash_idx
CREATE UNIQUE INDEX report_log_line_hash_idx ON khcnbc.report_log USING btree (line_hash);


-- khcnbc.report_log_sheet_key_ts_utc_idx
CREATE INDEX report_log_sheet_key_ts_utc_idx ON khcnbc.report_log USING btree (sheet_key, ts_utc);


-- khcnbc.report_row_sheet_id_version_ordinal_idx
CREATE UNIQUE INDEX report_row_sheet_id_version_ordinal_idx ON khcnbc.report_row USING btree (sheet_id, version, ordinal);


-- khcnbc.report_sheet_form_id_period_idx
CREATE UNIQUE INDEX report_sheet_form_id_period_idx ON khcnbc.report_sheet USING btree (form_id, period);


-- khcnbc.report_version_sheet_id_version_idx
CREATE UNIQUE INDEX report_version_sheet_id_version_idx ON khcnbc.report_version USING btree (sheet_id, version);


-- phuonglaocai.report_cell_change_sheet_id_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_at_utc_idx ON phuonglaocai.report_cell_change USING btree (sheet_id, at_utc DESC);


-- phuonglaocai.report_cell_change_sheet_id_row_ref_col_key_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_row_ref_col_key_at_utc_idx ON phuonglaocai.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- phuonglaocai.report_cell_change_user_name_at_utc_idx
CREATE INDEX report_cell_change_user_name_at_utc_idx ON phuonglaocai.report_cell_change USING btree (user_name, at_utc DESC);


-- phuonglaocai.report_cell_row_id_col_key_idx
CREATE UNIQUE INDEX report_cell_row_id_col_key_idx ON phuonglaocai.report_cell USING btree (row_id, col_key);


-- phuonglaocai.report_form_code_idx
CREATE UNIQUE INDEX report_form_code_idx ON phuonglaocai.report_form USING btree (code);


-- phuonglaocai.report_log_file_month_ts_utc_seq_idx
CREATE INDEX report_log_file_month_ts_utc_seq_idx ON phuonglaocai.report_log USING btree (file_month, ts_utc, seq);


-- phuonglaocai.report_log_line_hash_idx
CREATE UNIQUE INDEX report_log_line_hash_idx ON phuonglaocai.report_log USING btree (line_hash);


-- phuonglaocai.report_log_sheet_key_ts_utc_idx
CREATE INDEX report_log_sheet_key_ts_utc_idx ON phuonglaocai.report_log USING btree (sheet_key, ts_utc);


-- phuonglaocai.report_row_sheet_id_version_ordinal_idx
CREATE UNIQUE INDEX report_row_sheet_id_version_ordinal_idx ON phuonglaocai.report_row USING btree (sheet_id, version, ordinal);


-- phuonglaocai.report_sheet_form_id_period_idx
CREATE UNIQUE INDEX report_sheet_form_id_period_idx ON phuonglaocai.report_sheet USING btree (form_id, period);


-- phuonglaocai.report_version_sheet_id_version_idx
CREATE UNIQUE INDEX report_version_sheet_id_version_idx ON phuonglaocai.report_version USING btree (sheet_id, version);


-- public.EmailIndex
CREATE INDEX "EmailIndex" ON public."AspNetUsers" USING btree ("NormalizedEmail");


-- public.IX_AspNetRoleClaims_RoleId
CREATE INDEX "IX_AspNetRoleClaims_RoleId" ON public."AspNetRoleClaims" USING btree ("RoleId");


-- public.IX_AspNetUserClaims_UserId
CREATE INDEX "IX_AspNetUserClaims_UserId" ON public."AspNetUserClaims" USING btree ("UserId");


-- public.IX_AspNetUserLogins_UserId
CREATE INDEX "IX_AspNetUserLogins_UserId" ON public."AspNetUserLogins" USING btree ("UserId");


-- public.IX_AspNetUserRoles_RoleId
CREATE INDEX "IX_AspNetUserRoles_RoleId" ON public."AspNetUserRoles" USING btree ("RoleId");


-- public.IX_AspNetUsers_permission_group_code
CREATE INDEX "IX_AspNetUsers_permission_group_code" ON public."AspNetUsers" USING btree (tenant_id, permission_group_code);


-- public.IX_AspNetUsers_search_text
CREATE INDEX "IX_AspNetUsers_search_text" ON public."AspNetUsers" USING btree (search_text);


-- public.IX_AspNetUsers_tenant_email
CREATE INDEX "IX_AspNetUsers_tenant_email" ON public."AspNetUsers" USING btree (tenant_id, "NormalizedEmail");


-- public.IX_AspNetUsers_tenant_id_external_ref
CREATE UNIQUE INDEX "IX_AspNetUsers_tenant_id_external_ref" ON public."AspNetUsers" USING btree (tenant_id, external_ref);


-- public.IX_AspNetUsers_tenant_user_name
CREATE UNIQUE INDEX "IX_AspNetUsers_tenant_user_name" ON public."AspNetUsers" USING btree (tenant_id, "NormalizedUserName");


-- public.IX_access_daily_kind_day
CREATE INDEX "IX_access_daily_kind_day" ON public.access_daily USING btree (kind, day);


-- public.IX_app_log_level_timestamp
CREATE INDEX "IX_app_log_level_timestamp" ON public.app_log USING btree (level, timestamp_utc DESC);


-- public.IX_app_log_timestamp
CREATE INDEX "IX_app_log_timestamp" ON public.app_log USING btree (timestamp_utc DESC);


-- public.IX_app_log_trace_id
CREATE INDEX "IX_app_log_trace_id" ON public.app_log USING btree (trace_id);


-- public.IX_audit_record_tenant_id_action_created_at_utc
CREATE INDEX "IX_audit_record_tenant_id_action_created_at_utc" ON public.audit_record USING btree (tenant_id, action, created_at_utc);


-- public.IX_audit_record_tenant_id_actor_user_id
CREATE INDEX "IX_audit_record_tenant_id_actor_user_id" ON public.audit_record USING btree (tenant_id, actor_user_id);


-- public.IX_audit_record_tenant_id_created_at_utc_id
CREATE INDEX "IX_audit_record_tenant_id_created_at_utc_id" ON public.audit_record USING btree (tenant_id, created_at_utc, id);


-- public.IX_audit_record_tenant_id_scope_store_created_at_utc
CREATE INDEX "IX_audit_record_tenant_id_scope_store_created_at_utc" ON public.audit_record USING btree (tenant_id, scope_store, created_at_utc);


-- public.IX_auth_session_active
CREATE INDEX "IX_auth_session_active" ON public.auth_session USING btree (revoked_at_utc, expires_at_utc, created_at_utc);


-- public.IX_auth_session_idp_sub
CREATE INDEX "IX_auth_session_idp_sub" ON public.auth_session USING btree (idp_sub);


-- public.IX_auth_session_previous_refresh_hash
CREATE INDEX "IX_auth_session_previous_refresh_hash" ON public.auth_session USING btree (previous_refresh_hash);


-- public.IX_auth_session_refresh_hash
CREATE INDEX "IX_auth_session_refresh_hash" ON public.auth_session USING btree (refresh_hash);


-- public.IX_auth_session_user_id
CREATE INDEX "IX_auth_session_user_id" ON public.auth_session USING btree (user_id);


-- public.IX_background_job_run_name_started
CREATE INDEX "IX_background_job_run_name_started" ON public.background_job_run USING btree (job_name, started_at_utc DESC);


-- public.IX_dl_ban_ghi_slug_loai_ma
CREATE UNIQUE INDEX "IX_dl_ban_ghi_slug_loai_ma" ON public.dl_ban_ghi USING btree (slug, loai, ma);


-- public.IX_dl_bo_slug_bo
CREATE UNIQUE INDEX "IX_dl_bo_slug_bo" ON public.dl_bo USING btree (slug, bo);


-- public.IX_dl_canh_bao_slug_ma
CREATE UNIQUE INDEX "IX_dl_canh_bao_slug_ma" ON public.dl_canh_bao USING btree (slug, ma);


-- public.IX_dl_chi_tieu_slug_ma
CREATE UNIQUE INDEX "IX_dl_chi_tieu_slug_ma" ON public.dl_chi_tieu USING btree (slug, ma);


-- public.IX_dl_don_vi_slug_ma
CREATE UNIQUE INDEX "IX_dl_don_vi_slug_ma" ON public.dl_don_vi USING btree (slug, ma);


-- public.IX_ioc_so_lieu_trang_ghi_de_slug_bo
CREATE UNIQUE INDEX "IX_ioc_so_lieu_trang_ghi_de_slug_bo" ON public.ioc_so_lieu_trang_ghi_de USING btree (slug, bo);


-- public.IX_ioc_so_lieu_trang_lich_su_slug_bo_phien_ban
CREATE UNIQUE INDEX "IX_ioc_so_lieu_trang_lich_su_slug_bo_phien_ban" ON public.ioc_so_lieu_trang_lich_su USING btree (slug, bo, phien_ban);


-- public.IX_ioc_so_lieu_trang_lien_ket_lich_su_slug_bo_phien_ban
CREATE UNIQUE INDEX "IX_ioc_so_lieu_trang_lien_ket_lich_su_slug_bo_phien_ban" ON public.ioc_so_lieu_trang_lien_ket_lich_su USING btree (slug, bo, phien_ban);


-- public.IX_ioc_so_lieu_trang_lien_ket_slug_bo
CREATE UNIQUE INDEX "IX_ioc_so_lieu_trang_lien_ket_slug_bo" ON public.ioc_so_lieu_trang_lien_ket USING btree (slug, bo);


-- public.IX_org_position_tenant_id_code
CREATE UNIQUE INDEX "IX_org_position_tenant_id_code" ON public.org_position USING btree (tenant_id, code);


-- public.IX_org_title_tenant_id_code
CREATE UNIQUE INDEX "IX_org_title_tenant_id_code" ON public.org_title USING btree (tenant_id, code);


-- public.IX_org_unit_admin_unit
CREATE INDEX "IX_org_unit_admin_unit" ON public.org_unit_admin USING btree (org_unit_id);


-- public.IX_org_unit_tenant_id_code
CREATE UNIQUE INDEX "IX_org_unit_tenant_id_code" ON public.org_unit USING btree (tenant_id, code);


-- public.IX_org_unit_tenant_id_parent_id
CREATE INDEX "IX_org_unit_tenant_id_parent_id" ON public.org_unit USING btree (tenant_id, parent_id);


-- public.IX_platform_file_chu_pham_vi
CREATE INDEX "IX_platform_file_chu_pham_vi" ON public.platform_file USING btree (chu_so_huu, pham_vi);


-- public.IX_platform_tenant_code
CREATE UNIQUE INDEX "IX_platform_tenant_code" ON public.platform_tenant USING btree (code);


-- public.IX_report_bc_flow_kho_khoa
CREATE UNIQUE INDEX "IX_report_bc_flow_kho_khoa" ON public.report_bc_flow USING btree (kho, khoa);


-- public.IX_report_cell_change_sheet_id_at_utc
CREATE INDEX "IX_report_cell_change_sheet_id_at_utc" ON public.report_cell_change USING btree (sheet_id, at_utc DESC);


-- public.IX_report_cell_change_sheet_id_row_ref_col_key_at_utc
CREATE INDEX "IX_report_cell_change_sheet_id_row_ref_col_key_at_utc" ON public.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- public.IX_report_cell_change_user_name_at_utc
CREATE INDEX "IX_report_cell_change_user_name_at_utc" ON public.report_cell_change USING btree (user_name, at_utc DESC);


-- public.IX_report_cell_row_id_col_key
CREATE UNIQUE INDEX "IX_report_cell_row_id_col_key" ON public.report_cell USING btree (row_id, col_key);


-- public.IX_report_chuoi_duyet_kho_goc_code_keo_theo_code
CREATE UNIQUE INDEX "IX_report_chuoi_duyet_kho_goc_code_keo_theo_code" ON public.report_chuoi_duyet USING btree (kho, goc_code, keo_theo_code);


-- public.IX_report_datasource_name
CREATE UNIQUE INDEX "IX_report_datasource_name" ON public.report_datasource USING btree (name);


-- public.IX_report_form_acl_kho_form_code_user_name_quyen_cap_them
CREATE UNIQUE INDEX "IX_report_form_acl_kho_form_code_user_name_quyen_cap_them" ON public.report_form_acl USING btree (kho, form_code, user_name, quyen, cap_them);


-- public.IX_report_form_acl_user_name
CREATE INDEX "IX_report_form_acl_user_name" ON public.report_form_acl USING btree (user_name);


-- public.IX_report_form_code
CREATE UNIQUE INDEX "IX_report_form_code" ON public.report_form USING btree (code);


-- public.IX_report_form_config_kho_form_code_version
CREATE UNIQUE INDEX "IX_report_form_config_kho_form_code_version" ON public.report_form_config USING btree (kho, form_code, version);


-- public.IX_report_form_phien_ban_kho_form_code_phien_ban
CREATE UNIQUE INDEX "IX_report_form_phien_ban_kho_form_code_phien_ban" ON public.report_form_phien_ban USING btree (kho, form_code, phien_ban);


-- public.IX_report_form_query_datasource_id
CREATE INDEX "IX_report_form_query_datasource_id" ON public.report_form_query USING btree (datasource_id);


-- public.IX_report_form_query_kho_form_code
CREATE UNIQUE INDEX "IX_report_form_query_kho_form_code" ON public.report_form_query USING btree (kho, form_code);


-- public.IX_report_form_target_datasource_id
CREATE INDEX "IX_report_form_target_datasource_id" ON public.report_form_target USING btree (datasource_id);


-- public.IX_report_form_target_kho_form_code
CREATE UNIQUE INDEX "IX_report_form_target_kho_form_code" ON public.report_form_target USING btree (kho, form_code);


-- public.IX_report_han_nop_kho_ma_bieu
CREATE UNIQUE INDEX "IX_report_han_nop_kho_ma_bieu" ON public.report_han_nop USING btree (kho, ma_bieu);


-- public.IX_report_log_file_month_ts_utc_seq
CREATE INDEX "IX_report_log_file_month_ts_utc_seq" ON public.report_log USING btree (file_month, ts_utc, seq);


-- public.IX_report_log_line_hash
CREATE UNIQUE INDEX "IX_report_log_line_hash" ON public.report_log USING btree (line_hash);


-- public.IX_report_log_sheet_key_ts_utc
CREATE INDEX "IX_report_log_sheet_key_ts_utc" ON public.report_log USING btree (sheet_key, ts_utc);


-- public.IX_report_query_run_kho_form_code_period_phong_at_utc
CREATE INDEX "IX_report_query_run_kho_form_code_period_phong_at_utc" ON public.report_query_run USING btree (kho, form_code, period, phong, at_utc);


-- public.IX_report_row_sheet_id_version_ordinal
CREATE UNIQUE INDEX "IX_report_row_sheet_id_version_ordinal" ON public.report_row USING btree (sheet_id, version, ordinal);


-- public.IX_report_sheet_form_id_period
CREATE UNIQUE INDEX "IX_report_sheet_form_id_period" ON public.report_sheet USING btree (form_id, period);


-- public.IX_report_target_log_kho_form_code_at_utc
CREATE INDEX "IX_report_target_log_kho_form_code_at_utc" ON public.report_target_log USING btree (kho, form_code, at_utc);


-- public.IX_report_version_sheet_id_version
CREATE UNIQUE INDEX "IX_report_version_sheet_id_version" ON public.report_version USING btree (sheet_id, version);


-- public.IX_report_workflow_assignment_kho_scope
CREATE UNIQUE INDEX "IX_report_workflow_assignment_kho_scope" ON public.report_workflow_assignment USING btree (kho, scope);


-- public.IX_report_workflow_assignment_workflow_id
CREATE INDEX "IX_report_workflow_assignment_workflow_id" ON public.report_workflow_assignment USING btree (workflow_id);


-- public.IX_report_workflow_kho
CREATE INDEX "IX_report_workflow_kho" ON public.report_workflow USING btree (kho);


-- public.IX_user_org_unit_tenant_id_user_id_org_unit_id
CREATE UNIQUE INDEX "IX_user_org_unit_tenant_id_user_id_org_unit_id" ON public.user_org_unit USING btree (tenant_id, user_id, org_unit_id);


-- public.RoleNameIndex
CREATE UNIQUE INDEX "RoleNameIndex" ON public."AspNetRoles" USING btree ("NormalizedName");


-- public.UX_ioc_permission_group_root_org_unit_id
CREATE UNIQUE INDEX "UX_ioc_permission_group_root_org_unit_id" ON public.ioc_permission_group USING btree (root_org_unit_id) WHERE (root_org_unit_id IS NOT NULL);


-- public.UX_ioc_xa_ma_dvhc
CREATE UNIQUE INDEX "UX_ioc_xa_ma_dvhc" ON public.ioc_xa USING btree (ma_dvhc) WHERE (ma_dvhc IS NOT NULL);


-- public.UX_ioc_xa_route_goc
CREATE UNIQUE INDEX "UX_ioc_xa_route_goc" ON public.ioc_xa USING btree (route_goc);


-- public.UX_org_unit_admin_user_unit
CREATE UNIQUE INDEX "UX_org_unit_admin_user_unit" ON public.org_unit_admin USING btree (tenant_id, user_id, org_unit_id);


-- public.UserNameIndex
CREATE INDEX "UserNameIndex" ON public."AspNetUsers" USING btree ("NormalizedUserName");


-- public.ix_dl_phieu_slug_tao_luc
CREATE INDEX ix_dl_phieu_slug_tao_luc ON public.dl_phieu USING btree (slug, tao_luc DESC);


-- public.ix_khcn_nhat_ky_luc
CREATE INDEX ix_khcn_nhat_ky_luc ON public.khcn_nhat_ky USING btree (luc);


-- public.ix_ttcntt_nhat_ky_luc
CREATE INDEX ix_ttcntt_nhat_ky_luc ON public.ttcntt_nhat_ky USING btree (luc);


-- public.ux_dl_gia_tri_co_don_vi
CREATE UNIQUE INDEX ux_dl_gia_tri_co_don_vi ON public.dl_gia_tri USING btree (slug, ma_chi_tieu, ma_don_vi, ky) WHERE (ma_don_vi IS NOT NULL);


-- public.ux_dl_gia_tri_khong_don_vi
CREATE UNIQUE INDEX ux_dl_gia_tri_khong_don_vi ON public.dl_gia_tri USING btree (slug, ma_chi_tieu, ky) WHERE (ma_don_vi IS NULL);


-- skhcn.IX_bieu_ma_bieu_nam
CREATE UNIQUE INDEX "IX_bieu_ma_bieu_nam" ON skhcn.bieu USING btree (ma_bieu, nam);


-- skhcn.IX_chi_tieu_ma
CREATE UNIQUE INDEX "IX_chi_tieu_ma" ON skhcn.chi_tieu USING btree (ma);


-- skhcn.IX_chi_tieu_nhom_id
CREATE INDEX "IX_chi_tieu_nhom_id" ON skhcn.chi_tieu USING btree (nhom_id);


-- skhcn.IX_ke_hoach_chi_tieu_id_nam_ky
CREATE UNIQUE INDEX "IX_ke_hoach_chi_tieu_id_nam_ky" ON skhcn.ke_hoach USING btree (chi_tieu_id, nam, ky);


-- skhcn.IX_ke_hoach_lich_su_chi_tieu_id_luc_utc
CREATE INDEX "IX_ke_hoach_lich_su_chi_tieu_id_luc_utc" ON skhcn.ke_hoach_lich_su USING btree (chi_tieu_id, luc_utc);


-- skhcn.IX_minh_chung_chi_tieu_id_ky_ma
CREATE INDEX "IX_minh_chung_chi_tieu_id_ky_ma" ON skhcn.minh_chung USING btree (chi_tieu_id, ky_ma);


-- skhcn.IX_nhom_ma
CREATE UNIQUE INDEX "IX_nhom_ma" ON skhcn.nhom USING btree (ma);


-- skhcn.IX_phan_cong_chi_tieu_id_vai_tro
CREATE INDEX "IX_phan_cong_chi_tieu_id_vai_tro" ON skhcn.phan_cong USING btree (chi_tieu_id, vai_tro);


-- skhcn.IX_phan_cong_tai_khoan_vai_tro
CREATE INDEX "IX_phan_cong_tai_khoan_vai_tro" ON skhcn.phan_cong USING btree (tai_khoan, vai_tro);


-- skhcn.IX_so_lieu_chi_tieu_id_ky_ma
CREATE UNIQUE INDEX "IX_so_lieu_chi_tieu_id_ky_ma" ON skhcn.so_lieu USING btree (chi_tieu_id, ky_ma);


-- skhcn.IX_so_lieu_ky_ma_trang_thai
CREATE INDEX "IX_so_lieu_ky_ma_trang_thai" ON skhcn.so_lieu USING btree (ky_ma, trang_thai);


-- skhcn.IX_so_lieu_lich_su_chi_tieu_id_luc_utc
CREATE INDEX "IX_so_lieu_lich_su_chi_tieu_id_luc_utc" ON skhcn.so_lieu_lich_su USING btree (chi_tieu_id, luc_utc);


-- skhcn.IX_thong_bao_nguoi_gui_luc_utc
CREATE INDEX "IX_thong_bao_nguoi_gui_luc_utc" ON skhcn.thong_bao USING btree (nguoi_gui, luc_utc);


-- skhcn.IX_thong_bao_nguoi_nhan_tai_khoan_da_doc_luc_utc
CREATE INDEX "IX_thong_bao_nguoi_nhan_tai_khoan_da_doc_luc_utc" ON skhcn.thong_bao_nguoi_nhan USING btree (tai_khoan, da_doc_luc_utc);


-- skhcn.IX_thong_bao_nguoi_nhan_thong_bao_id_tai_khoan
CREATE UNIQUE INDEX "IX_thong_bao_nguoi_nhan_thong_bao_id_tai_khoan" ON skhcn.thong_bao_nguoi_nhan USING btree (thong_bao_id, tai_khoan);


-- skhcn.ux_phan_cong_mot_nguoi_duyet
CREATE UNIQUE INDEX ux_phan_cong_mot_nguoi_duyet ON skhcn.phan_cong USING btree (chi_tieu_id) WHERE (((vai_tro)::text = 'duyet'::text) AND (den_luc_utc IS NULL));


-- skhcn.ux_phan_cong_nhap_khong_lap
CREATE UNIQUE INDEX ux_phan_cong_nhap_khong_lap ON skhcn.phan_cong USING btree (chi_tieu_id, tai_khoan) WHERE (((vai_tro)::text = 'nhap'::text) AND (den_luc_utc IS NULL));


-- snnmt.report_cell_change_sheet_id_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_at_utc_idx ON snnmt.report_cell_change USING btree (sheet_id, at_utc DESC);


-- snnmt.report_cell_change_sheet_id_row_ref_col_key_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_row_ref_col_key_at_utc_idx ON snnmt.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- snnmt.report_cell_change_user_name_at_utc_idx
CREATE INDEX report_cell_change_user_name_at_utc_idx ON snnmt.report_cell_change USING btree (user_name, at_utc DESC);


-- snnmt.report_cell_row_id_col_key_idx
CREATE UNIQUE INDEX report_cell_row_id_col_key_idx ON snnmt.report_cell USING btree (row_id, col_key);


-- snnmt.report_form_code_idx
CREATE UNIQUE INDEX report_form_code_idx ON snnmt.report_form USING btree (code);


-- snnmt.report_log_file_month_ts_utc_seq_idx
CREATE INDEX report_log_file_month_ts_utc_seq_idx ON snnmt.report_log USING btree (file_month, ts_utc, seq);


-- snnmt.report_log_line_hash_idx
CREATE UNIQUE INDEX report_log_line_hash_idx ON snnmt.report_log USING btree (line_hash);


-- snnmt.report_log_sheet_key_ts_utc_idx
CREATE INDEX report_log_sheet_key_ts_utc_idx ON snnmt.report_log USING btree (sheet_key, ts_utc);


-- snnmt.report_row_sheet_id_version_ordinal_idx
CREATE UNIQUE INDEX report_row_sheet_id_version_ordinal_idx ON snnmt.report_row USING btree (sheet_id, version, ordinal);


-- snnmt.report_sheet_form_id_period_idx
CREATE UNIQUE INDEX report_sheet_form_id_period_idx ON snnmt.report_sheet USING btree (form_id, period);


-- snnmt.report_version_sheet_id_version_idx
CREATE UNIQUE INDEX report_version_sheet_id_version_idx ON snnmt.report_version USING btree (sheet_id, version);


-- syt.report_cell_change_sheet_id_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_at_utc_idx ON syt.report_cell_change USING btree (sheet_id, at_utc DESC);


-- syt.report_cell_change_sheet_id_row_ref_col_key_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_row_ref_col_key_at_utc_idx ON syt.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- syt.report_cell_change_user_name_at_utc_idx
CREATE INDEX report_cell_change_user_name_at_utc_idx ON syt.report_cell_change USING btree (user_name, at_utc DESC);


-- syt.report_cell_row_id_col_key_idx
CREATE UNIQUE INDEX report_cell_row_id_col_key_idx ON syt.report_cell USING btree (row_id, col_key);


-- syt.report_form_code_idx
CREATE UNIQUE INDEX report_form_code_idx ON syt.report_form USING btree (code);


-- syt.report_log_file_month_ts_utc_seq_idx
CREATE INDEX report_log_file_month_ts_utc_seq_idx ON syt.report_log USING btree (file_month, ts_utc, seq);


-- syt.report_log_line_hash_idx
CREATE UNIQUE INDEX report_log_line_hash_idx ON syt.report_log USING btree (line_hash);


-- syt.report_log_sheet_key_ts_utc_idx
CREATE INDEX report_log_sheet_key_ts_utc_idx ON syt.report_log USING btree (sheet_key, ts_utc);


-- syt.report_row_sheet_id_version_ordinal_idx
CREATE UNIQUE INDEX report_row_sheet_id_version_ordinal_idx ON syt.report_row USING btree (sheet_id, version, ordinal);


-- syt.report_sheet_form_id_period_idx
CREATE UNIQUE INDEX report_sheet_form_id_period_idx ON syt.report_sheet USING btree (form_id, period);


-- syt.report_version_sheet_id_version_idx
CREATE UNIQUE INDEX report_version_sheet_id_version_idx ON syt.report_version USING btree (sheet_id, version);


-- tinh_uy.IX_don_vi_ma
CREATE UNIQUE INDEX "IX_don_vi_ma" ON tinh_uy.don_vi USING btree (ma);


-- tinh_uy.IX_don_vi_org_unit_id
CREATE UNIQUE INDEX "IX_don_vi_org_unit_id" ON tinh_uy.don_vi USING btree (org_unit_id);


-- tinh_uy.IX_don_vi_parent_id
CREATE INDEX "IX_don_vi_parent_id" ON tinh_uy.don_vi USING btree (parent_id);


-- tinh_uy.IX_tu_bai_nop_bao_cao_th_id_don_vi_id
CREATE INDEX "IX_tu_bai_nop_bao_cao_th_id_don_vi_id" ON tinh_uy.tu_bai_nop USING btree (bao_cao_th_id, don_vi_id);


-- tinh_uy.IX_tu_bai_nop_don_vi_id
CREATE INDEX "IX_tu_bai_nop_don_vi_id" ON tinh_uy.tu_bai_nop USING btree (don_vi_id);


-- tinh_uy.IX_tu_bai_nop_muc_id_don_vi_id
CREATE UNIQUE INDEX "IX_tu_bai_nop_muc_id_don_vi_id" ON tinh_uy.tu_bai_nop USING btree (muc_id, don_vi_id);


-- tinh_uy.IX_tu_bai_nop_tep_bai_nop_id
CREATE INDEX "IX_tu_bai_nop_tep_bai_nop_id" ON tinh_uy.tu_bai_nop_tep USING btree (bai_nop_id);


-- tinh_uy.IX_tu_bai_nop_tep_tep_id
CREATE UNIQUE INDEX "IX_tu_bai_nop_tep_tep_id" ON tinh_uy.tu_bai_nop_tep USING btree (tep_id);


-- tinh_uy.IX_tu_bai_nop_y_kien_bai_nop_id_luc_utc
CREATE INDEX "IX_tu_bai_nop_y_kien_bai_nop_id_luc_utc" ON tinh_uy.tu_bai_nop_y_kien USING btree (bai_nop_id, luc_utc);


-- tinh_uy.IX_tu_bao_cao_don_vi_id_ky_ma
CREATE UNIQUE INDEX "IX_tu_bao_cao_don_vi_id_ky_ma" ON tinh_uy.tu_bao_cao USING btree (don_vi_id, ky_ma);


-- tinh_uy.IX_tu_bao_cao_ky_ma
CREATE INDEX "IX_tu_bao_cao_ky_ma" ON tinh_uy.tu_bao_cao USING btree (ky_ma);


-- tinh_uy.IX_tu_bao_cao_nhat_ky_bao_cao_id_luc_utc
CREATE INDEX "IX_tu_bao_cao_nhat_ky_bao_cao_id_luc_utc" ON tinh_uy.tu_bao_cao_nhat_ky USING btree (bao_cao_id, luc_utc);


-- tinh_uy.IX_tu_bao_cao_th_ky_ma_trang_thai
CREATE INDEX "IX_tu_bao_cao_th_ky_ma_trang_thai" ON tinh_uy.tu_bao_cao_th USING btree (ky_ma, trang_thai);


-- tinh_uy.IX_tu_bao_cao_th_mau_id
CREATE INDEX "IX_tu_bao_cao_th_mau_id" ON tinh_uy.tu_bao_cao_th USING btree (mau_id);


-- tinh_uy.IX_tu_bao_cao_th_phien_ban_bao_cao_th_id_so
CREATE UNIQUE INDEX "IX_tu_bao_cao_th_phien_ban_bao_cao_th_id_so" ON tinh_uy.tu_bao_cao_th_phien_ban USING btree (bao_cao_th_id, so);


-- tinh_uy.IX_tu_chi_tieu_chu_yeu_nguoi_id_pham_vi
CREATE UNIQUE INDEX "IX_tu_chi_tieu_chu_yeu_nguoi_id_pham_vi" ON tinh_uy.tu_chi_tieu_chu_yeu USING btree (nguoi_id, pham_vi);


-- tinh_uy.IX_tu_chi_tieu_ma
CREATE UNIQUE INDEX "IX_tu_chi_tieu_ma" ON tinh_uy.tu_chi_tieu USING btree (ma);


-- tinh_uy.IX_tu_chi_tieu_nhom_id_thu_tu
CREATE INDEX "IX_tu_chi_tieu_nhom_id_thu_tu" ON tinh_uy.tu_chi_tieu USING btree (nhom_id, thu_tu);


-- tinh_uy.IX_tu_chi_tieu_parent_id
CREATE INDEX "IX_tu_chi_tieu_parent_id" ON tinh_uy.tu_chi_tieu USING btree (parent_id);


-- tinh_uy.IX_tu_de_cuong_giao_don_vi_id
CREATE INDEX "IX_tu_de_cuong_giao_don_vi_id" ON tinh_uy.tu_de_cuong_giao USING btree (don_vi_id);


-- tinh_uy.IX_tu_de_cuong_giao_muc_id_don_vi_id
CREATE UNIQUE INDEX "IX_tu_de_cuong_giao_muc_id_don_vi_id" ON tinh_uy.tu_de_cuong_giao USING btree (muc_id, don_vi_id);


-- tinh_uy.IX_tu_de_cuong_muc_bao_cao_th_id_ma
CREATE UNIQUE INDEX "IX_tu_de_cuong_muc_bao_cao_th_id_ma" ON tinh_uy.tu_de_cuong_muc USING btree (bao_cao_th_id, ma);


-- tinh_uy.IX_tu_de_cuong_muc_cha_id
CREATE INDEX "IX_tu_de_cuong_muc_cha_id" ON tinh_uy.tu_de_cuong_muc USING btree (cha_id);


-- tinh_uy.IX_tu_don_doc_loai_khoa
CREATE UNIQUE INDEX "IX_tu_don_doc_loai_khoa" ON tinh_uy.tu_don_doc USING btree (loai, khoa);


-- tinh_uy.IX_tu_giao_chi_tieu_chi_tieu_id_don_vi_id_vai_tro
CREATE UNIQUE INDEX "IX_tu_giao_chi_tieu_chi_tieu_id_don_vi_id_vai_tro" ON tinh_uy.tu_giao_chi_tieu USING btree (chi_tieu_id, don_vi_id, vai_tro);


-- tinh_uy.IX_tu_giao_chi_tieu_don_vi_id
CREATE INDEX "IX_tu_giao_chi_tieu_don_vi_id" ON tinh_uy.tu_giao_chi_tieu USING btree (don_vi_id);


-- tinh_uy.IX_tu_ke_hoach_chi_tieu_id_nam_hieu_luc_tu_utc
CREATE INDEX "IX_tu_ke_hoach_chi_tieu_id_nam_hieu_luc_tu_utc" ON tinh_uy.tu_ke_hoach USING btree (chi_tieu_id, nam, hieu_luc_tu_utc);


-- tinh_uy.IX_tu_ke_hoach_dieu_chinh_chi_tieu_khoa_luc_utc
CREATE INDEX "IX_tu_ke_hoach_dieu_chinh_chi_tieu_khoa_luc_utc" ON tinh_uy.tu_ke_hoach_dieu_chinh USING btree (chi_tieu_khoa, luc_utc);


-- tinh_uy.IX_tu_ke_hoach_don_vi_id
CREATE INDEX "IX_tu_ke_hoach_don_vi_id" ON tinh_uy.tu_ke_hoach USING btree (don_vi_id);


-- tinh_uy.IX_tu_ky_id
CREATE UNIQUE INDEX "IX_tu_ky_id" ON tinh_uy.tu_ky USING btree (id);


-- tinh_uy.IX_tu_lien_ket_stc_chi_tieu_id
CREATE UNIQUE INDEX "IX_tu_lien_ket_stc_chi_tieu_id" ON tinh_uy.tu_lien_ket_stc USING btree (chi_tieu_id);


-- tinh_uy.IX_tu_mau_bao_cao_ma
CREATE UNIQUE INDEX "IX_tu_mau_bao_cao_ma" ON tinh_uy.tu_mau_bao_cao USING btree (ma) WHERE (xoa_luc_utc IS NULL);


-- tinh_uy.IX_tu_minh_chung_bao_cao_id_chi_tieu_id
CREATE INDEX "IX_tu_minh_chung_bao_cao_id_chi_tieu_id" ON tinh_uy.tu_minh_chung USING btree (bao_cao_id, chi_tieu_id);


-- tinh_uy.IX_tu_minh_chung_chi_tieu_id
CREATE INDEX "IX_tu_minh_chung_chi_tieu_id" ON tinh_uy.tu_minh_chung USING btree (chi_tieu_id);


-- tinh_uy.IX_tu_minh_chung_tep_id
CREATE UNIQUE INDEX "IX_tu_minh_chung_tep_id" ON tinh_uy.tu_minh_chung USING btree (tep_id);


-- tinh_uy.IX_tu_nhom_ma
CREATE UNIQUE INDEX "IX_tu_nhom_ma" ON tinh_uy.tu_nhom USING btree (ma);


-- tinh_uy.IX_tu_nhom_parent_id
CREATE INDEX "IX_tu_nhom_parent_id" ON tinh_uy.tu_nhom USING btree (parent_id);


-- tinh_uy.IX_tu_phan_cong_lich_su_chi_tieu_id_luc_utc
CREATE INDEX "IX_tu_phan_cong_lich_su_chi_tieu_id_luc_utc" ON tinh_uy.tu_phan_cong_lich_su USING btree (chi_tieu_id, luc_utc);


-- tinh_uy.IX_tu_phan_cong_lich_su_don_vi_id
CREATE INDEX "IX_tu_phan_cong_lich_su_don_vi_id" ON tinh_uy.tu_phan_cong_lich_su USING btree (don_vi_id);


-- tinh_uy.IX_tu_so_lieu_bao_cao_id_chi_tieu_id
CREATE UNIQUE INDEX "IX_tu_so_lieu_bao_cao_id_chi_tieu_id" ON tinh_uy.tu_so_lieu USING btree (bao_cao_id, chi_tieu_id);


-- tinh_uy.IX_tu_so_lieu_chi_tieu_id_ky_ma_don_vi_id
CREATE INDEX "IX_tu_so_lieu_chi_tieu_id_ky_ma_don_vi_id" ON tinh_uy.tu_so_lieu USING btree (chi_tieu_id, ky_ma, don_vi_id);


-- tinh_uy.IX_tu_so_lieu_don_vi_id
CREATE INDEX "IX_tu_so_lieu_don_vi_id" ON tinh_uy.tu_so_lieu USING btree (don_vi_id);


-- tinh_uy.IX_tu_so_lieu_ky_ma
CREATE INDEX "IX_tu_so_lieu_ky_ma" ON tinh_uy.tu_so_lieu USING btree (ky_ma);


-- tinh_uy.IX_tu_so_lieu_lich_su_bao_cao_id
CREATE INDEX "IX_tu_so_lieu_lich_su_bao_cao_id" ON tinh_uy.tu_so_lieu_lich_su USING btree (bao_cao_id);


-- tinh_uy.IX_tu_so_lieu_lich_su_so_lieu_id_luc_utc
CREATE INDEX "IX_tu_so_lieu_lich_su_so_lieu_id_luc_utc" ON tinh_uy.tu_so_lieu_lich_su USING btree (so_lieu_id, luc_utc);


-- tinh_uy.IX_tu_thong_bao_chi_tieu_id
CREATE INDEX "IX_tu_thong_bao_chi_tieu_id" ON tinh_uy.tu_thong_bao USING btree (chi_tieu_id);


-- tinh_uy.IX_tu_thong_bao_loai_luc_utc
CREATE INDEX "IX_tu_thong_bao_loai_luc_utc" ON tinh_uy.tu_thong_bao USING btree (loai, luc_utc);


-- tinh_uy.IX_tu_thong_bao_nguoi_nhan_don_vi_id_da_doc_luc_utc
CREATE INDEX "IX_tu_thong_bao_nguoi_nhan_don_vi_id_da_doc_luc_utc" ON tinh_uy.tu_thong_bao_nguoi_nhan USING btree (don_vi_id, da_doc_luc_utc);


-- tinh_uy.IX_tu_thong_bao_nguoi_nhan_thong_bao_id
CREATE INDEX "IX_tu_thong_bao_nguoi_nhan_thong_bao_id" ON tinh_uy.tu_thong_bao_nguoi_nhan USING btree (thong_bao_id);


-- tinh_uy.IX_tu_van_ban_chi_tieu_chi_tieu_id
CREATE INDEX "IX_tu_van_ban_chi_tieu_chi_tieu_id" ON tinh_uy.tu_van_ban_chi_tieu USING btree (chi_tieu_id);


-- tinh_uy.IX_tu_van_ban_so_hieu
CREATE UNIQUE INDEX "IX_tu_van_ban_so_hieu" ON tinh_uy.tu_van_ban USING btree (so_hieu);


-- tinh_uy.fact_data_model_ky
CREATE INDEX fact_data_model_ky ON tinh_uy.fact_data_model USING btree (ky_ma, thu_tu);


-- tinh_uy.ux_tu_giao_chi_tieu_mot_chu_tri
CREATE UNIQUE INDEX ux_tu_giao_chi_tieu_mot_chu_tri ON tinh_uy.tu_giao_chi_tieu USING btree (chi_tieu_id) WHERE (((vai_tro)::text = 'chu_tri'::text) AND (den_ngay IS NULL));


-- xatranyen.report_cell_change_sheet_id_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_at_utc_idx ON xatranyen.report_cell_change USING btree (sheet_id, at_utc DESC);


-- xatranyen.report_cell_change_sheet_id_row_ref_col_key_at_utc_idx
CREATE INDEX report_cell_change_sheet_id_row_ref_col_key_at_utc_idx ON xatranyen.report_cell_change USING btree (sheet_id, row_ref, col_key, at_utc DESC);


-- xatranyen.report_cell_change_user_name_at_utc_idx
CREATE INDEX report_cell_change_user_name_at_utc_idx ON xatranyen.report_cell_change USING btree (user_name, at_utc DESC);


-- xatranyen.report_cell_row_id_col_key_idx
CREATE UNIQUE INDEX report_cell_row_id_col_key_idx ON xatranyen.report_cell USING btree (row_id, col_key);


-- xatranyen.report_form_code_idx
CREATE UNIQUE INDEX report_form_code_idx ON xatranyen.report_form USING btree (code);


-- xatranyen.report_log_file_month_ts_utc_seq_idx
CREATE INDEX report_log_file_month_ts_utc_seq_idx ON xatranyen.report_log USING btree (file_month, ts_utc, seq);


-- xatranyen.report_log_line_hash_idx
CREATE UNIQUE INDEX report_log_line_hash_idx ON xatranyen.report_log USING btree (line_hash);


-- xatranyen.report_log_sheet_key_ts_utc_idx
CREATE INDEX report_log_sheet_key_ts_utc_idx ON xatranyen.report_log USING btree (sheet_key, ts_utc);


-- xatranyen.report_row_sheet_id_version_ordinal_idx
CREATE UNIQUE INDEX report_row_sheet_id_version_ordinal_idx ON xatranyen.report_row USING btree (sheet_id, version, ordinal);


-- xatranyen.report_sheet_form_id_period_idx
CREATE UNIQUE INDEX report_sheet_form_id_period_idx ON xatranyen.report_sheet USING btree (form_id, period);


-- xatranyen.report_version_sheet_id_version_idx
CREATE UNIQUE INDEX report_version_sheet_id_version_idx ON xatranyen.report_version USING btree (sheet_id, version);


