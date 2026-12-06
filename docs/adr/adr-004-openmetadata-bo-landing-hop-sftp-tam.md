# ADR-004: OpenMetadata cho danh mục/lineage/DQ theo khối, bỏ landing S3, hộp SFTP tạm

- **Trạng thái:** ĐỀ XUẤT. Phần A (bỏ landing) chờ chốt N ngày; phần B (OpenMetadata) chờ thử nghiệm trên máy 32 GB.
- **Ngày:** 03/12/2026
- **Liên quan:** sơ đồ `docs/architecture/diagrams/kien-truc-tong-quat.*`; thay một phần ADR-002 (Marquez).

## 1. Bối cảnh

Phản biện của chủ dự án: (1) file sở ngành nằm ở máy trạm, thư mục theo ngày, cần cổng nhận chuẩn sản phẩm thay vì loader đọc thẳng; (2) DQ thiếu ở nhiều bước, nên tích hợp OpenMetadata theo từng khối; (3) ETL xuất hiện ở nhiều bước nhưng chưa thể hiện; (4) landing S3 làm gấp đôi dung lượng; (5) NiFi thừa.

## 2. Quyết định

### A. Nhận file và raw
| # | Quyết định |
|---|---|
| A1 | **Bỏ tầng landing S3.** Loader ghi thẳng vào raw (Iceberg), thêm cột `_source_file`, `_sha256` |
| A2 | **Không mở SFTP** (ý kiến leader 03/12: không để sở đẩy vào cổng mình phải kiểm soát). Thay bằng **tool thu thập cài ở máy trạm sở** (chỉ kết nối ĐI RA, HTTPS) đẩy file về **cổng S3 của gateway**, mỗi sở một khóa riêng chỉ ghi vào prefix `inbox/<sở>/`. Hộp tạm = bucket `inbox` trên SeaweedFS, **tự xóa sau N ngày** (SeaweedFS TTL) để nạp lại khi lỗi parse. N = **chờ chốt** (đề xuất 30) |
| A3 | **Không dùng NiFi**: Airflow đã là điều phối; thêm NiFi là hai công cụ cho một việc |
| A4 | **Tool thu thập `ioc-collector`** (tự viết, Python đóng gói exe/service): quét thư mục theo ngày, băm sha256, kiểm tra hợp đồng cột sơ bộ, tải lên (chỉ tải file chưa có, tự thử lại, hàng đợi khi mất mạng), gửi heartbeat. Không cần kỹ năng người dùng. Thu hồi quyền = vô hiệu hóa khóa của sở đó |
| A5 | Airflow `S3KeySensor` phát hiện file mới ở `inbox/` → task nạp (module `src/data_loader`) → raw. Không thêm dịch vụ mới (bỏ ứng viên SFTPGo) |
| A6 | DQ mới: **sở không gửi file đúng ngày** → cảnh báo (heartbeat + kiểm tra độ tươi theo sở) |

### A+. Nguồn nội bộ và nguồn ngoài (chủ dự án chốt 03/12/2026)
| # | Quyết định |
|---|---|
| N1 | **Nguồn nội bộ** (DB ứng dụng do mình nắm: batch qua Trino và CDC qua Debezium) **đọc thẳng**, không qua gateway |
| N2 | **Gateway chỉ cho nguồn ngoài**: API đối tác, file sở (tool thu thập), camera |
| N3 | Postgres giữ vai trò catalog Iceberg + metadata ứng dụng; **bắt buộc có backup** (`scripts/ops/backup-lakehouse.sh`) |
| N4 | Trino đọc DB nguồn (CTAS vào raw, kể cả unpivot biểu phẳng bằng `system.query`) được giữ; **cần theo dõi tải** lên DB nguồn khi nguồn là DB production |
| N5 | Chưa đổi cấu hình Trino/Debezium (không dừng Trino; nguồn `ioc_laocai` UAT chỉ đọc): `src_ioc` và Debezium sandbox còn trỏ qua gateway, đổi sang trỏ thẳng ở lần khởi động lại kế tiếp / khi có DB ứng dụng thật. Chuyển CDC sang DB thật cần `wal_level=logical`, user replication, publication, slot và canh độ trễ slot (`connect_watchdog`) |

### B. OpenMetadata (chờ thử nghiệm)
| # | Quyết định |
|---|---|
| B1 | OpenMetadata là dải **quản trị dữ liệu xuyên suốt**: danh mục, lineage, DQ gắn theo 5 khối (Nguồn, Gateway, Lakehouse, Warehouse, Khai thác) |
| B2 | Airflow là dải **ETL/điều phối xuyên suốt**: loader, poller, Debezium, dbt đều chạy dưới Airflow (nơi nhìn duy nhất) |
| B3 | **Giữ** dbt test và model `dq_*` (nguồn sinh kết quả); OpenMetadata đọc, không thay |
| B4 | **Giữ** Trino rules.json (thực thi quyền), 8 luật cảnh báo IoT, `connect_watchdog`, reconcile |

### C. Phần chỉ gỡ khi thử nghiệm đạt (mỗi mục độc lập)
> 03/12/2026: chủ dự án yêu cầu **gỡ hẳn Marquez và các script lineage cũ ngay** (dòng đầu bảng), không chờ OpenMetadata nhận OpenLineage từ Airflow.
| Gỡ | Điều kiện đạt |
|---|---|
| Marquez + `lineage_registry` + `emit-static-lineage.py` + `lineage_events.py` | OpenMetadata nhận OpenLineage từ Airflow/dbt và hiện lineage cột cho `raw→silver→dwh→mart` |
| Phần xem DQ tự viết (`gov.*` hiển thị, dashboard D2) | Kết quả dbt test hiện theo bảng, có thông báo khi lỗi |
| `pii_register` làm nguồn chính | Nhãn PII trong OpenMetadata đọc ngược ra được để bộ sinh raw loại cột |

## 3. Kế hoạch thử nghiệm (checklist đạt/không đạt)

1. Chạy OpenMetadata dùng lại `ioc-dwh-pg` (DB riêng `openmetadata`), tự chạy ingestion bằng CLI từ Airflow, **không** dùng container ingestion kèm sẵn.
2. Connector: Postgres (DB nghiệp vụ, `dwh-postgres`), Trino/Iceberg, Redpanda, Airflow, dbt, Superset.
3. Nhận OpenLineage từ Airflow.
4. Test DQ theo từng khối (nguồn, raw, warehouse, độ tươi khai thác), kết quả dbt hiện đủ.
5. Thông báo khi DQ lỗi qua webhook.
6. Nhãn PII, đo RAM thực tế khi chạy cùng stack.

Mỗi dòng ghi kết quả thật vào `plans/.../reports/` rồi mới gỡ phần tương ứng ở mục C.

## 4. Chi phí và rủi ro

- **RAM:** OpenMetadata cần máy chủ (khoảng 1 GB) + OpenSearch (heap 1 GB) ≈ 2,5–3 GB, lớn hơn Marquez (khoảng 0,2 GB). Bản quickstart chuẩn còn thêm container ingestion (+1,5–2 GB), thử nghiệm bỏ phần này.
- Máy 10 GB hiện chỉ còn khoảng 1,3 GB trống, **không thử được** mà không tắt dịch vụ; thử trên máy 32 GB.
- Không kết luận "cover hết" trước thử nghiệm.

## 5. Việc theo sau khi chốt A

Sửa `src/data_loader/{load_files.py,landing_store.py,lakehouse_writer.py}` (bỏ nhánh landing, thêm `_source_file`, `_sha256`); sửa các tài liệu nhắc landing (README, data-flow, naming-conventions, ADR-001/003, system-architecture); cập nhật `luong-du-lieu-v1`.
