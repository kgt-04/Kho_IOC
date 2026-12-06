# Pipeline đêm sau khi chia nhỏ: cấu trúc và cách kiểm tra từng bước

> Số liệu lấy từ Airflow ngày **03/12/2026** (lượt chạy gần nhất của cả 20 DAG đều *success*).
> Thay cho DAG `lakehouse_daily` 182 task cũ. Chi tiết cơ chế: [luong-lakehouse-daily.md](luong-lakehouse-daily.md) · nạp tăng dần và công bố mart: [co-che-nap-va-cong-bo-du-lieu.md](co-che-nap-va-cong-bo-du-lieu.md).

## 1. Toàn cảnh

```mermaid
%%{init: {'flowchart': {'curve': 'stepAfter'}}}%%
flowchart LR
  A["12 DAG ingest_raw_*<br/>lịch 02:00<br/>nguồn → raw"] -->|"đủ cả 12 Asset"| B["core_silver_dwh<br/>raw → silver → dwh"]
  B -->|"1 Asset"| C["7 DAG mart_*<br/>dwh → mart"]
  C --> D["Superset"]
```

| Chặng | Số DAG | Task | Kích hoạt | Thời gian lượt gần nhất |
|---|---|---|---|---|
| Nạp raw | 12 | 128 (104 model) | Lịch 02:00 | ~32 phút (13:44–14:16) |
| Lõi | 1 | 60 | Tự chạy khi đủ 12 Asset raw | ~15 phút (14:50–15:05) |
| Mart | 7 | 20 | Tự chạy khi lõi xong | ~7 phút (15:05–15:12) |

## 2. 20 DAG

### Nạp raw (mỗi DAG: `kiem_tra_nguon` → các model `raw.*` → `cong_bo_raw`)

| DAG | Model | Nguồn |
|---|---|---|
| `ingest_raw_public` | 30 | Schema `public`: người dùng, đơn vị, biểu, tờ khai, ô số liệu |
| `ingest_raw_tinh_uy` | 13 | Tỉnh ủy |
| `ingest_raw_bieu_phang` | 9 | Biểu phẳng các kho (unpivot) |
| `ingest_raw_ioc_dean_xhcn` | 7 | Đề án XHCN |
| `ingest_raw_ioc_stc_bieu` | 7 | Biểu Sở Tài chính (tài sản công) |
| `ingest_raw_khcnbc`, `_phuonglaocai`, `_snnmt`, `_syt`, `_xatranyen` | 6 mỗi DAG | Kho báo cáo theo đơn vị |
| `ingest_raw_skhcn` | 5 | Sở KH&CN |
| `ingest_raw_ioc_dieu_hanh` | 3 | Phản ánh, nhiệm vụ, danh mục |

### Lõi: `core_silver_dwh`
`kiem_tra_doi_chieu` (mọi đối chiếu raw phải đạt) → seed `pii_register` → 4 adapter file `ext_demo__*` → silver `stg_*` → `dim_*` và `fct_*` (test sau từng model, test quan hệ chạy sau khi đủ model cha) → `kiem_tra_pii` → `cong_bo_core`.

### Mart (mỗi DAG: `ghi_va_kiem_tra` → `cong_bo_mart`)

| DAG | Bảng công bố |
|---|---|
| `mart_chat_luong_du_lieu` (có thêm 6 task `dq.*` đứng trước) | acl_mo_coi, do_phu_bang_phang, han_nop_mo_coi, ket_qua_tong_hop, sheet_da_duyet_thieu_so_lieu |
| `mart_tien_do_bieu` | danh_sach_bieu, trang_thai_bieu, so_lieu_da_duyet |
| `mart_dieu_hanh` | phan_anh, nhiem_vu, de_an_xhcn |
| `mart_chi_tieu` | skhcn, tinh_uy |
| `mart_hoat_dong` | hoat_dong_ngay, nguoi_dung_theo_nhom |
| `mart_moi_truong` | gia_tri_moi_nhat, theo_gio |
| `mart_tai_san_cong` | tai_san |

`ghi_va_kiem_tra` ghi vào schema `audit_mart_*` và test; đạt thì `cong_bo_mart` mới chép sang `mart_*`. Người dùng BI không đọc được `audit_*`.

## 3. Kiểm tra từng bước trên Airflow UI

Mở http://127.0.0.1:8085 → **Dags** → lọc tag `lakehouse`.

> Trước khi bấm: không chạy demo song song (chung 2 slot `dbt_heavy`, chung bảng). Ví dụ dưới đi theo nhánh nhỏ nhất: **phản ánh hiện trường**.

| # | Bấm | Xem gì | Đạt khi |
|---|---|---|---|
| 1 | `ingest_raw_ioc_dieu_hanh` → **Trigger** | Task `kiem_tra_nguon`, tab Logs | Bảng nguồn thấy được, số dòng không tụt |
| 2 | Cùng run | `raw.raw_ioc_dieu_hanh__phan_anh_run` | Xanh |
| 3 | Chạy SQL (mục 4, câu A) | Raw so với nguồn | 718 = 718 |
| 4 | `core_silver_dwh` → **Trigger** (chạy riêng một raw thì lõi **không tự chạy**) | `kiem_tra_doi_chieu`, `core.stg_dieu_hanh_phan_anh_run`, `core.fct_phan_anh.run` và `.test`, `kiem_tra_pii` | Xanh |
| 5 | Không cần bấm | 7 DAG `mart_*` tự chạy (Run Type *Asset Triggered*) | Cả 7 *success* |
| 6 | `mart_dieu_hanh` | `ghi_va_kiem_tra` (log test), rồi `cong_bo_mart` | Xanh |
| 7 | SQL câu B | Mart | 718 |

Thời gian cho nhánh này: bước 1 ~2 phút, lõi ~15 phút, mart ~7 phút.

## 4. SQL kiểm tra

Chạy trong Superset SQL Lab, hoặc:
```bash
set -a; . ./.env; set +a
docker exec -it -e TRINO_PASSWORD="$TRINO_ADMIN_PASSWORD" ioc-trino trino --server https://localhost:8443 --insecure --user admin --password
```

```sql
-- A. nguồn so với raw
select (select count(*) from src_ioc.ioc_dieu_hanh.phan_anh) nguon,
       (select count(*) from iceberg.raw.ioc_dieu_hanh__phan_anh) raw;
-- B. các tầng sau
select (select count(*) from iceberg.silver.stg_dieu_hanh_phan_anh) silver,
       (select count(*) from iceberg.dwh.fct_phan_anh) dwh,
       (select count(*) from iceberg.mart_dieu_hanh.phan_anh) mart;
-- C. đối chiếu nguồn → raw
select checked_at, target_table, src_rows, tgt_rows, status from iceberg.gov.recon_result
where target_table like '%ioc_dieu_hanh%' order by checked_at desc limit 5;
-- D. node nào lỗi gần đây
select logged_at, node_id, status from iceberg.gov.run_log
where status not in ('success','pass') order by logged_at desc limit 20;
```

## 5. Khi lỗi

| Lỗi ở | Hệ quả | Làm gì |
|---|---|---|
| `kiem_tra_nguon` | Nhóm đó không nạp | Xem Logs. Nguồn giảm dòng có chủ đích: Trigger với `cho_phep_tut_so_dong=true` |
| Một DAG raw | Các nhóm khác vẫn chạy, nhưng **lõi và mart đứng chờ** | Sửa, chạy lại DAG đó, rồi Trigger `core_silver_dwh` bằng tay |
| `kiem_tra_doi_chieu` ở lõi | Chặn silver trở đi | SQL câu C, tìm `status` khác `OK`, nạp lại bảng đó |
| Test trong lõi | Model phía sau bị chặn. Bảng vừa ghi đã bị thay | Tab Logs của task `.test`; rollback bằng snapshot nếu cần |
| `ghi_va_kiem_tra` ở mart | **Bảng mart giữ bản cũ** | Sửa rồi Clear task |

## 6. Chạy cả chuỗi bằng tay (~55 phút, không làm trong giờ demo)
```bash
for d in public khcnbc phuonglaocai snnmt syt xatranyen tinh_uy skhcn ioc_dieu_hanh ioc_dean_xhcn ioc_stc_bieu bieu_phang; do
  docker exec ioc-airflow airflow dags trigger ingest_raw_$d; done
```

## 7. Chưa xong
- Chuỗi mất ~54 phút, DAG cũ ~41 phút (điều kiện đo khác nhau, chưa kết luận).
- Chưa có cảnh báo "quá giờ mà lõi chưa chạy"; chưa kiểm độ tươi nguồn.
- Chưa thử trên Airflow ca mart lỗi test thì không công bố (mới thử bằng lệnh dbt). Mới mart phản ánh có test riêng.
- 66 model raw không tầng sau nào dùng vẫn được nạp (chỉ gắn nhãn).
- OpenMetadata chưa nạp lại sau khi chia DAG; chưa tự động.

## 8. Giải thích tất cả DAG

DAG là một quy trình gồm nhiều task nối nhau. Hệ thống có **30 DAG đang hoạt động**: 20 DAG pipeline đêm, 5 DAG vận hành, 5 DAG demo.

| Cột "Kích hoạt" | Nghĩa |
|---|---|
| Lịch | Airflow tự chạy theo giờ |
| Asset | Tự chạy khi DAG phía trước báo dữ liệu đã sẵn sàng |
| Liên tục | Xong vòng này tự mở vòng kế |
| Tay | Chỉ chạy khi bấm Trigger |

### 8.1 Nạp raw: 12 DAG (Lịch 02:00)
Cả 12 cùng khuôn: `kiem_tra_nguon` (nguồn còn đó, số dòng không tụt) → mỗi bảng một task `raw.*` (chép từ nguồn, bỏ cột nhạy cảm, đối chiếu ngay) → `cong_bo_raw` (báo cho lõi). Chia theo nguồn để một nguồn hỏng không chặn việc nạp nguồn khác.

| DAG | Dữ liệu gì | Số model | Bảng được tầng sau dùng | Bảng nạp nhưng chưa dùng |
|---|---|---|---|---|
| `ingest_raw_public` | Hệ thống lõi và kho Sở Tài chính: người dùng, đơn vị, biểu, tờ khai, dòng, ô số liệu, nhật ký | 30 | aspnetusers, audit_record, org_position, org_title, org_unit, report_form, report_form_acl, report_han_nop, report_sheet, user_org_unit | access_daily, aspnetroles, aspnetuserroles, auth_session, background_job_run, dl_bo, dl_canh_bao, dl_chi_tieu, dl_don_vi, dl_gia_tri, ioc_permission_group, ioc_site, ioc_xa, platform_tenant, report_cell, report_cell_change, report_chuoi_duyet, report_form_phien_ban, report_row, report_version |
| `ingest_raw_bieu_phang` | Số liệu biểu phẳng đã duyệt của 7 kho, chuyển từ bảng ngang sang dạng dài (unpivot chạy trên DB nguồn), kèm danh mục biểu và cột | 9 | bieu_cot, bieu_danh_muc, bieu_so_lieu__khcnbc, bieu_so_lieu__phuonglaocai, bieu_so_lieu__snnmt, bieu_so_lieu__stc, bieu_so_lieu__syt, bieu_so_lieu__ttcntt, bieu_so_lieu__xatranyen | – |
| `ingest_raw_tinh_uy` | Chỉ tiêu, kế hoạch, báo cáo của Tỉnh ủy | 13 | fact_data_model | don_vi, tu_bao_cao, tu_chi_tieu, tu_chi_tieu_loai_ky, tu_giao_chi_tieu, tu_ke_hoach, tu_ky, tu_lien_ket_stc, tu_nhom, tu_so_lieu, tu_van_ban, tu_van_ban_chi_tieu |
| `ingest_raw_skhcn` | Chỉ tiêu và nhiệm vụ Sở Khoa học và Công nghệ | 5 | chi_tieu, so_lieu | ke_hoach, nhom, phan_cong |
| `ingest_raw_ioc_dieu_hanh` | Điều hành: phản ánh hiện trường, nhiệm vụ | 3 | nhiem_vu, phan_anh | danh_muc |
| `ingest_raw_ioc_dean_xhcn` | Đề án xã hội chủ nghĩa: tiến độ, báo cáo | 7 | xh_bao_cao, xh_nhiem_vu, xh_tieu_chi | xh_co_quan, xh_ke_hoach, xh_ky, xh_moc |
| `ingest_raw_ioc_stc_bieu` | Bảng chuyên đề Sở Tài chính: tài sản công, tuyến đường | 7 | tsc_tai_san | cd_cau, cd_doan_tuyen, cd_tuyen_duong, tsc_bien_dong, tsc_hao_mon_khau_hao, tsc_kiem_ke |
| `ingest_raw_khcnbc` | Kho báo cáo Khoa học và Công nghệ | 6 | report_form, report_sheet | report_cell, report_cell_change, report_row, report_version |
| `ingest_raw_phuonglaocai` | Kho báo cáo phường Lào Cai | 6 | report_form, report_sheet | report_cell, report_cell_change, report_row, report_version |
| `ingest_raw_snnmt` | Kho báo cáo Sở Nông nghiệp và Môi trường | 6 | report_form, report_sheet | report_cell, report_cell_change, report_row, report_version |
| `ingest_raw_syt` | Kho báo cáo Sở Y tế | 6 | report_form, report_sheet | report_cell, report_cell_change, report_row, report_version |
| `ingest_raw_xatranyen` | Kho báo cáo xã Trấn Yên | 6 | report_form, report_sheet | report_cell, report_cell_change, report_row, report_version |

Tên bảng đầy đủ ở lakehouse: `iceberg.raw.<nhóm>__<bảng>`.

### 8.2 Lõi: `core_silver_dwh` (Asset: đủ cả 12 DAG raw)
Biến dữ liệu thô thành mô hình dùng chung.

| Task / nhóm | Làm gì |
|---|---|
| `kiem_tra_doi_chieu` | Chặn nếu có bảng raw đối chiếu không khớp |
| `pii_register` | Nạp sổ cột dữ liệu cá nhân |
| `ext_demo__*` | Đưa file ngoài về cùng khuôn với biểu nội bộ |
| `stg_*` (silver) | Làm sạch, đổi tên cột, hợp nhất các kho; `stg_iot_measurements` tách bản tin trạm |
| `dim_*` | Danh mục: biểu, đơn vị, người dùng, kỳ |
| `fct_*` | Sự kiện: trạng thái biểu, số liệu đã duyệt, chỉ tiêu, nhiệm vụ, phản ánh, tài sản công, hoạt động người dùng, đo IoT |
| `*.test`, `relationships_*` | Kiểm khóa trùng, thiếu giá trị, liên kết giữa các bảng |
| `kiem_tra_pii`, `cong_bo_core` | Chặn lọt cột nhạy cảm rồi báo cho các DAG mart |

### 8.3 Mart: 7 DAG (Asset: lõi xong)

| DAG | Trả lời câu hỏi gì |
|---|---|
| `mart_tien_do_bieu` | Biểu nào đã nộp, đã duyệt, bị trả lại; số liệu đã duyệt là bao nhiêu |
| `mart_dieu_hanh` | Phản ánh xử lý đến đâu, trễ không; nhiệm vụ quá hạn; tiến độ đề án |
| `mart_chi_tieu` | Thực hiện chỉ tiêu của Tỉnh ủy và Sở KH&CN |
| `mart_hoat_dong` | Ai dùng hệ thống, hoạt động theo ngày |
| `mart_tai_san_cong` | Danh mục tài sản công |
| `mart_moi_truong` | Giá trị trạm quan trắc mới nhất và theo giờ |
| `mart_chat_luong_du_lieu` | Dữ liệu sai ở đâu: quyền mồ côi, hạn nộp mồ côi, tờ đã duyệt thiếu số liệu… (có thêm 6 task `dq.*`) |

### 8.4 Vận hành: 5 DAG

| DAG | Kích hoạt | Làm gì | Khi lỗi / lưu ý |
|---|---|---|---|
| `ingest_files_demo` | Liên tục | `wait_inbox_change` (xem `data/inbox/demo/` mỗi 60 giây) → `load_files` (kiểm hợp đồng, ghi raw) → `dbt_build_downstream` (chạy các model phía sau đến mart). Sinh tự động theo mỗi file `data/contracts/<nguồn>.yml` | *Running* là đang chờ file. Chờ quá 1 giờ thì vòng đó *skipped*. Có thể ghi trùng bảng với pipeline đêm |
| `connect_watchdog` | Lịch 5 phút | Tìm task Kafka Connect (CDC, IoT) bị FAILED, tự khởi động lại tối đa 3 lần, bật cảnh báo trên trang IoT | Không canh độ trễ slot CDC |
| `iot_alerts` | Lịch 5 phút | 8 luật: trạm offline hoặc quá 15 phút không có số đo; poller ngừng quá 5 phút; PM2.5, PM10 tăng đột biến; nhiệt độ, độ ẩm, áp suất biến động mạnh; PM2.5 cao (ngưỡng tạm 100). Hiện lên trang :8800, báo cả khi khôi phục | Webhook chưa cấu hình |
| `iceberg_maintenance` | Lịch 03:30 | Gom file nhỏ, xóa snapshot và file thừa cũ hơn 7 ngày (raw, silver, dwh, dq, gov, mart, audit) | Sau 7 ngày không rollback được về snapshot cũ |
| `alert_drill` | Tay | Diễn tập cảnh báo: cố ý dùng sai mật khẩu Trino để task lỗi | **Đỏ là đúng thiết kế** |

### 8.5 Demo: 5 DAG (Tay)

| DAG | Làm gì |
|---|---|
| `demo_a_db_batch` | 6 bước: đi theo phản ánh hiện trường từ nguồn đến mart |
| `demo_b_file` | 7 bước: file hợp lệ, file sai, file trùng, lên silver, mart |
| `demo_c_cdc` | 5 bước: nhập, sửa, xóa ở DB IOC (dòng thử `demo_cdc_`) và xem chảy vào lakehouse |
| `demo_d_iot` | 5 bước: đường nóng, cảnh báo, Iceberg, mart, đối chiếu |
| `demo_e2e` | Bấm một lần chạy lần lượt A → B → C → D |

Ô `chi_buoc` trên form Trigger: `tat_ca` hoặc số bước. Cách thao tác: [demo-tren-airflow-ui.md](demo-tren-airflow-ui.md).

### 8.6 Hai tên cũ còn trong metadata
`lakehouse_daily` và `lineage_registry` đã xóa khỏi code. Airflow còn giữ bản ghi lịch sử, đánh dấu *stale*, không chạy nữa.

### 8.7 Một ngày chạy

| Giờ | Chạy |
|---|---|
| Cả ngày | `ingest_files_demo` chờ file; mỗi 5 phút `connect_watchdog`, `iot_alerts` |
| 02:00 | 12 `ingest_raw_*` → `core_silver_dwh` → 7 `mart_*` (khoảng 55 phút) |
| 03:30 | `iceberg_maintenance` |

Ngoài Airflow còn các tiến trình chạy liên tục: poller IoT, Debezium và Kafka Connect, MediaMTX.
