-- FK CONSTRAINTS (93 total)

-- bao_cao_tm.bctm_bao_cao FK_bctm_bao_cao_bctm_mau_mau_id
ALTER TABLE ONLY bao_cao_tm.bctm_bao_cao
    ADD CONSTRAINT "FK_bctm_bao_cao_bctm_mau_mau_id" FOREIGN KEY (mau_id) REFERENCES bao_cao_tm.bctm_mau(id) ON DELETE RESTRICT;


-- bao_cao_tm.bctm_muc FK_bctm_muc_bctm_bao_cao_bao_cao_id
ALTER TABLE ONLY bao_cao_tm.bctm_muc
    ADD CONSTRAINT "FK_bctm_muc_bctm_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES bao_cao_tm.bctm_bao_cao(id) ON DELETE CASCADE;


-- bao_cao_tm.bctm_muc FK_bctm_muc_bctm_muc_cha_id
ALTER TABLE ONLY bao_cao_tm.bctm_muc
    ADD CONSTRAINT "FK_bctm_muc_bctm_muc_cha_id" FOREIGN KEY (cha_id) REFERENCES bao_cao_tm.bctm_muc(id) ON DELETE RESTRICT;


-- bao_cao_tm.bctm_muc_tep FK_bctm_muc_tep_bctm_muc_muc_id
ALTER TABLE ONLY bao_cao_tm.bctm_muc_tep
    ADD CONSTRAINT "FK_bctm_muc_tep_bctm_muc_muc_id" FOREIGN KEY (muc_id) REFERENCES bao_cao_tm.bctm_muc(id) ON DELETE CASCADE;


-- bao_cao_tm.bctm_phien_ban FK_bctm_phien_ban_bctm_bao_cao_bao_cao_id
ALTER TABLE ONLY bao_cao_tm.bctm_phien_ban
    ADD CONSTRAINT "FK_bctm_phien_ban_bctm_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES bao_cao_tm.bctm_bao_cao(id) ON DELETE CASCADE;


-- ioc_dieu_hanh.asxh_dong FK_asxh_dong_asxh_tep_tep_id
ALTER TABLE ONLY ioc_dieu_hanh.asxh_dong
    ADD CONSTRAINT "FK_asxh_dong_asxh_tep_tep_id" FOREIGN KEY (tep_id) REFERENCES ioc_dieu_hanh.asxh_tep(id) ON DELETE CASCADE;


-- khcnbc.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY khcnbc.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES khcnbc.report_sheet(id) ON DELETE CASCADE;


-- khcnbc.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY khcnbc.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES khcnbc.report_row(id) ON DELETE CASCADE;


-- khcnbc.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY khcnbc.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES khcnbc.report_sheet(id) ON DELETE CASCADE;


-- khcnbc.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY khcnbc.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES khcnbc.report_form(id) ON DELETE CASCADE;


-- khcnbc.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY khcnbc.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES khcnbc.report_sheet(id) ON DELETE CASCADE;


-- phuonglaocai.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY phuonglaocai.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES phuonglaocai.report_sheet(id) ON DELETE CASCADE;


-- phuonglaocai.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY phuonglaocai.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES phuonglaocai.report_row(id) ON DELETE CASCADE;


-- phuonglaocai.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY phuonglaocai.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES phuonglaocai.report_sheet(id) ON DELETE CASCADE;


-- phuonglaocai.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY phuonglaocai.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES phuonglaocai.report_form(id) ON DELETE CASCADE;


-- phuonglaocai.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY phuonglaocai.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES phuonglaocai.report_sheet(id) ON DELETE CASCADE;


-- public.AspNetRoleClaims FK_AspNetRoleClaims_AspNetRoles_RoleId
ALTER TABLE ONLY public."AspNetRoleClaims"
    ADD CONSTRAINT "FK_AspNetRoleClaims_AspNetRoles_RoleId" FOREIGN KEY ("RoleId") REFERENCES public."AspNetRoles"("Id") ON DELETE CASCADE;


-- public.AspNetUserClaims FK_AspNetUserClaims_AspNetUsers_UserId
ALTER TABLE ONLY public."AspNetUserClaims"
    ADD CONSTRAINT "FK_AspNetUserClaims_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


-- public.AspNetUserLogins FK_AspNetUserLogins_AspNetUsers_UserId
ALTER TABLE ONLY public."AspNetUserLogins"
    ADD CONSTRAINT "FK_AspNetUserLogins_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


-- public.AspNetUserRoles FK_AspNetUserRoles_AspNetRoles_RoleId
ALTER TABLE ONLY public."AspNetUserRoles"
    ADD CONSTRAINT "FK_AspNetUserRoles_AspNetRoles_RoleId" FOREIGN KEY ("RoleId") REFERENCES public."AspNetRoles"("Id") ON DELETE CASCADE;


-- public.AspNetUserRoles FK_AspNetUserRoles_AspNetUsers_UserId
ALTER TABLE ONLY public."AspNetUserRoles"
    ADD CONSTRAINT "FK_AspNetUserRoles_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


-- public.AspNetUserTokens FK_AspNetUserTokens_AspNetUsers_UserId
ALTER TABLE ONLY public."AspNetUserTokens"
    ADD CONSTRAINT "FK_AspNetUserTokens_AspNetUsers_UserId" FOREIGN KEY ("UserId") REFERENCES public."AspNetUsers"("Id") ON DELETE CASCADE;


-- public.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY public.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES public.report_sheet(id) ON DELETE CASCADE;


-- public.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY public.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES public.report_row(id) ON DELETE CASCADE;


-- public.report_form_query FK_report_form_query_report_datasource_datasource_id
ALTER TABLE ONLY public.report_form_query
    ADD CONSTRAINT "FK_report_form_query_report_datasource_datasource_id" FOREIGN KEY (datasource_id) REFERENCES public.report_datasource(id) ON DELETE RESTRICT;


-- public.report_form_target FK_report_form_target_report_datasource_datasource_id
ALTER TABLE ONLY public.report_form_target
    ADD CONSTRAINT "FK_report_form_target_report_datasource_datasource_id" FOREIGN KEY (datasource_id) REFERENCES public.report_datasource(id) ON DELETE RESTRICT;


-- public.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY public.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES public.report_sheet(id) ON DELETE CASCADE;


-- public.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY public.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES public.report_form(id) ON DELETE CASCADE;


-- public.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY public.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES public.report_sheet(id) ON DELETE CASCADE;


-- public.report_workflow_assignment FK_report_workflow_assignment_report_workflow_workflow_id
ALTER TABLE ONLY public.report_workflow_assignment
    ADD CONSTRAINT "FK_report_workflow_assignment_report_workflow_workflow_id" FOREIGN KEY (workflow_id) REFERENCES public.report_workflow(id) ON DELETE RESTRICT;


-- skhcn.chi_tieu FK_chi_tieu_nhom_nhom_id
ALTER TABLE ONLY skhcn.chi_tieu
    ADD CONSTRAINT "FK_chi_tieu_nhom_nhom_id" FOREIGN KEY (nhom_id) REFERENCES skhcn.nhom(id) ON DELETE RESTRICT;


-- skhcn.ke_hoach FK_ke_hoach_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.ke_hoach
    ADD CONSTRAINT "FK_ke_hoach_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.ke_hoach_lich_su FK_ke_hoach_lich_su_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.ke_hoach_lich_su
    ADD CONSTRAINT "FK_ke_hoach_lich_su_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.minh_chung FK_minh_chung_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.minh_chung
    ADD CONSTRAINT "FK_minh_chung_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.phan_cong FK_phan_cong_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.phan_cong
    ADD CONSTRAINT "FK_phan_cong_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.so_lieu FK_so_lieu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.so_lieu
    ADD CONSTRAINT "FK_so_lieu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.so_lieu_lich_su FK_so_lieu_lich_su_chi_tieu_chi_tieu_id
ALTER TABLE ONLY skhcn.so_lieu_lich_su
    ADD CONSTRAINT "FK_so_lieu_lich_su_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES skhcn.chi_tieu(id) ON DELETE RESTRICT;


-- skhcn.thong_bao_nguoi_nhan FK_thong_bao_nguoi_nhan_thong_bao_thong_bao_id
ALTER TABLE ONLY skhcn.thong_bao_nguoi_nhan
    ADD CONSTRAINT "FK_thong_bao_nguoi_nhan_thong_bao_thong_bao_id" FOREIGN KEY (thong_bao_id) REFERENCES skhcn.thong_bao(id) ON DELETE CASCADE;


-- snnmt.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY snnmt.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES snnmt.report_sheet(id) ON DELETE CASCADE;


-- snnmt.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY snnmt.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES snnmt.report_row(id) ON DELETE CASCADE;


-- snnmt.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY snnmt.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES snnmt.report_sheet(id) ON DELETE CASCADE;


-- snnmt.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY snnmt.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES snnmt.report_form(id) ON DELETE CASCADE;


-- snnmt.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY snnmt.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES snnmt.report_sheet(id) ON DELETE CASCADE;


-- syt.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY syt.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES syt.report_sheet(id) ON DELETE CASCADE;


-- syt.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY syt.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES syt.report_row(id) ON DELETE CASCADE;


-- syt.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY syt.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES syt.report_sheet(id) ON DELETE CASCADE;


-- syt.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY syt.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES syt.report_form(id) ON DELETE CASCADE;


-- syt.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY syt.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES syt.report_sheet(id) ON DELETE CASCADE;


-- tinh_uy.don_vi FK_don_vi_don_vi_parent_id
ALTER TABLE ONLY tinh_uy.don_vi
    ADD CONSTRAINT "FK_don_vi_don_vi_parent_id" FOREIGN KEY (parent_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_bai_nop FK_tu_bai_nop_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_bai_nop
    ADD CONSTRAINT "FK_tu_bai_nop_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_bai_nop_tep FK_tu_bai_nop_tep_tu_bai_nop_bai_nop_id
ALTER TABLE ONLY tinh_uy.tu_bai_nop_tep
    ADD CONSTRAINT "FK_tu_bai_nop_tep_tu_bai_nop_bai_nop_id" FOREIGN KEY (bai_nop_id) REFERENCES tinh_uy.tu_bai_nop(id) ON DELETE CASCADE;


-- tinh_uy.tu_bai_nop FK_tu_bai_nop_tu_bao_cao_th_bao_cao_th_id
ALTER TABLE ONLY tinh_uy.tu_bai_nop
    ADD CONSTRAINT "FK_tu_bai_nop_tu_bao_cao_th_bao_cao_th_id" FOREIGN KEY (bao_cao_th_id) REFERENCES tinh_uy.tu_bao_cao_th(id) ON DELETE CASCADE;


-- tinh_uy.tu_bai_nop FK_tu_bai_nop_tu_de_cuong_muc_muc_id
ALTER TABLE ONLY tinh_uy.tu_bai_nop
    ADD CONSTRAINT "FK_tu_bai_nop_tu_de_cuong_muc_muc_id" FOREIGN KEY (muc_id) REFERENCES tinh_uy.tu_de_cuong_muc(id) ON DELETE RESTRICT;


-- tinh_uy.tu_bai_nop_y_kien FK_tu_bai_nop_y_kien_tu_bai_nop_bai_nop_id
ALTER TABLE ONLY tinh_uy.tu_bai_nop_y_kien
    ADD CONSTRAINT "FK_tu_bai_nop_y_kien_tu_bai_nop_bai_nop_id" FOREIGN KEY (bai_nop_id) REFERENCES tinh_uy.tu_bai_nop(id) ON DELETE CASCADE;


-- tinh_uy.tu_bao_cao FK_tu_bao_cao_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_bao_cao
    ADD CONSTRAINT "FK_tu_bao_cao_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_bao_cao_nhat_ky FK_tu_bao_cao_nhat_ky_tu_bao_cao_bao_cao_id
ALTER TABLE ONLY tinh_uy.tu_bao_cao_nhat_ky
    ADD CONSTRAINT "FK_tu_bao_cao_nhat_ky_tu_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES tinh_uy.tu_bao_cao(id) ON DELETE CASCADE;


-- tinh_uy.tu_bao_cao_th_phien_ban FK_tu_bao_cao_th_phien_ban_tu_bao_cao_th_bao_cao_th_id
ALTER TABLE ONLY tinh_uy.tu_bao_cao_th_phien_ban
    ADD CONSTRAINT "FK_tu_bao_cao_th_phien_ban_tu_bao_cao_th_bao_cao_th_id" FOREIGN KEY (bao_cao_th_id) REFERENCES tinh_uy.tu_bao_cao_th(id) ON DELETE CASCADE;


-- tinh_uy.tu_bao_cao_th FK_tu_bao_cao_th_tu_ky_ky_ma
ALTER TABLE ONLY tinh_uy.tu_bao_cao_th
    ADD CONSTRAINT "FK_tu_bao_cao_th_tu_ky_ky_ma" FOREIGN KEY (ky_ma) REFERENCES tinh_uy.tu_ky(ma) ON DELETE RESTRICT;


-- tinh_uy.tu_bao_cao_th FK_tu_bao_cao_th_tu_mau_bao_cao_mau_id
ALTER TABLE ONLY tinh_uy.tu_bao_cao_th
    ADD CONSTRAINT "FK_tu_bao_cao_th_tu_mau_bao_cao_mau_id" FOREIGN KEY (mau_id) REFERENCES tinh_uy.tu_mau_bao_cao(id) ON DELETE RESTRICT;


-- tinh_uy.tu_bao_cao FK_tu_bao_cao_tu_ky_ky_ma
ALTER TABLE ONLY tinh_uy.tu_bao_cao
    ADD CONSTRAINT "FK_tu_bao_cao_tu_ky_ky_ma" FOREIGN KEY (ky_ma) REFERENCES tinh_uy.tu_ky(ma) ON DELETE RESTRICT;


-- tinh_uy.tu_chi_tieu_loai_ky FK_tu_chi_tieu_loai_ky_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_chi_tieu_loai_ky
    ADD CONSTRAINT "FK_tu_chi_tieu_loai_ky_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_chi_tieu FK_tu_chi_tieu_tu_chi_tieu_parent_id
ALTER TABLE ONLY tinh_uy.tu_chi_tieu
    ADD CONSTRAINT "FK_tu_chi_tieu_tu_chi_tieu_parent_id" FOREIGN KEY (parent_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE RESTRICT;


-- tinh_uy.tu_chi_tieu FK_tu_chi_tieu_tu_nhom_nhom_id
ALTER TABLE ONLY tinh_uy.tu_chi_tieu
    ADD CONSTRAINT "FK_tu_chi_tieu_tu_nhom_nhom_id" FOREIGN KEY (nhom_id) REFERENCES tinh_uy.tu_nhom(id) ON DELETE RESTRICT;


-- tinh_uy.tu_de_cuong_giao FK_tu_de_cuong_giao_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_de_cuong_giao
    ADD CONSTRAINT "FK_tu_de_cuong_giao_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_de_cuong_giao FK_tu_de_cuong_giao_tu_de_cuong_muc_muc_id
ALTER TABLE ONLY tinh_uy.tu_de_cuong_giao
    ADD CONSTRAINT "FK_tu_de_cuong_giao_tu_de_cuong_muc_muc_id" FOREIGN KEY (muc_id) REFERENCES tinh_uy.tu_de_cuong_muc(id) ON DELETE CASCADE;


-- tinh_uy.tu_de_cuong_muc FK_tu_de_cuong_muc_tu_bao_cao_th_bao_cao_th_id
ALTER TABLE ONLY tinh_uy.tu_de_cuong_muc
    ADD CONSTRAINT "FK_tu_de_cuong_muc_tu_bao_cao_th_bao_cao_th_id" FOREIGN KEY (bao_cao_th_id) REFERENCES tinh_uy.tu_bao_cao_th(id) ON DELETE CASCADE;


-- tinh_uy.tu_de_cuong_muc FK_tu_de_cuong_muc_tu_de_cuong_muc_cha_id
ALTER TABLE ONLY tinh_uy.tu_de_cuong_muc
    ADD CONSTRAINT "FK_tu_de_cuong_muc_tu_de_cuong_muc_cha_id" FOREIGN KEY (cha_id) REFERENCES tinh_uy.tu_de_cuong_muc(id) ON DELETE RESTRICT;


-- tinh_uy.tu_giao_chi_tieu FK_tu_giao_chi_tieu_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_giao_chi_tieu
    ADD CONSTRAINT "FK_tu_giao_chi_tieu_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_giao_chi_tieu FK_tu_giao_chi_tieu_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_giao_chi_tieu
    ADD CONSTRAINT "FK_tu_giao_chi_tieu_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_ke_hoach FK_tu_ke_hoach_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_ke_hoach
    ADD CONSTRAINT "FK_tu_ke_hoach_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_ke_hoach FK_tu_ke_hoach_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_ke_hoach
    ADD CONSTRAINT "FK_tu_ke_hoach_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_lien_ket_stc FK_tu_lien_ket_stc_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_lien_ket_stc
    ADD CONSTRAINT "FK_tu_lien_ket_stc_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_minh_chung FK_tu_minh_chung_tu_bao_cao_bao_cao_id
ALTER TABLE ONLY tinh_uy.tu_minh_chung
    ADD CONSTRAINT "FK_tu_minh_chung_tu_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES tinh_uy.tu_bao_cao(id) ON DELETE CASCADE;


-- tinh_uy.tu_minh_chung FK_tu_minh_chung_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_minh_chung
    ADD CONSTRAINT "FK_tu_minh_chung_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE RESTRICT;


-- tinh_uy.tu_nhom FK_tu_nhom_tu_nhom_parent_id
ALTER TABLE ONLY tinh_uy.tu_nhom
    ADD CONSTRAINT "FK_tu_nhom_tu_nhom_parent_id" FOREIGN KEY (parent_id) REFERENCES tinh_uy.tu_nhom(id) ON DELETE RESTRICT;


-- tinh_uy.tu_phan_cong_lich_su FK_tu_phan_cong_lich_su_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_phan_cong_lich_su
    ADD CONSTRAINT "FK_tu_phan_cong_lich_su_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_phan_cong_lich_su FK_tu_phan_cong_lich_su_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_phan_cong_lich_su
    ADD CONSTRAINT "FK_tu_phan_cong_lich_su_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_so_lieu FK_tu_so_lieu_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_so_lieu
    ADD CONSTRAINT "FK_tu_so_lieu_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_so_lieu_lich_su FK_tu_so_lieu_lich_su_tu_bao_cao_bao_cao_id
ALTER TABLE ONLY tinh_uy.tu_so_lieu_lich_su
    ADD CONSTRAINT "FK_tu_so_lieu_lich_su_tu_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES tinh_uy.tu_bao_cao(id) ON DELETE CASCADE;


-- tinh_uy.tu_so_lieu_lich_su FK_tu_so_lieu_lich_su_tu_so_lieu_so_lieu_id
ALTER TABLE ONLY tinh_uy.tu_so_lieu_lich_su
    ADD CONSTRAINT "FK_tu_so_lieu_lich_su_tu_so_lieu_so_lieu_id" FOREIGN KEY (so_lieu_id) REFERENCES tinh_uy.tu_so_lieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_so_lieu FK_tu_so_lieu_tu_bao_cao_bao_cao_id
ALTER TABLE ONLY tinh_uy.tu_so_lieu
    ADD CONSTRAINT "FK_tu_so_lieu_tu_bao_cao_bao_cao_id" FOREIGN KEY (bao_cao_id) REFERENCES tinh_uy.tu_bao_cao(id) ON DELETE CASCADE;


-- tinh_uy.tu_so_lieu FK_tu_so_lieu_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_so_lieu
    ADD CONSTRAINT "FK_tu_so_lieu_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE RESTRICT;


-- tinh_uy.tu_so_lieu FK_tu_so_lieu_tu_ky_ky_ma
ALTER TABLE ONLY tinh_uy.tu_so_lieu
    ADD CONSTRAINT "FK_tu_so_lieu_tu_ky_ky_ma" FOREIGN KEY (ky_ma) REFERENCES tinh_uy.tu_ky(ma) ON DELETE RESTRICT;


-- tinh_uy.tu_thong_bao_nguoi_nhan FK_tu_thong_bao_nguoi_nhan_don_vi_don_vi_id
ALTER TABLE ONLY tinh_uy.tu_thong_bao_nguoi_nhan
    ADD CONSTRAINT "FK_tu_thong_bao_nguoi_nhan_don_vi_don_vi_id" FOREIGN KEY (don_vi_id) REFERENCES tinh_uy.don_vi(id) ON DELETE RESTRICT;


-- tinh_uy.tu_thong_bao_nguoi_nhan FK_tu_thong_bao_nguoi_nhan_tu_thong_bao_thong_bao_id
ALTER TABLE ONLY tinh_uy.tu_thong_bao_nguoi_nhan
    ADD CONSTRAINT "FK_tu_thong_bao_nguoi_nhan_tu_thong_bao_thong_bao_id" FOREIGN KEY (thong_bao_id) REFERENCES tinh_uy.tu_thong_bao(id) ON DELETE CASCADE;


-- tinh_uy.tu_thong_bao FK_tu_thong_bao_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_thong_bao
    ADD CONSTRAINT "FK_tu_thong_bao_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE SET NULL;


-- tinh_uy.tu_van_ban_chi_tieu FK_tu_van_ban_chi_tieu_tu_chi_tieu_chi_tieu_id
ALTER TABLE ONLY tinh_uy.tu_van_ban_chi_tieu
    ADD CONSTRAINT "FK_tu_van_ban_chi_tieu_tu_chi_tieu_chi_tieu_id" FOREIGN KEY (chi_tieu_id) REFERENCES tinh_uy.tu_chi_tieu(id) ON DELETE CASCADE;


-- tinh_uy.tu_van_ban_chi_tieu FK_tu_van_ban_chi_tieu_tu_van_ban_van_ban_id
ALTER TABLE ONLY tinh_uy.tu_van_ban_chi_tieu
    ADD CONSTRAINT "FK_tu_van_ban_chi_tieu_tu_van_ban_van_ban_id" FOREIGN KEY (van_ban_id) REFERENCES tinh_uy.tu_van_ban(id) ON DELETE CASCADE;


-- xatranyen.report_cell_change FK_report_cell_change_report_sheet_sheet_id
ALTER TABLE ONLY xatranyen.report_cell_change
    ADD CONSTRAINT "FK_report_cell_change_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES xatranyen.report_sheet(id) ON DELETE CASCADE;


-- xatranyen.report_cell FK_report_cell_report_row_row_id
ALTER TABLE ONLY xatranyen.report_cell
    ADD CONSTRAINT "FK_report_cell_report_row_row_id" FOREIGN KEY (row_id) REFERENCES xatranyen.report_row(id) ON DELETE CASCADE;


-- xatranyen.report_row FK_report_row_report_sheet_sheet_id
ALTER TABLE ONLY xatranyen.report_row
    ADD CONSTRAINT "FK_report_row_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES xatranyen.report_sheet(id) ON DELETE CASCADE;


-- xatranyen.report_sheet FK_report_sheet_report_form_form_id
ALTER TABLE ONLY xatranyen.report_sheet
    ADD CONSTRAINT "FK_report_sheet_report_form_form_id" FOREIGN KEY (form_id) REFERENCES xatranyen.report_form(id) ON DELETE CASCADE;


-- xatranyen.report_version FK_report_version_report_sheet_sheet_id
ALTER TABLE ONLY xatranyen.report_version
    ADD CONSTRAINT "FK_report_version_report_sheet_sheet_id" FOREIGN KEY (sheet_id) REFERENCES xatranyen.report_sheet(id) ON DELETE CASCADE;


