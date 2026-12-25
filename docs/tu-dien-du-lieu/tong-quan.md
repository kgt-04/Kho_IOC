# Từ điển dữ liệu: tổng quan

Sinh tự động 2026-12-25 03:16 UTC bởi `scripts/tools/gen-tu-dien-du-lieu.py`. Đừng sửa tay: sửa mô tả ở yml/`catalog-descriptions.yaml` rồi sinh lại.

- manifest dbt: 2026-12-25T03:12:53.445136Z; catalog dbt (cột và kiểu): 2026-12-23T02:29:30.108649Z.
- 705 model, 596 bảng nguồn khai báo, 167 test dbt.

## Độ phủ mô tả theo tầng

| Tầng | Bảng | Bảng có mô tả | Cột biết tên | Cột có mô tả | Bảng chưa biết cột | Test dbt | Cột nghi cá nhân |
|---|---|---|---|---|---|---|---|
| raw | 596 | 569 (95%) | 9597 | 1277 (13%) | 0 | 0 | 0 |
| silver | 32 | 30 (94%) | 405 | 405 (100%) | 0 | 24 | 0 |
| dwh | 14 | 14 (100%) | 200 | 200 (100%) | 0 | 37 | 0 |
| mart | 45 | 43 (96%) | 395 | 383 (97%) | 0 | 118 | 0 |
| dq | 18 | 18 (100%) | 101 | 64 (63%) | 0 | 4 | 0 |

Raw: cột thật lấy từ Trino (`xuat-cot-raw-tu-dien.py`), mô tả lấy từ chú thích (COMMENT) của DB nguồn; không có file đó thì chỉ biết cột của bảng có trong `catalog.json`.

## 30 bảng silver/dwh/mart thiếu mô tả cột nhiều nhất

| Bảng | Cột thiếu mô tả | Tổng cột |
|---|---|---|
| mart_chat_luong_du_lieu.sheet_da_duyet_thieu_so_lieu | 7 | 8 |
| mart_chat_luong_du_lieu.acl_mo_coi | 3 | 6 |
| mart_chat_luong_du_lieu.han_nop_mo_coi | 2 | 6 |

## Cột cá nhân đã loại khỏi kho (sổ `gov/pii_register.csv`)

| Cột | Bảng nguồn | Hành động | Lý do |
|---|---|---|---|
| passwordhash | public.AspNetUsers | loai | Mat khau bam |
| securitystamp | public.AspNetUsers | loai | Token bao mat |
| concurrencystamp | public.AspNetUsers | loai | Token ky thuat |
| cccd_protected | public.AspNetUsers | loai | CCCD da ma hoa |
| phonenumber | public.AspNetUsers | loai | So dien thoai ca nhan |
| email | public.AspNetUsers | loai | Email ca nhan |
| normalizedemail | public.AspNetUsers | loai | Email ca nhan |
| avatar_url | public.AspNetUsers | loai | Anh ca nhan |
| cover_image_url | public.AspNetUsers | loai | Anh ca nhan |
| search_text | public.AspNetUsers | loai | Chuoi tim kiem chua thong tin ca nhan |
| refresh_hash | public.auth_session | loai | Token phien |
| previous_refresh_hash | public.auth_session | loai | Token phien |
| id_token_enc | public.auth_session | loai | Token dinh danh |
| idp_sub | public.auth_session | loai | Dinh danh SSO |
| idp_sid | public.auth_session | loai | Dinh danh SSO |
| user_agent | public.auth_session | loai | Dau vet thiet bi |
| ip_address | public.auth_session | loai | Dia chi IP |
| snapshot | report_version (moi kho) | loai | Ban chup nhi phan |
| thong_tin_chung_nguoi_quan_ly | ioc_stc_bieu.tsc_tai_san | loai | Ten ca nhan |

## Cột trùng mẫu dữ liệu cá nhân trong từ điển

| Bảng | Cột | Cờ |
|---|---|---|
| raw.public__aspnetusers | must_change_password | ĐÃ DUYỆT: cờ true/false bắt đổi mật khẩu |
| raw.public__aspnetusers | cccd_last4 | ĐÃ DUYỆT: 4 số cuối CCCD để đối chiếu người dùng nội bộ (đã được bộ lọc nguồn giữ lại có chủ đích) |
| raw.public__aspnetusers | emailconfirmed | ĐÃ DUYỆT: cờ true/false của ASP.NET, không phải địa chỉ email |
| raw.skhcn__phan_cong | ho_ten | ĐÃ DUYỆT: tên cán bộ nội bộ được phân công (nguồn hệ thống); KHÔNG đưa ra bản xuất đối tác |
| silver.stg_nguoi_dung | must_change_password | ĐÃ DUYỆT: cờ true/false bắt đổi mật khẩu |
