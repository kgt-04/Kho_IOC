# Pha 09 — Kết quả CDC (sandbox) · 01/12/2026

> Bản nhanh theo yêu cầu chủ dự án: dừng test dài giữa chừng. Chỉ ghi những gì **đã kiểm chứng**; phần chưa chạy ghi "hoãn".

## 1. Kiến trúc đã dựng (profile `cdc`)
```
ioc-cdc-sandbox (PG18, wal_level=logical, REPLICA IDENTITY FULL, publication dbz_lakehouse_cdc)
  -> ioc-gateway :5442 (nginx stream, giả lập WSO2)  -> Debezium Postgres source (pgoutput, slot dbz_lakehouse_cdc)
  -> SMT ExtractNewRecordState (+_op,_lsn,_ts_ms,_source_ts_ms) + RegexRouter -> topic raw.cdc_public__<bảng>
  -> ioc-redpanda (Kafka API + Schema Registry, --smp 1 --memory 512M --overprovisioned)
  -> Apache Iceberg Kafka Connect sink (JDBC catalog `ioc`, cùng DB iceberg_catalog với Trino; commit 10 s)
  -> iceberg.raw.cdc_public__report_{form,sheet,row,cell}   (changelog append-only, + _kafka_topic/_partition/_offset)
  -> dbt incremental merge (tag cdc) -> iceberg.raw.cdc_state_public__report_*  (trạng thái hiện tại, xóa dòng 'd')
Đối chiếu: Trino catalog src_cdc_sandbox (qua gateway:5442, role cdc_reader, rule chỉ đọc admin/dbt) + dbt run-operation cdc_recon_all
```
- Sandbox: sao chép **toàn bộ** 4 bảng từ `ioc_laocai` bằng `pg_dump` (chỉ đọc nguồn, 12 s): form 269 · sheet 1 627 · row 147 115 · cell 1 436 488.
- Bí mật: `.env` (CDC_SANDBOX_PASSWORD, CDC_REPL_PASSWORD, CDC_READER_PASSWORD); connector JSON dùng `${env:...}` (EnvVarConfigProvider), không có mật khẩu rõ.
- Iceberg sink **dùng được** → không cần phương án dự phòng consumer Python.

## 2. Phiên bản ghim (≥ 2 tuần trước 01/12/2026, đã kiểm tồn tại)
| Thành phần | Phiên bản | Ngày phát hành | Nguồn kiểm |
|---|---|---|---|
| Redpanda | `redpandadata/redpanda:v26.2.7` | 2026-11-12 | Docker Hub |
| Debezium Connect (Kafka Connect 4.3.1) | `quay.io/debezium/connect:3.7.1.Final` | 2026-11-06 (Maven) | Quay + Maven Central |
| Apache Iceberg Kafka Connect sink | `org.apache.iceberg:iceberg-kafka-connect(-transforms)` 1.12.0 | 2026-09-25 | Maven Central |
| Hadoop common (cho parquet) / PG JDBC | 3.4.3 / 42.7.14 | – / 2026-10-07 | Maven Central |
| Maven (chỉ để gom jar) | `maven:3.9.12-eclipse-temurin-21` | – | Docker Hub |
| Sandbox | `postgres:18` | giữ như nguồn | – |

Apache Iceberg **không phát hành gói runtime sink** lên Maven → gom jar bằng `infra/cdc/kafka-connect/iceberg-sink-plugin-pom.xml` (theo build gradle chính thức, bỏ Hive/GCP/Azure). Image `ioc-kafka-connect:local` 2,74 GB.

## 3. Kết quả kịch bản (đã chạy thật)
Recon = `cdc_recon_all`: số dòng + chữ ký checksum toàn bảng + 50 khóa mẫu, 4 bảng; cộng kiểm trùng khóa và chuỗi giữ chỗ TOAST.

| Kịch bản | Kết quả | Ghi chú |
|---|---|---|
| Snapshot ban đầu (1,58 M dòng) | **ĐẠT** | Debezium snapshot 21 s; 4/4 bảng OK (count, checksum, 50/50 mẫu) |
| insert (1 biểu form→sheet→row→20 ô + 200 ô) | **ĐẠT** | 4/4 OK |
| update (500 ô + 5 sheet) | **ĐẠT** | 4/4 OK |
| delete (200 ô + 1 biểu xóa dây chuyền) | **ĐẠT** (lần 2) | Lần 1 lỗi → sửa macro (xem §5) |
| add-column (`report_form.cdc_ghi_chu`, không DEFAULT) + ghi giá trị | **ĐẠT** | sink tự thêm cột, dbt `append_new_columns`; lần 1 FAIL do TOAST (xem §5) |
| big-txn (1 giao dịch: 100 000 ô update + xóa 55 row cascade) | **ĐẠT** | 4/4 OK |
| restart-connect: `docker stop` Connect, ghi insert+update khi dừng, bật lại | **ĐẠT** | không mất (slot giữ WAL) |
| restart-connect: `kill -9` Connect giữa giao dịch 50 000 ô | **ĐẠT** | changelog có **14 239 sự kiện lặp** (at-least-once) → dbt gộp theo (id, _lsn), trạng thái **không trùng**, recon OK |
| restart-redpanda (update 20 000 ô → restart Redpanda → delete) | **Một phần** | connector tự hồi phục RUNNING, lag sink = 0, merge xong; **số dòng 4 bảng khớp** (270/1 628/146 993/1 435 625). Recon checksum **hoãn** (bị dừng theo yêu cầu) |

## 4. Độ trễ đầu-cuối (commit sandbox → thấy trong `iceberg.raw.cdc_*` qua Trino)
- Sau tinh chỉnh (§5): 10 lần đo: **2,0 – 20,9 s, trung vị ≈ 9 s** (commit interval sink 10 s + nhịp poll 5 s; gồm ~1–2 s overhead poll Trino CLI).
- Thêm merge dbt (4 model, incremental): **19–32 s** mỗi lần chạy (gồm khởi động container dbt ~10 s).
- Trước tinh chỉnh: 2 s hoặc ~60 s (lưỡng cực) — xem §5.

## 5. Vấn đề gặp & cách xử lý
1. **Bản ghi > 1 MB** (`report_form` JSON ~1,5 MB) → `RecordTooLargeException`. Sửa: `CONNECT_PRODUCER_MAX_REQUEST_SIZE=16777216` + `topic.creation.default.max.message.bytes`.
2. **TOAST**: UPDATE không đổi cột text lớn → pgoutput không gửi giá trị, Debezium ghi `__debezium_unavailable_value` → recon FAIL 3 dòng. Sửa: `REPLICA IDENTITY FULL` cho 4 bảng sandbox (**yêu cầu DBA khi nối DB sống**); test thêm kiểm `TOAST_GIU_CHO=0`.
3. **Delete** (khi còn identity DEFAULT) mang giá trị mặc định "" cho cột NOT NULL → cast uuid lỗi. Sửa: macro bỏ cột không phải khóa khi `_op='d'`.
4. `dtype` của dbt-trino mất (p,s) → `decimal(38,0)` làm tròn số. Sửa: dùng `data_type`.
5. Trino không có `date_add('microsecond')` → dùng `from_unixtime_nanos(x*1000) at time zone 'UTC'`.
6. **Trễ ~60 s**: entrypoint Debezium ghi đè `CONNECT_OFFSET_FLUSH_INTERVAL_MS` bằng 60 000 → sink rảnh chỉ gọi `put()` mỗi 60 s, coordinator Iceberg chờ tới timeout. Sửa: biến `OFFSET_FLUSH_INTERVAL_MS=5000`.
7. Sink đăng ký `topics.regex` trước khi topic tồn tại → không nhận partition tới lần refresh metadata. Sửa: `consumer.override.metadata.max.age.ms=30000`.
8. **Gateway**: file nginx.conf bind-mount 1 file → sửa file không vào container; `docker restart` lỗi mount (Docker Desktop) → phải `up --force-recreate gateway` → **gateway gián đoạn ~1 phút** (ảnh hưởng `src_ioc`). Trino được recreate 1 lần (~30 s) để nạp catalog `src_cdc_sandbox` + biến `CDC_READER_PASSWORD`.

## 6. RAM (docker stats, lấy mẫu 5 s trong lúc test; Dagster tạm dừng 12:52 → bật lại sau test)
| Container | Đỉnh (MiB) | mem_limit |
|---|---|---|
| ioc-kafka-connect | 1 130 | 1 280 (heap 768 m) |
| ioc-redpanda | 321 | 768 |
| ioc-cdc-sandbox | 226 | 256 |
| ioc-trino | 1 528 | 1 536 (sát trần) |
| dbt-trino (mỗi lần chạy) | ~150 | 768 |
- CDC thêm ≈ **1,7 GB**. Host WSL dùng đỉnh **7,9 GB / 10 GB** (Dagster tắt); hiện tại (Dagster bật lại, CDC chạy) ~7,3 GB used, ~2,1 GB available.
- Lúc rảnh: Connect ~730 MiB, Redpanda ~200 MiB, sandbox ~150 MiB.

## 7. Hoãn theo yêu cầu (chưa chạy)
- Recon checksum sau `restart-redpanda`: `scripts/lakehouse/test-cdc.sh recon`
- Chạy lại trọn bộ có lấy mẫu RAM: `scripts/lakehouse/test-cdc.sh all` (setup idempotent; nên `docker stop ioc-dagster` trước, `docker start` sau)
- Từng phần: `test-cdc.sh scenario <insert|update|delete|add-column|big-txn>`, `test-cdc.sh latency 10`, `test-cdc.sh restart-connect`, `test-cdc.sh restart-redpanda`
- Thêm cột **có DEFAULT** (chưa test — dự kiến lệch: dòng cũ không phát sự kiện; cần incremental snapshot Debezium qua signal table).

## 8. Runbook nối DB sống (cần DBA/chủ hệ thống)
1. `wal_level=logical` (khởi động lại PG), `max_replication_slots`/`max_wal_senders` ≥ 4, đặt `max_slot_wal_keep_size` (vd 2–10 GB) để slot treo không làm đầy đĩa.
2. Role: `CREATE ROLE cdc_repl LOGIN REPLICATION PASSWORD '...'; GRANT CONNECT ...; GRANT USAGE ON SCHEMA public; GRANT SELECT ON <bảng>`.
3. `CREATE PUBLICATION dbz_lakehouse_cdc FOR TABLE <bảng...>` (Debezium để `publication.autocreate.mode=disabled`).
4. `ALTER TABLE <bảng> REPLICA IDENTITY FULL` cho bảng có cột text/json lớn (tránh mất giá trị TOAST) — đánh đổi WAL lớn hơn.
5. pg_hba: cho phép `cdc_repl` từ gateway/WSO2 (kết nối logical dùng tên DB, không phải `replication`).
6. WSO2: mở TCP route tới PG (như `gateway:5442`), timeout phiên dài (≥ 1 h).
7. Đổi `database.hostname/port/dbname` trong `infra/cdc/connectors/debezium-source-cdc-sandbox.json`, `var cdc_source_catalog` của dbt sang catalog nguồn sống; theo dõi kích thước slot (`pg_replication_slots`).

## 9. Rủi ro / câu hỏi mở
- Sink commit 10 s → nhiều snapshot/file nhỏ: cần `optimize`/`expire_snapshots` cho `raw.cdc_*` trong lịch bảo trì pha 07 (chưa thêm).
- Trino chạm trần 1,5 GB khi recon 1,4 M dòng qua JDBC.
- Changelog giữ sự kiện lặp sau sự cố (at-least-once) — đúng thiết kế, dbt gộp; nếu cần exactly-once ở changelog phải bật EOS source (Kafka Connect 3.3+) — chưa thử.
- Schema Registry của Redpanda đang bật nhưng converter dùng JSON kèm schema (không cần jar Avro Confluent); chuyển Avro + registry khi có nhu cầu giảm dung lượng topic?
- DB sống có chấp nhận REPLICA IDENTITY FULL và slot logic không? (quyết định DBA)
