# Pipeline CDC chi tiết: 4 bảng báo cáo từ DB nguồn đến mart

Tài liệu này đi sâu vào từng thành phần của pipeline CDC. Bức tranh tổng quan nằm ở [tong-quan-cac-pipeline.md](../tong-quan-cac-pipeline.md) (mục ②) và [cdc-lien-tuc-den-dashboard.md](../cdc-lien-tuc-den-dashboard.md); ở đây không lặp lại, chỉ bổ sung chi tiết và chỉ ra chỗ mã khác doc cũ (mục 14).

Mọi số liệu "đang chạy" đo lúc 21/12/2026 khoảng 13:15 giờ VN bằng lệnh chỉ đọc. Ký hiệu nguồn: `đường/dẫn:dòng` tính từ gốc repo `/home/thanh/UAT_cmc`.

## 1. Phạm vi và sơ đồ luồng

Phạm vi: 4 bảng `public.report_form`, `report_sheet`, `report_row`, `report_cell` của DB nguồn `ioc_laocai` (container `ioc-laocai-pg18`, kho `stc`).

```mermaid
flowchart LR
  PG[("ioc-laocai-pg18<br/>DB ioc_laocai<br/>WAL logical")] -->|"slot + publication dbz_ioc_cdc<br/>pgoutput"| DBZ["Kafka Connect<br/>cdc-ioc-source (Debezium)"]
  DBZ -->|"unwrap + route"| RP[("Redpanda<br/>raw.cdc_ioc_public__report_*<br/>1 partition, giữ 7 ngày")]
  RP --> SINK["Kafka Connect<br/>iceberg-sink-raw-cdc-ioc"]
  CTL[("control-iceberg-cdc-ioc")] <--> SINK
  SINK -->|"commit mỗi 10 giây"| CL[("iceberg.raw.cdc_ioc_public__*<br/>changelog, chỉ thêm")]
  CL -->|"dbt incremental merge<br/>cdc_current_state"| ST[("iceberg.raw.cdc_state_ioc_public__*<br/>trạng thái hiện tại")]
  ST --> SIL["silver: stg_report_form, stg_report_sheet"]
  SIL --> DWH["dwh: dim_bieu, dim_ky, fct_trang_thai_bieu"]
  DWH --> DQ["dq: 5 bảng dq_*"]
  DWH --> MART["mart_tien_do_bieu<br/>mart_chat_luong_du_lieu"]
  DQ --> MART
  AF1["cdc_lam_moi (15 phút)"] -.-> ST
  AF2["ingest_raw_cdc_ioc (02:00)"] -.-> ST
  W1["connect_watchdog (5 phút)"] -.->|"restart task FAILED"| DBZ
  W2["cdc_slot_watchdog (5 phút)"] -.->|"đọc pg_replication_slots<br/>qua Trino src_ioc"| PG
```

Ba "nhịp" độc lập, mỗi nhịp có chủ riêng:

| Nhịp | Chủ | Chạy khi nào | Việc |
|---|---|---|---|
| Bắt thay đổi | Debezium (Kafka Connect) | liên tục | WAL → topic Redpanda |
| Ghi changelog | Iceberg sink (Kafka Connect) | commit mỗi 10 giây | topic → bảng changelog |
| Gộp + làm mới | Airflow `cdc_lam_moi`, `ingest_raw_cdc_ioc` | 15 phút / 02:00 | changelog → cdc_state → mart |

Số đo hiện tại (nguồn = `cdc_state`, đã khớp):

| Bảng | Nguồn | cdc_state | Số dòng changelog | Số khóa `id` khác nhau trong changelog |
|---|---|---|---|---|
| report_form | 269 | 269 | 273 | 271 |
| report_sheet | 1 627 | 1 627 | 2 262 | 1 764 |
| report_row | 147 115 | 147 115 | 147 389 | 147 252 |
| report_cell | 1 436 488 | 1 436 488 | 1 437 626 | 1 436 914 |

Cột `_op` trong changelog `report_sheet`: `r`=1 627 (snapshot), `c`=137, `u`=361, `d`=137. Sự kiện mới nhất của `report_sheet` trong changelog có `_ts_ms` ngày 11/12/2026; từ đó đến nay nguồn không đổi trên 4 bảng này (nên topic Redpanda hiện rỗng vì quá hạn giữ 7 ngày: `LOG-START-OFFSET` = `HIGH-WATERMARK` = 1 437 626 với `report_cell`).

## 2. Nguồn: Postgres `ioc-laocai-pg18`

### 2.1 Cấu hình cần có

| Tham số | Giá trị đang chạy | Nơi đặt | Ghi chú |
|---|---|---|---|
| `wal_level` | `logical` | `postgresql.auto.conf` trong volume (đo bằng `pg_settings`) | KHÔNG nằm trong `docker-compose.yml` (service `postgres`, dòng 2-14 chỉ có image/port/env). Dựng lại volume mới là mất, phải đặt lại + restart |
| `max_slot_wal_keep_size` | `2GB` (2048 MB) | `postgresql.auto.conf` | Trần WAL slot được giữ. Vượt thì slot bị đánh dấu `lost` |
| `max_replication_slots` | 10 | mặc định | |
| `max_wal_senders` | 10 | mặc định | |
| `wal_sender_timeout` | 60 000 ms | mặc định | Connector tắt quá 1 phút thì kết nối walsender đứt; slot vẫn còn |

`scripts/tools/setup-cdc-ioc-laocai.sh:52` kiểm `wal_level=logical`, không tự đặt. `max_slot_wal_keep_size` không được script nào kiểm hoặc đặt (chỉ ghi chú ở `src/airflow/dags/cdc_slot_watchdog.py:3-4`). Chỉ sandbox (`docker-compose.yml:334-335`) có đặt cả hai trong `command:`.

### 2.2 Role, quyền, REPLICA IDENTITY, publication

Do `scripts/tools/setup-cdc-ioc-laocai.sh:55-84` tạo, chạy lại an toàn (idempotent):

| Đối tượng | Cấu hình | Dòng |
|---|---|---|
| Role `ioc_cdc_repl` | `login replication`, mật khẩu = biến `.env` `CDC_REPL_PASSWORD` (sinh ngẫu nhiên nếu thiếu, dòng 17-23) | 62-64 |
| Quyền `ioc_cdc_repl` | `connect` DB, `usage` schema public, `select` đúng 4 bảng | 71-73 |
| Role `ioc_cdc_demo` | chỉ cho giả lập, `connection limit 5`, có select/insert/update/delete trên 4 bảng | 66-74 |
| `REPLICA IDENTITY FULL` | cả 4 bảng (đo: `relreplident='f'`; các bảng `report_*` khác vẫn `d`) | 76-78 |
| Publication `dbz_ioc_cdc` | `for table` đúng 4 bảng, nhận insert/update/delete/truncate | 79-82 |

Vì sao `REPLICA IDENTITY FULL`: cột TOAST (JSON lớn của `report_form`) không đổi trong một `UPDATE` thì pgoutput không gửi giá trị, Debezium sẽ ghi chuỗi giữ chỗ `__debezium_unavailable_value`; FULL gửi kèm ảnh cũ để lấy lại (`scripts/tools/setup-cdc-ioc-laocai.sh:75`, `scripts/tools/cdc-sandbox-seed-from-source.sh:148-149`). Đổi lại WAL to hơn.

Hệ quả cần biết: với FULL, sự kiện `d` mang đầy đủ ảnh cũ. Macro `cdc_current_state` vẫn coi sự kiện `d` chỉ chắc chắn có khóa (chú thích ở `src/dbt_lakehouse/macros/cdc-current-state-from-changelog.sql:35` ghi "REPLICA IDENTITY DEFAULT", đã lạc hậu, xem mục 14) và đặt NULL cho cột không phải khóa; vô hại vì dòng `d` bị xóa ngay sau đó.

### 2.3 Slot

Slot `dbz_ioc_cdc` do Debezium tự tạo ở lần chạy đầu (`plugin.name=pgoutput`). Đo hiện tại: `active=true`, `wal_status=reserved`, `safe_wal_size` ≈ 2 154 530 816 byte, chậm sau (`pg_current_wal_lsn - confirmed_flush_lsn`) 120 byte.

Heartbeat (`infra/cdc/connectors/debezium-source-cdc-ioc.json:35-37`): mỗi 10 giây Debezium chạy `select pg_logical_emit_message(false, 'ioc_hb', 'x')`, ghi một message WAL không giao dịch, và `message.prefix.exclude.list=ioc_hb` để không phát nó thành sự kiện. Mục đích: DB nghiệp vụ có ghi ở bảng khác nhưng 4 bảng không đổi, LSN `confirmed_flush` vẫn tiến, WAL không bị slot giữ vô ích. Đã kiểm: LSN hiện tại tăng ~1,7 KB trong ~3 phút, topic `__debezium-heartbeat.cdc_ioc` đang nhận bản tin mới.

Lưu ý khi đọc offset: `GET /connectors/cdc-ioc-source/offsets` trả LSN và `ts_usec` của SỰ KIỆN CUỐI của bảng bắt (đang là ngày 11/12), không phải LSN heartbeat; đừng dùng nó để đo độ trễ. Dùng `confirmed_flush_lsn` (mục 11.3).

## 3. Debezium connector `cdc-ioc-source`

File cấu hình: `infra/cdc/connectors/debezium-source-cdc-ioc.json`. Đăng ký bằng `PUT /connectors/<tên>/config` trong `setup-cdc-ioc-laocai.sh:36,89`. Cấu hình đang chạy (`GET /connectors/cdc-ioc-source/config`) khớp file.

Image: `ioc-kafka-connect:local`, dựng từ `quay.io/debezium/connect:3.7.1.Final` + plugin Iceberg sink 1.12.0 (`infra/cdc/kafka-connect/Dockerfile`). Container `mem_limit: 1280m`, `-Xms256m -Xmx768m` (`docker-compose.yml:380-411`). Một worker cho cả 3 connector (kể cả sink IoT).

| Khóa | Giá trị | Ý nghĩa / hệ quả |
|---|---|---|
| `database.hostname/port/dbname` | `postgres`, 5432, `ioc_laocai` | nối thẳng container nguồn, không qua gateway (dòng 4-8) |
| `database.user/password` | `ioc_cdc_repl`, `${env:CDC_REPL_PASSWORD}` | đọc biến môi trường của container Connect qua `EnvVarConfigProvider` |
| `topic.prefix` | `cdc_ioc` | tên topic gốc `cdc_ioc.public.<bảng>` trước khi route |
| `plugin.name` | `pgoutput` | plugin có sẵn trong Postgres, cần publication |
| `publication.name` / `publication.autocreate.mode` | `dbz_ioc_cdc` / `disabled` | publication phải có sẵn (script tạo); Debezium không tự tạo nên không cần quyền owner |
| `slot.name` | `dbz_ioc_cdc` | |
| `table.include.list` | 4 bảng `public.report_*` | thêm bảng phải sửa cả publication lẫn danh sách này |
| `snapshot.mode` | `initial` | chụp toàn bảng khi chưa có offset; có offset thì chỉ stream (mục 12.3) |
| `snapshot.fetch.size` | 5000 | |
| `decimal.handling.mode` | `precise` | số thập phân giữ độ chính xác (kiểu Connect Decimal) |
| `time.precision.mode` | `adaptive_time_microseconds` | timestamp thành số micro/mili giây; macro `cdc_decode_column` giải ngược |
| `tombstones.on.delete` | `false` | không phát bản tin tombstone sau delete |
| `heartbeat.interval.ms` | 10 000 | xem mục 2.3 |
| `max.batch.size` / `max.queue.size` | 2048 / 8192 | |
| `topic.creation.default.*` | 1 partition, 1 replica, `retention.ms=604800000` (7 ngày), `compression=producer`, `max.message.bytes=16777216` | topic tự tạo. 1 partition là điều kiện để thứ tự theo offset đúng. Dòng `report_form` có JSON ~1,5 MB nên cần trần 16 MB; worker đặt thêm `CONNECT_PRODUCER_MAX_REQUEST_SIZE=16777216` (`docker-compose.yml:403`) |

Chuỗi biến đổi (SMT), thứ tự `unwrap` rồi `route` (dòng 28-34):

1. `ExtractNewRecordState` (`unwrap`): bỏ lớp bao `before/after`, chỉ giữ giá trị hàng. Thêm 4 trường tiền tố `_`: `_op`, `_lsn`, `_ts_ms`, `_source_ts_ms`. `delete.tombstone.handling.mode=rewrite`: sự kiện xóa được ghi lại thành bản ghi có `__deleted='true'` và `_op='d'` thay vì bỏ.
2. `RegexRouter` (`route`): `cdc_ioc.public.(.*)` thành `raw.cdc_ioc_public__$1`, ví dụ `raw.cdc_ioc_public__report_sheet`.

Ý nghĩa 4 cột kỹ thuật: `_op` (`r` snapshot, `c` insert, `u` update, `d` delete); `_lsn` (LSN WAL của sự kiện; đây là khóa thứ tự); `_ts_ms` (thời điểm Debezium xử lý, đồng hồ máy Connect); `_source_ts_ms` (thời điểm commit ở nguồn).

Trạng thái và idempotency: offset nằm trong topic `_connect_offsets` khóa theo tên connector. Chạy lại `setup-cdc-ioc-laocai.sh` chỉ `PUT config` nên không snapshot lại. Mất kết nối giữa chừng thì Debezium gửi lại từ `confirmed_flush_lsn`, nên có thể phát lặp sự kiện cùng `_lsn`; `cdc_current_state` gộp theo `_lsn` nên không trùng (mục 6.2).

Xử lý lỗi: connector hoặc task chuyển `FAILED` thì `connect_watchdog` restart (mục 9). Lỗi đứt kết nối Postgres thường tự phục hồi bằng cơ chế retry của Connect (chưa xác minh tham số retry cụ thể, không đặt `errors.*` riêng cho source).

Cách chạy tay / kiểm tra:

```bash
# trạng thái 3 connector
docker exec ioc-kafka-connect curl -s 'localhost:8083/connectors?expand=status'
# tạm dừng / tiếp tục (slot vẫn giữ WAL khi dừng!)
docker exec ioc-kafka-connect curl -s -X PUT localhost:8083/connectors/cdc-ioc-source/pause
docker exec ioc-kafka-connect curl -s -X PUT localhost:8083/connectors/cdc-ioc-source/resume
```

Lỗi thường gặp: xem mục 11.

## 4. Redpanda: topic và nhóm tiêu thụ

| Topic | Partition | Ghi chú |
|---|---|---|
| `raw.cdc_ioc_public__report_form` / `_sheet` / `_row` / `_cell` | 1 / 1 / 1 / 1 | giữ 7 ngày (`retention.ms`), `max.message.bytes` 16 MB |
| `__debezium-heartbeat.cdc_ioc` | 1 | bản tin heartbeat (10 giây/lần) |
| `control-iceberg-cdc-ioc` | 1 | topic điều phối của Iceberg sink, tạo tay ở `setup-cdc-ioc-laocai.sh:87` |
| `_connect_configs`, `_connect_offsets`, `_connect_status` | 1 / 25 / 5 | trạng thái của Kafka Connect |
| `raw.cdc_public__report_*`, `__debezium-heartbeat.cdc_sandbox` | 1 | Di sản của sandbox (mục 10), không còn ai ghi |

Nhóm tiêu thụ của sink: `connect-iceberg-sink-raw-cdc-ioc` (đo: 1 thành viên, `TOTAL-LAG` 0, `CURRENT-OFFSET` = `LOG-END-OFFSET` ở cả 4 topic). Nhóm `connect-iceberg-sink-raw-cdc-ioc-coord` là của bộ điều phối commit.

Hệ quả của retention 7 ngày: nếu sink ngừng quá 7 ngày, sự kiện chưa ghi sẽ bị xóa khỏi topic và mất (offset sink trỏ vào vùng đã xóa; `consumer.override.auto.offset.reset=earliest` làm nó nhảy sang đầu còn lại). Với 4 bảng này, cách phục hồi duy nhất là snapshot lại (mục 12.3).

Kiểm tra:

```bash
docker exec ioc-redpanda rpk topic list
docker exec ioc-redpanda rpk topic describe raw.cdc_ioc_public__report_sheet -p
docker exec ioc-redpanda rpk group describe connect-iceberg-sink-raw-cdc-ioc
docker exec ioc-redpanda rpk topic consume raw.cdc_ioc_public__report_sheet -n 3 -o -3   # xem 3 sự kiện cuối (nếu chưa hết hạn)
```

## 5. Iceberg sink `iceberg-sink-raw-cdc-ioc`

File: `infra/cdc/connectors/iceberg-sink-raw-cdc-ioc.json`.

| Khóa | Giá trị | Ý nghĩa |
|---|---|---|
| `topics.regex` | `raw\.cdc_ioc_public__.*` | bắt mọi topic CDC của luồng này, bảng mới thêm vào publication tự được sink nhận (sau khi metadata làm mới, `metadata.max.age.ms=30000`) |
| `consumer.override.auto.offset.reset` | `earliest` | nhóm mới đọc từ đầu topic |
| `transforms.kafka` | `KafkaMetadataTransform`, `field_name=_kafka`, `nested=false` | thêm cột phẳng `_kafka_topic`, `_kafka_partition`, `_kafka_offset`, `_kafka_timestamp` |
| `iceberg.catalog` | JDBC catalog `jdbc:postgresql://dwh-postgres:5432/iceberg_catalog`, kho `s3://lakehouse/warehouse` qua SeaweedFS `http://seaweedfs:8333` | cùng catalog với Trino |
| `iceberg.tables.dynamic-enabled` + `route-field=_kafka_topic` | | bảng đích suy từ tên topic: `raw.cdc_ioc_public__report_sheet` thành bảng changelog trong schema `raw` (dấu chấm đầu tên topic tách schema), ví dụ `iceberg.raw.cdc_ioc_public__report_sheet` |
| `auto-create-enabled` | true, `format-version=2`, parquet + zstd | sink tự tạo bảng ở lần đầu thấy topic |
| `evolve-schema-enabled` | true | cột mới trong sự kiện thì sink thêm cột vào bảng (mục 12.4) |
| `schema-force-optional` | true | mọi cột nullable |
| `write.target-file-size-bytes` | 64 MB | |
| `write.metadata.delete-after-commit.enabled`, `previous-versions-max=100` | | |
| `iceberg.control.topic` | `control-iceberg-cdc-ioc` | |
| `iceberg.control.commit.interval-ms` | 10 000 | chu kỳ commit (độ trễ topic → bảng) |
| `iceberg.control.commit.timeout-ms` | 60 000 | |

Cách ghi changelog: mỗi sự kiện một dòng, chỉ thêm (append), không UPDATE/DELETE. Cột của bảng = toàn bộ cột nguồn + `_op`, `_lsn`, `_ts_ms`, `_source_ts_ms`, `__deleted` + 4 cột `_kafka_*` (đã đối chiếu kiểu thực tế: `_lsn`, `_ts_ms`, `_source_ts_ms`, `_kafka_offset`, `_kafka_timestamp` là `bigint`, `_op`, `__deleted` là `varchar`).

Cơ chế commit (theo thiết kế của Iceberg Kafka Connect sink, chưa đọc mã plugin trong repo): các worker ghi file data rồi báo qua topic điều phối; bộ điều phối (coordinator) gom và tạo MỘT commit Iceberg mỗi chu kỳ 10 giây, kèm offset. Nhờ đó khởi động lại sink không ghi trùng ở mức file. Ngoài ra `OFFSET_FLUSH_INTERVAL_MS=5000` (`docker-compose.yml:397`) quy định nhịp `put()` khi sink rảnh nên cộng thêm trễ tới 5 giây.

Số đo: bảng changelog `report_sheet` hiện chỉ có 1 snapshot (loại `replace`, 12/12/2026 02:36 UTC) vì `iceberg_maintenance` đã gom file và hết hạn các snapshot cũ.

Trạng thái / idempotency: offset tiêu thụ nằm ở nhóm `connect-iceberg-sink-raw-cdc-ioc`. Restart sink an toàn. Nhưng do changelog "chỉ thêm", đọc lại topic từ đầu sẽ ghi trùng sự kiện; `cdc_current_state` chịu được (cùng `_lsn` gộp một).

Lỗi thường gặp: `FAILED` khi mất kết nối `dwh-postgres` (catalog) — chính trường hợp `connect_watchdog` sinh ra để xử lý (`src/airflow/dags/connect_watchdog.py:1-2`). Gom file quá nhiều nếu commit quá thưa; `iceberg_maintenance` 03:30 gom lại (mục 13).

## 6. dbt: cdc_state

### 6.1 Model và cấu hình

4 model ở `src/dbt_lakehouse/models/raw/cdc/raw_cdc_state_ioc_public__report_{form,sheet,row,cell}.sql`, mỗi file 5-6 dòng giống nhau:

```jinja
{{ config(alias='cdc_state_ioc_public__report_form', materialized='incremental', incremental_strategy='merge',
          unique_key='id', on_schema_change='append_new_columns', tags=['cdc'],
          enabled=var('cdc_enabled', false),
          post_hook="delete from {{ this }} where _op = 'd'") }}
{{ cdc_current_state('report_form') }}
```

Nguồn dbt: `models/raw/cdc/_sources_cdc.yml` (source `cdc_changelog` trỏ `iceberg.raw.cdc_ioc_public__*`). Bật/tắt bằng `cdc_enabled` ở `src/dbt_lakehouse/dbt_project.yml:21` (đang `true`) cùng `cdc_tables` (dòng 22).

Khác với các model raw khác, 4 model này KHÔNG có post-hook đối chiếu (`reconcile`); việc đối chiếu số dòng chạy riêng ở `cdc_lam_moi` (mục 7.6) hoặc macro `cdc_recon_all` chạy tay.

### 6.2 Macro `cdc_current_state` (khử trùng, thứ tự, delete)

`src/dbt_lakehouse/macros/cdc-current-state-from-changelog.sql:15-47`. Từng bước:

1. Đọc danh sách cột thực của changelog (`adapter.get_columns_in_relation(changelog)`, dòng 22) và của bảng nguồn qua catalog Trino `src_ioc` (biến `cdc_source_catalog`, mặc định `src_ioc`, dòng 17); chỉ giữ cột có ở cả hai (dòng 23). Kiểu cột lấy theo bảng nguồn.
2. CTE `ev` (dòng 25-32): đánh số `row_number() over (partition by id order by _lsn desc, _kafka_offset desc)`. Sự kiện cuối của mỗi khóa là `_rn = 1`. Thứ tự theo `_lsn` (LSN tăng theo thứ tự commit vì khóa dòng), hòa thì `_kafka_offset` (1 partition nên offset là thứ tự phát). Sự kiện phát lặp cùng `_lsn` chỉ còn một.
3. Lọc incremental (dòng 29-31): `where _ts_ms >= (select coalesce(to_unixtime(max(_loaded_at))*1000, 0) from {{ this }})`. Chỉ đọc sự kiện có `_ts_ms` không nhỏ hơn mốc `_loaded_at` lớn nhất đã nạp. Dùng `>=` (bao gồm hòa) để không sót sự kiện cùng mili giây; hệ quả là một ít sự kiện được đọc lại mỗi lần, vô hại vì merge theo khóa.
4. Chọn cột (dòng 33-45):
   - cột khóa (`id`): luôn giải mã;
   - cột khác: `case when _op <> 'd' then <giải mã> end`, tức NULL khi sự kiện cuối là delete;
   - `_op`: đổi `r` thành `snapshot`, còn `c`, `u`, `d` giữ nguyên;
   - `_loaded_at` = `_ts_ms` của sự kiện thắng, kiểu `timestamp(6) with time zone`;
   - `_run_id` = `invocation_id` dbt.
5. Merge theo `unique_key='id'`: khóa mới thêm, khóa cũ ghi đè toàn dòng.
6. `post_hook`: `delete from {{ this }} where _op = 'd'` xóa các dòng có sự kiện cuối là delete. Vì vậy `cdc_state` KHÔNG bao giờ chứa `_op='d'` (đã kiểm: `report_sheet` chỉ có `snapshot` = 1 627).

Giải mã kiểu (`cdc_decode_column`, dòng 61-78):

| Điều kiện (kiểu cột nguồn / kiểu trong changelog) | Biểu thức |
|---|---|
| `timestamp... with time zone` và changelog là chuỗi | `cast(from_iso8601_timestamp(col) as <kiểu>)` |
| `timestamp(0..3)` và changelog là số | `from_unixtime_nanos(col*1000000) at time zone 'UTC'` (mili giây) |
| `timestamp(4..6)` và changelog là số | `from_unixtime_nanos(col*1000)` (micro giây, coi như UTC) |
| `date` và số | `date_add('day', col, date '1970-01-01')` |
| `json` | `json_parse(col)` |
| còn lại | `cast(col as <kiểu nguồn>)` |

Đầu vào và đầu ra: đầu vào là changelog `iceberg.raw.cdc_ioc_public__<bảng>`; đầu ra là `iceberg.raw.cdc_state_ioc_public__<bảng>` với đúng cột và kiểu của bảng nguồn (mọi cột có ở cả hai phía) + `_op`, `_loaded_at`, `_run_id`. Khóa duy nhất `id`. Đã kiểm: không khóa nào trùng ở `report_sheet`, không cặp (id, `_lsn`) nào trùng trong changelog.

Idempotency: chạy lại bất kỳ lúc nào, kết quả không đổi. `dbt run --full-refresh` dựng lại từ toàn changelog (an toàn nếu changelog đủ, mục 12).

Giả định ngầm và rủi ro:

- Mốc `_ts_ms` là đồng hồ máy Connect, không phải LSN. Nếu có sự kiện cũ hơn mốc mà bị commit sau lần chạy dbt (không xảy ra khi topic 1 partition, `_ts_ms` tăng theo offset và sink commit theo thứ tự offset) thì sẽ bị bỏ sót đến lần `--full-refresh`. Nên đồng hồ máy Connect nhảy lùi (NTP, WSL ngủ/đánh thức) là rủi ro, chưa gặp.
- Sau khi xóa, nếu sự kiện `d` là sự kiện mới nhất thì `max(_loaded_at)` của bảng lùi lại; lần sau đọc lại vài sự kiện, không sai.
- `report_row`, `report_cell` có `unique_key='id'` nhưng không ràng buộc nào ở Iceberg; tính duy nhất do `row_number` bảo đảm.

Kiểm tra nhanh:

```sql
-- Trino. Sự kiện cuối của một khóa
select _op, _lsn, _ts_ms, _source_ts_ms, _kafka_offset from iceberg.raw.cdc_ioc_public__report_sheet
where id = cast('<uuid>' as uuid) order by _lsn;
-- Độ trễ nguồn commit → Debezium xử lý (mili giây)
select approx_percentile(_ts_ms - _source_ts_ms, 0.5), max(_ts_ms - _source_ts_ms)
from iceberg.raw.cdc_ioc_public__report_sheet where _op in ('c','u','d');
```

## 7. DAG `cdc_lam_moi` (nhịp 15 phút)

File: `src/airflow/dags/lakehouse_cdc_refresh.py` (76 dòng).

Mục đích: làm mới phần đi sau của 4 bảng CDC để dashboard theo kịp nguồn. Không đụng phần còn lại của lakehouse.

Kích hoạt: cron `CDC_REFRESH_CRON`, mặc định `*/15 5-23 * * *` (dòng 63), `start_date` = 01/12/2026 múi giờ `Asia/Ho_Chi_Minh` (`ioc_lakehouse_common.py:17-18`) nên cron tính theo giờ VN. Airflow báo "Every 15 minutes, between 05:00 and 23:59". `catchup=False`, `max_active_runs=1`, `max_active_tasks=2`. Biến `CDC_REFRESH_CRON` KHÔNG được khai báo trong `docker-compose.yml`, tức đang dùng mặc định; muốn đổi phải thêm vào `environment` của service airflow.

Mặc định `DEFAULT_ARGS` (`ioc_lakehouse_common.py:53`): `retries=2`, `retry_delay=30s`, `on_failure_callback=alert_on_failure` (log + POST `ALERT_WEBHOOK_URL` nếu đặt; biến này trống mặc định). Mọi task dbt dùng pool `dbt_heavy` (2 slot, `ioc_lakehouse_common.py:56-58`).

### 7.1 Hàm `downstream()` (dòng 25-45)

Tính tập model phía sau 4 gốc `ROOTS` (dòng 22) từ manifest dbt:

1. `groups.nodes()` đọc `/opt/dbt/target/manifest.json` (sinh bởi `dbt parse` lúc container khởi động; `lakehouse_dag_groups.py:12`).
2. Dựng bản đồ cha → con từ `depends_on.nodes`.
3. BFS từ 4 gốc, gom mọi hậu duệ.
4. Chia tầng theo `original_file_path`: bắt đầu `models/mart/` thành `mart`, `models/dq/` thành `dq`, còn lại thành `core` (gồm `models/raw/cdc/`, silver, dwh).

Kết quả đo trên hệ đang chạy:

| Tầng | Model |
|---|---|
| `core` (9) | `raw_cdc_state_ioc_public__report_{form,sheet,row,cell}`, `stg_report_form`, `stg_report_sheet`, `dim_bieu`, `dim_ky`, `fct_trang_thai_bieu` |
| `dq` (5) | `dq_acl_mo_coi`, `dq_han_nop_mo_coi`, `dq_ket_qua_tong_hop`, `dq_sheet_da_duyet_thieu_so_lieu`, `dq_sheet_thieu_trang_thai` |
| `mart` (7) | `mart_chat_luong_du_lieu__{acl_mo_coi, do_phu_bang_phang, han_nop_mo_coi, ket_qua_tong_hop, sheet_da_duyet_thieu_so_lieu}`, `mart_tien_do_bieu__{danh_sach_bieu, trang_thai_bieu}` |

Không thuộc phần đi sau: `mart_tien_do_bieu__so_lieu_da_duyet` (đi từ `fct_so_lieu_da_duyet`, không đọc CDC) và `stg_report_form_acl` (đọc ACL theo batch).

Khi manifest chưa tồn tại lúc phân tích DAG (dòng 61), cả ba tầng rỗng. Khi đó `select=""` có thể khiến dbt chọn mọi model (chưa xác minh hành vi của Cosmos với chuỗi rỗng) và `publish_marts` báo lỗi vì `models` rỗng (`macros/publish-marts.sql:11`). Rủi ro chỉ xảy ra khi khởi động sai thứ tự.

### 7.2 Task `cdc_state_va_dwh`

- `DbtBuildLocalOperator`, `select` = 9 model tầng `core`, `exclude` = các test có cha là model mart (`groups.mart_tests()`, dòng 66, vì khi đó mart còn bản cũ, test so mart với dwh sẽ sai).
- `dbt build` chạy cả model lẫn test của chúng: 4 cdc_state (incremental merge, mục 6), silver `stg_report_form` / `stg_report_sheet` (table, dựng lại toàn bộ), dwh `dim_bieu`, `dim_ky`, `fct_trang_thai_bieu`. Test đáng kể: `stg_report_sheet.sheet_key` unique + not_null, `form_key` not_null + `relationships` tới `stg_report_form` (`models/silver/_schema.yml:53-65`), cùng hợp đồng cột bắt buộc (`contract: enforced`).
- `stg_report_form`/`stg_report_sheet` hợp 6 engine: kho `stc` (schema `public`) đọc `raw_cdc_state_ioc_public__<bảng>` khi `cdc_enabled` và bảng nằm trong `cdc_tables`, 5 kho còn lại đọc bản batch (`macros/union-engines-and-ext.sql:3-7`). Do đó mỗi 15 phút các kho batch KHÔNG đổi; chúng cập nhật 1 lần/đêm.
- `dim_bieu` join `stg_bieu_danh_muc`, `dim_ky` hợp `stg_bieu_so_lieu`: hai nguồn này là batch đêm, nên cột `has_bang_phang` và danh sách kỳ phản ánh trạng thái bảng phẳng lần chạy đêm gần nhất, không phải thời gian thực.

### 7.3 Task `dq`

`dbt build` 5 model dq (`dq_*`), cùng `exclude` các test mart. `dq_ket_qua_tong_hop` gom 4 phép kiểm (`acl_mo_coi` mức cao, `han_nop_mo_coi` trung bình, `sheet_da_duyet_thieu_so_lieu` cao, `sheet_thieu_trang_thai` thấp; `models/dq/dq_ket_qua_tong_hop.sql:15-20`).

Hệ quả thực tế: `dq_sheet_da_duyet_thieu_so_lieu` coi một sheet `da_duyet` mà không có số liệu phẳng của kỳ đó (từ `stg_bieu_so_lieu`, batch đêm) là lỗi. Sheet vừa duyệt ban ngày qua CDC sẽ hiện trong danh sách này đến khi pipeline đêm làm phẳng (với nguyên nhân `thieu_so_lieu_ky` hoặc `bieu_chua_co_bang_phang`). Đó là hành vi đúng thiết kế nhưng dễ bị đọc nhầm thành lỗi dữ liệu.

### 7.4 Task `ghi_va_kiem_tra` và `cong_bo_mart` (Write-Audit-Publish)

- `ghi_va_kiem_tra`: `dbt build` 7 mart với `vars={"wap": True}`. Macro `generate_schema_name` (`macros/generate-schema-name.sql:9`) ghi model mart vào schema `audit_<mart_...>` thay vì schema thật (user `bi` của Superset không đọc được audit). Các test có cha là mart (ví dụ `assert_mart_tien_do_bieu__trang_thai_bieu_khop_nguon` so số dòng mart với `fct_trang_thai_bieu`, và không rỗng; thư mục `tests/mart/`) chạy ở đây.
- `cong_bo_mart`: `dbt run-operation publish_marts --args {models: [...]}` (`macros/publish-marts.sql:8-29`): trước tiên kiểm đủ bảng `audit_*` của mọi mart (thiếu một bảng là lỗi trước khi công bố bảng nào), sau đó với từng bảng chạy `create or replace table <schema thật>.<bảng> as select * from audit_...`. Mỗi bảng là một commit Iceberg nguyên tử (người đọc thấy bản cũ hoặc mới), nhưng KHÔNG nguyên tử cho cả danh sách: giữa hai lệnh, `trang_thai_bieu` có thể đã mới còn `danh_sach_bieu` chưa.

Nếu test ở `ghi_va_kiem_tra` đỏ thì `cong_bo_mart` không chạy, mart giữ bản trước; dashboard vẫn có số cũ (an toàn nhưng cũ).

### 7.5 Thời gian và độ trễ

Lần chạy 21/12/2026 06:00 UTC (13:00 VN): `cdc_state_va_dwh` 18 giây, `dq` 14 giây, `ghi_va_kiem_tra` 12 giây, `cong_bo_mart` 9 giây, `doi_chieu_cdc` 3 giây; cả DAG ~55 giây. Độ trễ tối đa dashboard = trễ sink (≤ 10 giây commit + ≤ 5 giây flush) + chờ đến nhịp 15 phút kế + ~1 phút chạy, tức xấp xỉ 16-17 phút (khớp doc cũ).

### 7.6 Task `doi_chieu_cdc`

- Chạy song song `dq` sau `core` (`core >> reconcile`, dòng 76); KHÔNG nằm trên đường tới `cong_bo_mart` nên đỏ cũng không chặn công bố, nhưng làm run `cdc_lam_moi` có trạng thái thất bại (sau 2 lần thử lại, mỗi lần cách 30 giây) và kích `alert_on_failure`.
- Hàm `doi_chieu_cdc()` (dòng 48-58) chạy `cdc_recon_counts.py` bằng `/opt/venv/bin/python` (venv công cụ có thư viện `trino`; Python của Airflow không có), lấy dòng cuối stdout là JSON, so `abs(lech) > tol`; `tol = CDC_RECON_TOLERANCE` (mặc định 50; biến không có trong compose nên đang dùng mặc định).
- `src/airflow/dags/cdc_recon_counts.py` (29 dòng): kết nối Trino bằng user `dbt`, mật khẩu `TRINO_DBT_PASSWORD`, cert `TRINO_CERT`; với mỗi bảng chạy `select (select count(*) from src_ioc.public.<t>), (select count(*) from iceberg.raw.cdc_state_ioc_public__<t>)` và in `{"report_form": {"nguon":..., "cdc_state":..., "lech": cdc_state - nguon}, ...}`.
- Giới hạn: chỉ so SỐ DÒNG, không so giá trị; dung sai 50 chung cho cả 4 bảng nên bảng `report_form` (269 dòng) lệch 50 thì vẫn qua. Đây là báo động thô; so giá trị xem mục 11.5.

Chạy tay:

```bash
docker exec ioc-airflow airflow dags trigger cdc_lam_moi
docker exec ioc-airflow airflow dags list-runs cdc_lam_moi | head
docker exec ioc-airflow airflow tasks states-for-dag-run cdc_lam_moi <run_id>
docker exec -w /opt/airflow/dags ioc-airflow /opt/venv/bin/python cdc_recon_counts.py   # đối chiếu số dòng tức thì
```

Lỗi thường gặp:

| Triệu chứng | Nguyên nhân khả dĩ |
|---|---|
| `doi_chieu_cdc` đỏ, `lech` lớn dương/âm | sink hoặc connector đang trễ (kiểm mục 11.2-11.3); hoặc nguồn đang bị ghi hàng loạt trong lúc so |
| `ghi_va_kiem_tra` đỏ ở test `..._khop_nguon` | mart không khớp bảng dwh; mart giữ bản cũ |
| `cong_bo_mart` lỗi `chưa có audit_...` | `ghi_va_kiem_tra` chưa tạo bảng audit (chạy lại cả DAG) |
| `cdc_state_va_dwh` chờ lâu | pool `dbt_heavy` (2 slot) đang bị DAG khác giữ; doc kiểm thử cũ ghi một lần chờ 26 phút vì `ingest_raw_*` chạy cùng (`plans/reports/cdc-ioc-laocai-results.md:28`) |

## 8. DAG `ingest_raw_cdc_ioc` và nối vào `core_silver_dwh`

`src/airflow/dags/lakehouse_dag_groups.py:37-38`: mọi model dưới `models/raw/cdc/` thuộc DAG `ingest_raw_cdc_ioc`. DAG này do `lakehouse_ingest_raw.py` dựng giống mọi nhóm `ingest_raw_<nguồn>`:

- lịch `LAKEHOUSE_CRON`, mặc định `0 2 * * *` (02:00 VN), `max_active_runs=1` (dòng 44-45);
- 4 task Cosmos `raw.raw_cdc_state_ioc_public__report_{form,sheet,row,cell}_run` (dbt run từng model; test `AFTER_EACH` nhưng các model này không khai test);
- task cuối `cong_bo_raw` (EmptyOperator) phát Asset `raw_asset("ingest_raw_cdc_ioc")`;
- KHÔNG có task `kiem_tra_nguon` (dòng 57: nhóm CDC không đọc DB nguồn trực tiếp).

`core_silver_dwh` (`src/airflow/dags/lakehouse_core.py:19-24`) có `schedule=[raw_asset(d) for d in _grouped if d.startswith("ingest_raw_")]`: chỉ chạy khi MỌI nhóm `ingest_raw_*`, trong đó có `ingest_raw_cdc_ioc`, đã phát Asset kể từ lần chạy trước. Hệ quả: nếu `ingest_raw_cdc_ioc` hỏng, `core_silver_dwh` đêm đó không tự chạy (đúng với cả nhóm khác). Task đầu của core là `kiem_tra_doi_chieu` (test `assert_recon_latest_ok`): chỉ xét các bảng có ghi vào `gov.recon_result`; 4 bảng cdc_state không tự ghi vào đó (không có post-hook), nên không được cổng này canh.

Đo gần nhất: `ingest_raw_cdc_ioc` có run `2026-12-20T19:00 UTC` (= 02:00 VN 21/12) thực tế chạy 02:01-02:21 UTC, mỗi model 8-22 giây. Giờ thực tế bắt đầu là 02:01 UTC (09:01 VN) chứ không phải đúng 02:00 VN: hệ thống mới bật lại khoảng 4 giờ trước nên Airflow chạy bù (chưa xác minh nguyên nhân, suy từ thời gian chạy container).

Vì sao vẫn cần chạy `ingest_raw_cdc_ioc` ban đêm dù `cdc_lam_moi` đã dựng cdc_state: (a) để `core_silver_dwh` có điều kiện kích hoạt giống mọi nguồn khác; (b) bảo đảm cdc_state mới nhất trước khi core đêm đọc; (c) tự chữa nếu cả ngày `cdc_lam_moi` lỗi.

## 9. Canh giữ: `connect_watchdog`

Files: `src/airflow/dags/connect_watchdog.py` (48 dòng), `connect_watchdog_logic.py` (106 dòng, tách khỏi Airflow để kiểm thử).

Kích hoạt: `*/5 * * * *`, `max_active_runs=1`, `retries=1`, `retry_delay=30s`, không `on_failure_callback` riêng (`connect_watchdog.py:47-48`); `CONNECT_URL` mặc định `http://kafka-connect:8083` (compose đặt, dòng 303).

Phạm vi: TẤT CẢ connector của Connect (cả `iceberg-sink-iot-stations-raw`), không riêng CDC. Chỉ đụng thứ đang `FAILED`; `PAUSED`/`STOPPED`/`RUNNING` bị bỏ qua.

Máy trạng thái (`connect_watchdog_logic.py:185-216`, hàm `step`):

Trạng thái lưu trong Airflow Variable `connect_watchdog_state` (khóa `STATE_KEY`, dòng 100 của `connect_watchdog.py`): `{"restarts": {khóa: n}, "firing": {khóa: {since, value, desc}}}`; khóa = `<connector>/task-<id>` hoặc `<connector>/connector`.

```mermaid
stateDiagram-v2
  [*] --> BinhThuong
  BinhThuong --> LoiLanDau: task/connector FAILED
  LoiLanDau --> DangRestart: n < 3 → restart, n += 1, phát FIRING (1 lần)
  DangRestart --> DangRestart: vẫn FAILED, n < 3 → restart tiếp, chỉ cập nhật alert_state
  DangRestart --> BoCuoc: n = 3 → DỪNG restart, GIỮ FIRING ("cần xử lý tay")
  DangRestart --> BinhThuong: hết FAILED → phát RESOLVED, xóa bộ đếm
  BoCuoc --> BinhThuong: xử lý tay xong, hết FAILED → RESOLVED
```

Từng bước của `watch()` (`connect_watchdog.py:104-122`):

1. Đọc Variable (hỏng JSON thì coi như `{}`).
2. `fetch_statuses`: `GET /connectors?expand=status`. Connect không trả lời thì task lỗi (retry 1 lần) chứ không phát RESOLVED giả.
3. `step(...)` tính trạng thái mới và sự kiện; `restart` chỉ gom vào danh sách `to_restart`.
4. `persist(events, firing)`: ghi `alert_events` + đồng bộ `alert_state` (chỉ rule `connect-task-failed`) trong MỘT giao dịch vào DB IoT bằng role `alert_writer` (`IOT_ALERTS_WRITE_URL`). Lỗi ghi DB thì raise TRƯỚC khi restart và lưu Variable, nên lần sau tính lại, không mất sự kiện.
5. Restart: task FAILED thì `POST /connectors/<tên>/tasks/<id>/restart`; connector FAILED thì `POST /connectors/<tên>/restart?includeTasks=true&onlyFailed=true`. Lỗi gọi REST chỉ ghi log và vẫn tính 1 lần thử.
6. `notify(events)`: ghi log `IOT_ALERT ...` và POST webhook nếu có `ALERT_WEBHOOK_URL` (`iot_alert_rules.py:96-107`).
7. Lưu Variable.

Tham số: `CONNECT_WATCHDOG_MAX_RESTARTS` (mặc định 3, không có trong compose); `TRACE_MAX=300` ký tự dòng đầu của trace lỗi đưa vào mô tả. Mức cảnh báo `critical`, rule `connect-task-failed`; hiện trên trang HTML IoT (`/api/alerts`).

Giới hạn: kết nối đã `PAUSED` thủ công không được canh (nhưng `cdc_slot_watchdog` sẽ bắt vì slot không active, mục 10). Restart chỉ chữa lỗi thoáng qua (mất kết nối catalog), không chữa lỗi cấu hình hay mất slot.

Chạy tay: `docker exec ioc-airflow airflow dags trigger connect_watchdog`. Xem trạng thái: `docker exec ioc-airflow airflow variables get connect_watchdog_state`.

## 10. Canh giữ: `cdc_slot_watchdog` và `cdc_slot_status.py`

Mục đích: Nếu Connect dừng thì Postgres NGHIỆP VỤ vẫn giữ WAL cho slot và có thể làm đầy đĩa của DB đó; DAG báo sớm trước khi chạm trần cứng 2 GB.

Kích hoạt: `*/5 * * * *`, `max_active_runs=1`, `retries=1` (`cdc_slot_watchdog.py:49-51`). Một task `kiem_tra_slot`.

Đầu vào: `cdc_slot_status.py` (28 dòng) chạy bằng `/opt/venv/bin/python`, nối Trino (user `dbt`) và gửi truy vấn truyền thẳng `table(src_ioc.system.query(query => '...'))`:

```sql
select active, coalesce(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn), 0)::bigint as lag_bytes
from pg_replication_slots where slot_name = 'dbz_ioc_cdc'
```

In JSON `{"active": bool, "lag_bytes": int}` hoặc `{}` nếu không có slot.

Quyết định (`cdc_slot_watchdog.py:33-46`):

| Tình huống | Kết quả |
|---|---|
| không thấy slot | lỗi: "CDC đã mất slot, cần dựng lại bằng setup-cdc-ioc-laocai.sh" |
| `active = false` | lỗi: "slot KHÔNG active (Debezium không đọc)" |
| `lag > CDC_SLOT_WARN_MB` (mặc định 500 MB; biến không có trong compose) | lỗi: "WAL giữ N MB, vượt ngưỡng" |
| còn lại | ghi log `slot ..: active=True, WAL chưa xác nhận X MB` |

Báo bằng cách làm task lỗi: sau 2 lần (1 retry) kích `alert_on_failure` (log, kèm webhook nếu đặt). Khác `connect_watchdog`, DAG này KHÔNG ghi vào trang cảnh báo IoT.

Điểm yếu: (1) chỉ kiểm `active` và `lag_bytes`, không đọc `wal_status` (`reserved`/`extended`/`unreserved`/`lost`) hay `safe_wal_size`; một slot đã `lost` có thể vẫn hiện trong `pg_replication_slots` (lúc đó `active=false`, nên vẫn bị bắt qua điều kiện `active`). (2) phụ thuộc Trino: Trino chết thì báo lỗi "Không đọc được slot qua Trino", dễ nhầm với sự cố slot. (3) `lag` đo bằng `pg_current_wal_lsn` nên gồm cả WAL do ghi bảng khác của DB nghiệp vụ; nhờ heartbeat `confirmed_flush_lsn` vẫn tiến nên không dương tính giả khi 4 bảng yên lặng.

Chạy tay: `docker exec ioc-airflow airflow dags trigger cdc_slot_watchdog` hoặc truy vấn mục 11.3.

## 11. RUNBOOK

Quy ước: lệnh chỉ đọc dùng mặc định; lệnh ghi/xóa có chú thích CẢNH BÁO. Các truy vấn Trino chạy được trong container airflow:

```bash
docker exec -i -w /opt/loader ioc-airflow /opt/venv/bin/python - <<'PY'
import lakehouse_writer as lake
cur = lake.connect().cursor()
print(lake.q(cur, "select 1"))   # thay bằng SQL cần chạy
PY
```

### 11.1 Hai connector hoặc task FAILED

1. Xem trạng thái và trace:
   ```bash
   docker exec ioc-kafka-connect curl -s localhost:8083/connectors/cdc-ioc-source/status
   docker exec ioc-kafka-connect curl -s localhost:8083/connectors/iceberg-sink-raw-cdc-ioc/status
   docker logs --since 30m ioc-kafka-connect 2>&1 | grep -E "ERROR|FAILED|Exception" | tail -30
   ```
2. Xem `connect_watchdog` đã restart mấy lần: `docker exec ioc-airflow airflow variables get connect_watchdog_state`. Còn dưới 3 lần thì chờ nhịp 5 phút kế.
3. Hết 3 lần ("cần xử lý tay"): restart tay `POST /connectors/<tên>/restart?includeTasks=true&onlyFailed=true`. Nguyên nhân thường gặp:
   - sink: `dwh-postgres` (catalog) khởi động lại hoặc S3 SeaweedFS lỗi; chờ DB lên rồi restart;
   - source: mật khẩu `ioc_cdc_repl` đổi (cập nhật `CDC_REPL_PASSWORD` và recreate container Connect vì biến chỉ đọc lúc tạo container, `setup-cdc-ioc-laocai.sh:22`), quyền hoặc publication bị mất (restore DB), slot `lost`.
4. Trong lúc source FAILED, WAL của nguồn đang bị giữ (mục 11.3); không để quá vài giờ.
5. Không phục hồi được bằng restart, nghi mất slot: sang mục 11.4.

### 11.2 Lag lớn (dashboard chậm hơn 15-20 phút)

Đi từng chặng từ nguồn xuống để tìm điểm tắc:

| Chặng | Kiểm tra | Dấu hiệu tắc |
|---|---|---|
| Slot / Debezium | truy vấn 11.3: `confirmed_flush_lsn` đứng, `lag` tăng | connector FAILED/PAUSED, hoặc Debezium chậm (batch lớn) |
| Topic | `rpk topic describe raw.cdc_ioc_public__<t> -p` (`HIGH-WATERMARK` tăng chưa?) | Debezium không phát |
| Sink | `rpk group describe connect-iceberg-sink-raw-cdc-ioc` cột `LAG` | `LAG` > 0 kéo dài: sink lỗi hoặc commit chậm (mặc định commit mỗi 10 giây) |
| Changelog | `select max(_ts_ms) from iceberg.raw.cdc_ioc_public__<t>` đổi `from_unixtime(.../1000)` so giờ hiện tại | changelog cũ hơn nguồn |
| cdc_state / mart | `airflow dags list-runs cdc_lam_moi` | run lỗi/đang chờ pool `dbt_heavy` |

Giao dịch lớn ở nguồn (một lần cập nhật hàng trăm nghìn ô) làm Debezium nhận cả khối khi commit, nên lag tạm tăng; sink giữ `max.message.bytes` 16 MB. Chưa đo ngưỡng cụ thể (bộ sinh `cdc-change-generator.py big-txn` có sẵn cho sandbox, mục 13).

### 11.3 Dung lượng WAL và slot

Truy vấn chỉ đọc (nguồn):

```sql
select slot_name, active, wal_status,
       pg_size_pretty(safe_wal_size) as con_lai_truoc_khi_mat,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), confirmed_flush_lsn)) as wal_chua_xac_nhan
from pg_replication_slots where slot_name = 'dbz_ioc_cdc';
select pg_size_pretty(sum(size)) as tong_pg_wal from pg_ls_waldir();
```

Chạy qua `docker exec ioc-laocai-pg18 psql -U postgres -d ioc_laocai -c "..."` (hoặc qua Trino `src_ioc.system.query`). Đo hiện tại: `reserved`, ~2,0 GB còn lại, 120 byte chưa xác nhận, `pg_wal` 992 MB (bao gồm WAL bình thường, không chỉ của slot).

Ý nghĩa `wal_status`: `reserved` bình thường; `extended` đang giữ vượt `max_wal_size` nhưng còn trong trần; `unreserved` sắp mất (checkpoint kế có thể xóa); `lost` đã mất, slot vô dụng. Ngưỡng của chúng ta: cảnh báo 500 MB (`cdc_slot_watchdog`), trần cứng 2 GB.

Ước lượng thời gian an toàn: WAL tăng bao nhiêu mỗi giờ phụ thuộc tải DB nghiệp vụ (cả bảng ngoài 4 bảng CDC); chưa đo ở hệ này. Heartbeat tự tăng ~0,6 KB/phút (đo: ~1,7 KB/3 phút). Cần số liệu thật thì lấy `pg_current_wal_lsn()` hai thời điểm cách nhau 1 giờ.

### 11.4 Slot bị hủy hoặc mất, phải snapshot lại

Dấu hiệu: `cdc_slot_watchdog` báo "không thấy slot" hoặc `wal_status='lost'`; log Connect có lỗi về slot không tồn tại hoặc "requested WAL segment has already been removed".

Hậu quả: các thay đổi giữa lúc slot mất và lúc dựng lại KHÔNG có trong changelog. Quan trọng: nếu chỉ tạo lại slot và giữ nguyên changelog thì dòng bị XÓA ở nguồn trong khoảng đó vẫn tồn tại trong `cdc_state` (sự kiện `d` chưa bao giờ được ghi). Vì vậy cần snapshot lại và dựng sạch changelog + cdc_state.

Quy trình (CẢNH BÁO: ghi/xóa; làm khi không phải 02:00-05:00 và báo trước, dashboard sẽ cũ cho đến khi xong; snapshot ban đầu ghi nhận khoảng 90 giây đọc nguồn và dưới 3 phút vào Iceberg, `plans/reports/cdc-ioc-laocai-results.md:20`):

1. Dừng làm mới: `airflow dags pause cdc_lam_moi` (và không chạy `ingest_raw_cdc_ioc`).
2. Xóa 2 connector và slot: `bash scripts/tools/setup-cdc-ioc-laocai.sh off` (script xóa connector, chờ slot ngừng active, `pg_drop_replication_slot`, dòng 40-50). Chú ý: script `off` CHƯA chạy thử trên hệ này (`plans/reports/cdc-ioc-laocai-results.md:40`).
3. Xóa offset cũ của connector, nếu không Debezium có thể bỏ qua snapshot trong khi slot mới bắt đầu muộn (hụt dữ liệu; cảnh báo ở `plans/reports/cdc-ioc-laocai-results.md:41`). Với connector đã xóa, nếu Connect không cho xóa offset thì tạm đăng ký lại ở trạng thái dừng rồi `DELETE /connectors/cdc-ioc-source/offsets` (cần dừng connector trước: `PUT .../stop`). Đã đo `GET .../offsets` hoạt động ở bản này; chưa thử `DELETE` (chưa xác minh).
4. Dọn dữ liệu cũ để snapshot sạch: xóa topic 4 bảng (`rpk topic delete raw.cdc_ioc_public__report_*`) hoặc chấp nhận để hết hạn; dựng lại bảng changelog (`truncate table iceberg.raw.cdc_ioc_public__report_<t>`; sink sẽ tự tạo lại nếu `drop`) và dựng lại cdc_state bằng `dbt run -s tag:cdc --full-refresh`.
5. Đăng ký lại: `bash scripts/tools/setup-cdc-ioc-laocai.sh` (idempotent; tạo role/publication nếu thiếu, tạo topic điều phối nếu thiếu, `PUT` hai connector, dòng 87-90). Nên kiểm `wal_level`, role và publication còn nguyên nếu DB vừa được restore (mất slot/publication/role là hệ quả của restore, `plans/reports/cdc-ioc-laocai-results.md:49`).
6. Chờ snapshot xong (`docker logs -f ioc-kafka-connect`; topic `HIGH-WATERMARK` ngừng tăng; `rpk group describe` có `LAG` 0).
7. Dựng cdc_state: `docker exec ioc-airflow airflow dags trigger cdc_lam_moi` hoặc chạy tay dbt với `--full-refresh` cho 4 model `tag:cdc`.
8. Kiểm khớp (mục 11.5), rồi `airflow dags unpause cdc_lam_moi`.

### 11.5 Kiểm lệch giữa nguồn và `cdc_state` bằng SQL cụ thể

(a) Số dòng 4 bảng (đã có sẵn trong `doi_chieu_cdc`):

```sql
select (select count(*) from src_ioc.public.report_sheet) as nguon,
       (select count(*) from iceberg.raw.cdc_state_ioc_public__report_sheet) as state;
```

(b) Khóa lệch và giá trị lệch (đã chạy trên `report_sheet`: 0, 0, 0). Chạy được với `report_form` và `report_sheet`; với `report_cell` (1,4 triệu dòng) nên chạy lúc ít tải, máy chỉ có 10 GB RAM:

```sql
select count_if(c.id is null)  as chi_co_o_nguon,
       count_if(s.id is null)  as chi_co_o_state,
       count_if(s.id is not null and c.id is not null
                and (s.status is distinct from c.status
                  or s.row_version is distinct from c.row_version
                  or s.current_version is distinct from c.current_version)) as khac_gia_tri
from src_ioc.public.report_sheet s
full join iceberg.raw.cdc_state_ioc_public__report_sheet c on s.id = c.id;
```

(c) Danh sách khóa lệch (khi (b) khác 0):

```sql
select s.id as id_nguon, c.id as id_state, c._op, c._loaded_at
from src_ioc.public.report_sheet s full join iceberg.raw.cdc_state_ioc_public__report_sheet c on s.id = c.id
where s.id is null or c.id is null limit 50;
```

Diễn giải: `chi_co_o_state` > 0 gần như chắc là sự kiện delete bị mất (mục 11.4) hoặc lỗi giải mã; `chi_co_o_nguon` > 0 là thay đổi chưa tới (kiểm lag 11.2) hoặc connector bỏ sót; `khac_gia_tri` > 0 trong khi `chi_co_o_*` = 0 là sự kiện update chưa tới hoặc sai thứ tự.

(d) Chữ ký toàn bảng (so sánh một bảng nhỏ). Tùy theo cột cần so, ví dụ cho `report_form`:

```sql
select count(*), sum(sort_order) as s1, count_if(locked_at_utc is not null) as khoa
from src_ioc.public.report_form;
select count(*), sum(sort_order), count_if(locked_at_utc is not null)
from iceberg.raw.cdc_state_ioc_public__report_form;
```

(e) Đối chiếu có ghi nhật ký của dbt (chạy tay, ghi vào `gov.recon_result`): `dbt run-operation cdc_recon_all` (macro `cdc-current-state-from-changelog.sql:51-58`, gọi `recon_adhoc` cho 4 bảng).

(f) Ghi chú thời điểm: nguồn vẫn đổi trong lúc so; dung sai trong `cdc_lam_moi` là 50 dòng. So lại sau 1-2 phút nếu chênh nhỏ.

### 11.6 Schema nguồn đổi cột

Hành vi (theo mã, chưa thử trên hệ này trừ trường hợp có kịch bản `add-column` trên sandbox):

- Thêm cột nullable: publication không có danh sách cột (đo: `pg_publication_tables.attnames` liệt kê đủ cột) nên cột mới tự vào luồng. Sự kiện đầu tiên mang cột mới làm sink tự thêm cột vào changelog (`evolve-schema-enabled`, `schema-force-optional`). `cdc_current_state` lấy giao của cột nguồn (đọc `src_ioc`) và cột changelog nên cột mới chỉ vào cdc_state sau khi (i) changelog đã có cột và (ii) trình chạy dbt kế tiếp (`on_schema_change='append_new_columns'`). Dòng cũ có giá trị NULL ở cột mới đến khi chúng đổi lần nữa; muốn điền ngay cần snapshot lại (mục 11.4).
- Silver chọn cột theo danh sách tường minh (`models/silver/stg_report_form.sql:1`, `stg_report_sheet.sql:1`, hợp đồng cột bắt buộc), nên cột mới không tự tới silver/mart; phải sửa model và hợp đồng.
- Xóa cột, đổi tên, đổi kiểu: chưa xác minh. Dự kiến: xóa/đổi tên cột làm macro bỏ cột đó khỏi `select` nhưng cột cũ vẫn tồn tại trong bảng cdc_state; đổi kiểu có thể làm `cast` lỗi ở bước giải mã. Không được tự thử trên nguồn thật.
- Bảng nguồn mới cần CDC: thêm vào publication (`alter publication dbz_ioc_cdc add table ...`), `REPLICA IDENTITY FULL`, `table.include.list` rồi `PUT config`, thêm model `raw_cdc_state_*` và `cdc_tables`, `_sources_cdc.yml`, `GRANT SELECT` cho `ioc_cdc_repl`. Sau khi thêm bảng vào publication, Debezium `initial` chỉ snapshot khi chưa có offset; bảng thêm sau có thể không được snapshot (chưa xác minh `snapshot.mode`/`snapshot.include.collection.list` ở bản này).

### 11.7 Nạp lại từ đầu (rebuild)

| Mục tiêu | Cách | Rủi ro |
|---|---|---|
| Dựng lại cdc_state từ changelog hiện có | `dbt run -s tag:cdc --full-refresh` trong container airflow | Chỉ đúng nếu changelog đầy đủ; nhanh |
| Dựng lại changelog + cdc_state | mục 11.4 (snapshot lại) | dashboard cũ trong lúc làm |
| Chỉ làm mới mart | `airflow dags trigger cdc_lam_moi` | |

Lưu ý khi `--full-refresh` đúng lúc `cdc_lam_moi` chạy: hai dbt cùng ghi một bảng. Pause DAG trước (mục 12.2).

## 12. Vì sao ban đêm tách khỏi pipeline 02:00 và các điểm cần chú ý

### 12.1 Cơ chế tách

- `cdc_lam_moi` chỉ có lịch 05:00-23:45 (`5-23` giờ), nên nghỉ từ 00:00 đến 04:59. Pipeline đêm (`ingest_raw_*` 02:00 → `core_silver_dwh` → `mart_*`; `iceberg_maintenance` 03:30) hoạt động trong khoảng này.
- Cả hai pipeline GHI CÙNG các bảng: `cdc_lam_moi` dựng `stg_report_form`, `stg_report_sheet`, `dim_bieu`, `dim_ky`, `fct_trang_thai_bieu`, 5 dq và 7 mart; `core_silver_dwh` và `mart_*` cũng dựng chúng (mỗi lần `create or replace`, dbt Iceberg). Chồng nhau sẽ có ghi tranh chấp hoặc bản cũ ghi đè bản mới.
- `cdc_enabled`: biến dbt (`dbt_project.yml:21`) chọn nguồn cho kho `stc` trong silver; `false` quay về `raw_public__report_*` (batch) và `enabled=var('cdc_enabled')` tắt 4 model cdc_state (`raw_cdc_state_*`). Chuyển cờ cần parse lại manifest và thống nhất với DAG: khi tắt, `cdc_lam_moi` không còn gốc để chọn (`ROOTS` tìm theo tên model không còn tồn tại), vì vậy phải pause `cdc_lam_moi` (chưa xác minh hành vi chính xác).

### 12.2 `max_active_runs=1` KHÔNG chặn chồng lấn giữa các DAG

Docstring ở `lakehouse_cdc_refresh.py:6` viết "Không trùng lịch với pipeline đêm (max_active_runs=1; ban đêm DAG này không chạy)". `max_active_runs=1` chỉ giới hạn số run đồng thời CỦA CHÍNH DAG `cdc_lam_moi`. Sự an toàn thật chỉ đến từ khung giờ. Các rủi ro còn lại:

- pipeline đêm kéo dài quá 05:00 (hôm 21/12 `core_silver_dwh` và các mart kết thúc trước 03:00 UTC nhưng đó là ngày chạy bù, nên chưa có số liệu ban đêm thường lệ);
- người vận hành chạy tay `core_silver_dwh`, `mart_*` hoặc `ingest_raw_*` ban ngày trong lúc `cdc_lam_moi` chạy (hai bên đều dùng pool `dbt_heavy` 2 slot nhưng điều đó chỉ hạn chế số task, không loại trừ nhau);
- chạy `dbt ... --full-refresh` tay.

Khuyến nghị vận hành: trước khi chạy tay thao tác ghi, `airflow dags pause cdc_lam_moi`, xong thì `unpause`; kiểm không có run đang chạy bằng `airflow dags list-runs cdc_lam_moi`.

### 12.3 `snapshot.mode=initial` và đặt lại connector

`initial` = chụp khi chưa có offset, còn lại chỉ stream. Hệ quả: xóa rồi tạo lại connector cùng tên giữ nguyên offset trong `_connect_offsets`, nên không tự snapshot lại; xem mục 11.4 bước 3.

### 12.4 Các lưu ý khác

- Bảo trì `iceberg_maintenance` (03:30): chạy `optimize`, `expire_snapshots`, `remove_orphan_files` cho mọi bảng thường của schema `raw`, `silver`, `dwh`, `dq`, `gov`, `mart_*`, `audit_*` (`macros/governance/iceberg-maintenance.sql:9-24`), tức cả bảng changelog mà sink đang ghi. Khi 4 bảng không đổi (như hiện nay) không có xung đột. Khi có thay đổi lúc 03:30, Iceberg dùng ghi lạc quan: `optimize` có thể thất bại do commit đồng thời; chưa xác minh sự cố thực tế.
- Giới hạn ngày: 4 bảng đang ở mức rất yên lặng (mọi sự kiện cuối ở 11/12/2026), nên một số hành vi dưới tải (độ trễ, giao dịch lớn) chưa quan sát được ở hệ thật; phần có đo (độ trễ đầu-cuối, snapshot, restart) dựa vào `plans/reports/cdc-ioc-laocai-results.md` và doc cũ.

## 13. Sandbox `ioc-cdc-sandbox`, giả lập thay đổi, quan sát, OpenMetadata

### 13.1 `ioc-cdc-sandbox` và các script

- Container `ioc-cdc-sandbox` (profile `cdc`, `postgres:18`, `mem_limit 256m`, WAL logic, `max_slot_wal_keep_size=2GB`, `docker-compose.yml:328-345`): bản sao 4 bảng `report_*` của nguồn để thử nghiệm pha 09. Hiện đang chạy nhưng KHÔNG nằm trong luồng sản xuất: 0 replication slot (đo), không connector nào trỏ tới (`GET /connectors` chỉ có 3 connector: `cdc-ioc-source`, `iceberg-sink-raw-cdc-ioc`, `iceberg-sink-iot-stations-raw`), dữ liệu đứng yên (1 629 sheet, 1 435 627 ô, lệch 2 và ~860 so với nguồn). Các file cấu hình di sản còn trong repo: `infra/cdc/connectors/debezium-source-cdc-sandbox.json` (slot/publication `dbz_lakehouse_cdc`, qua `gateway:5442`), `iceberg-sink-raw-cdc.json`; topic di sản `raw.cdc_public__report_*`. Báo cáo kiểm thử nói có thể bỏ (`plans/reports/cdc-ioc-laocai-results.md:31`, chủ dự án quyết).
- `scripts/tools/cdc-sandbox-seed-from-source.sh`: `pg_dump` CHỈ ĐỌC 4 bảng từ `ioc-laocai-pg18` sang sandbox, tạo role `cdc_repl`, `cdc_reader`, `REPLICA IDENTITY FULL`, publication `dbz_lakehouse_cdc` (dòng 112-159). Nếu sandbox đã có bảng thì bỏ qua sao chép; `--force` xóa và làm lại. Cần `CDC_REPL_PASSWORD`, `CDC_READER_PASSWORD`.
- `scripts/tools/cdc-change-generator.py`: bộ sinh thay đổi CHỈ ghi sandbox (không đụng `ioc-laocai-pg18`, `SANDBOX="ioc-cdc-sandbox"` dòng 22). Kịch bản `insert`, `update`, `delete`, `add-column` (thêm cột `cdc_ghi_chu` vào `report_form`), `big-txn` (mặc định 100 000 ô trong 1 giao dịch), `marker` (đo độ trễ đầu-cuối). Dữ liệu sinh có tiền tố `cdc_gen`. Gọi qua `scripts/tests/test-cdc.sh scenario <tên>`; các lệnh khác của file test: `setup`, `recon`, `latency`, `restart-connect`, `restart-redpanda`, `all`, `teardown`.
- `scripts/tools/gia-lap-cdc.sh` (KHÔNG ghi sandbox): giả lập cán bộ thao tác trực tiếp trên `ioc-laocai-pg18` bằng role `ioc_cdc_demo` (dòng 14). Chỉ đụng 4 bảng, sheet giả mang `source='gia_lap_cdc'` và chỉ sửa/xóa trên chính chúng. Mỗi `tick` chọn ngẫu nhiên: <25% (hoặc chưa có sheet giả) tạo sheet kỳ hôm nay + 1 dòng + 3 ô; 25-80% sửa/thêm một ô `so_lieu`; 80-95% đổi trạng thái theo vòng đời `nhap` → `cho_duyet` → `da_duyet`/`tra_lai` → `nhap`; 5% xóa một ô. Lệnh: `once`, `run [giây] [số thao tác]`, `status`, `clean`. `run` tự nghỉ 02:00-05:00 (`in_batch_window`, dòng 60; ngủ 300 giây); khoảng giữa hai tick: nếu không truyền giây thì 5-10 giây trong giờ hành chính 08:00-17:00 và 60 giây ngoài giờ (dòng 70). Phải `clean` trước 02:00 để dữ liệu giả không vào dashboard chính thức qua pipeline đêm. Cảnh báo: dữ liệu giả chạm vào DB nguồn thật, nên mọi hệ quả (changelog, cdc_state, mart) là thật cho đến khi `clean`.
- `scripts/tools/xem-cdc.sh`: một lần in 4 chặng số sheet giả lập (nguồn → changelog hôm nay → cdc_state → mart `trang_thai_bieu` kỳ hôm nay). Dùng `watch -n 10`. Cần `TRINO_ADMIN_PASSWORD` trong `.env`.
- `scripts/demo/flows/c-cdc.sh` và DAG `demo_c_cdc` (`src/airflow/dags/demo_dag_c_cdc_va_d_iot.py`): kịch bản demo 6 bước (kiểm connector, nhập liệu dòng tiền tố `demo_cdc_`, xem sự kiện Redpanda, changelog Iceberg, dbt merge, đối chiếu). Cần Connection Airflow `cdc_ioc_demo`. Ghi vào nguồn thật dòng demo; `reset` xóa chúng.

### 13.2 `om-sync-cdc.py` (OpenMetadata)

`scripts/tools/om-sync-cdc.py`: idempotent, mỗi lần chạy:

1. `PUT` dịch vụ pipeline `ioc-kafka-connect` (kiểu `CustomPipeline`).
2. Với 2 connector (`cdc-ioc-source`, `iceberg-sink-raw-cdc-ioc`): đọc trạng thái `GET http://localhost:8083/connectors/<tên>/status`, đọc độ trễ slot qua `docker exec ioc-laocai-pg18 psql ... pg_replication_slots` (hàm `slot_lag`), `PUT` pipeline kèm mô tả và trạng thái `Successful`/`Failed` (mọi task RUNNING = thành công).
3. Với mỗi bảng, dựng một đường lineage: bảng nguồn `ioc-laocai-nguon.ioc_laocai.public.<t>` → topic `ioc-redpanda."raw.cdc_ioc_public__<t>"` → `iceberg.raw.cdc_ioc_public__<t>` → `iceberg.raw.cdc_state_ioc_public__<t>` → `iceberg.silver.stg_<t>`. Cạnh nào thiếu thực thể thì bỏ qua; `report_row`, `report_cell` dừng ở cdc_state (không có `stg_report_row/cell`).

Lịch: nằm trong `scripts/tools/om-sync-all.sh:14`, được gọi bởi crontab của máy (`0 6 * * 1-6 ... om-sync-all.sh --no-profiler` và `0 6 * * 0 ... om-sync-all.sh`), chứ không phải một DAG Airflow. Cần OpenMetadata đang chạy và `.env` đã nạp. Trạng thái trên OpenMetadata chỉ cập nhật theo lần chạy (hằng ngày 06:00), không thời gian thực.

## 14. Chỗ mã khác doc cũ hoặc doc lạc hậu

So với `docs/guides/cdc-lien-tuc-den-dashboard.md` và các nguồn kèm theo:

| # | Doc/chú thích cũ | Mã thực tế |
|---|---|---|
| 1 | Doc cũ: "Ban đêm cdc_lam_moi không chạy" | Đúng, nhưng chính xác là nghỉ 00:00-04:59 (cron `5-23`), không chỉ 02:00-05:00 |
| 2 | Doc cũ: `om-sync-cdc.py` "cron 06:00" | Chạy qua `om-sync-all.sh` từ crontab máy, thứ Hai-thứ Bảy `--no-profiler`, Chủ nhật bản đầy đủ (mục 13.2) |
| 3 | `lakehouse_cdc_refresh.py:6` ghi an toàn nhờ `max_active_runs=1` | `max_active_runs` chỉ giới hạn trong DAG; chống chồng lấn với `core_silver_dwh`/`mart_*` chỉ nhờ khung giờ (mục 12.2) |
| 4 | Doc cũ: "mart_tien_do_bieu, mart_chat_luong_du_lieu" làm mới | Thực tế 7 trong 8 mart của hai nhóm này; `mart_tien_do_bieu__so_lieu_da_duyet` không thuộc luồng 15 phút |
| 5 | Doc cũ: "Chỉ report_form và report_sheet có model phía sau" | Đúng cho silver, nhưng phía sau còn `dim_bieu`, `dim_ky`, `fct_trang_thai_bieu`, 5 dq và 7 mart (mục 7.1) |
| 6 | Chú thích macro `cdc-current-state-from-changelog.sql:35` nói delete theo "REPLICA IDENTITY DEFAULT" | 4 bảng đang `FULL` (đo `relreplident='f'`; script `setup...:76-78`) nên sự kiện delete mang đủ ảnh cũ; macro vẫn đặt NULL, kết quả đúng |
| 7 | `plans/reports/cdc-ioc-laocai-results.md:46`: "`connect_watchdog` KHÔNG canh độ trễ slot (chưa sửa)" | Đã có DAG `cdc_slot_watchdog` (mục 10) |
| 8 | `scripts/tools/gia-lap-cdc.sh:8,11` ghi "mặc định 8 giây" và "02:00-04:30" | Mã: 5-10 giây giờ hành chính / 60 giây ngoài giờ, nghỉ 02:00-05:00 (dòng 60-70). Doc cũ đã đúng |
| 9 | Doc cũ: tên 2 connector | Cấu hình đang chạy khớp file; ngoài ra Connect còn connector `iceberg-sink-iot-stations-raw` (IoT) |
| 10 | Mô tả `max_slot_wal_keep_size` như cấu hình repo | Không nằm trong `docker-compose.yml` của nguồn; đặt trong `postgresql.auto.conf` của volume (mục 2.1) |

## 15. Điểm cần lưu ý và rủi ro

1. Cấu hình `wal_level` và `max_slot_wal_keep_size` của DB nguồn không có trong repo; dựng lại volume hoặc restore thì mất (cùng slot/publication/role). Nên thêm vào `command:` của compose hoặc một script kiểm.
2. `setup-cdc-ioc-laocai.sh off` rồi bật lại không xóa offset connector; có thể bỏ qua snapshot và hụt thay đổi. Cần bổ sung bước `stop` + `DELETE offsets` hoặc dùng tên connector mới (đã nêu trong báo cáo cũ, chưa sửa script).
3. Topic giữ 7 ngày: sink hoặc `cdc_lam_moi` ngừng lâu hơn 7 ngày thì mất sự kiện, chỉ phục hồi bằng snapshot lại.
4. `doi_chieu_cdc` chỉ so số dòng với dung sai 50 chung cho 4 bảng, không so giá trị. Một update bị mất vẫn qua. Nên bổ sung so chữ ký (mục 11.5 d) hoặc chạy `cdc_recon_all` theo lịch.
5. Cổng `assert_recon_latest_ok` của `core_silver_dwh` không canh cdc_state vì 4 model này không ghi `gov.recon_result`.
6. `cdc_lam_moi` và pipeline đêm chung bảng đích; chỉ khung giờ ngăn chồng lấn (mục 12.2). Chạy tay ban ngày phải pause trước.
7. `cdc_slot_watchdog` báo bằng lỗi task (webhook trống mặc định, không lên trang IoT); `connect_watchdog` mới ghi vào trang IoT. Nếu `ALERT_WEBHOOK_URL` không đặt thì cảnh báo của `cdc_slot_watchdog`, `doi_chieu_cdc` chỉ nằm trong log Airflow.
8. Bộ lọc incremental dựa vào đồng hồ máy Connect (`_ts_ms`); đồng hồ nhảy lùi hoặc ghi song song nhiều partition (hiện 1) sẽ phá giả định.
9. `dq_sheet_da_duyet_thieu_so_lieu` phụ thuộc bảng phẳng batch đêm; sheet duyệt ban ngày xuất hiện ở danh sách lỗi đến sáng hôm sau (mục 7.3).
10. `publish_marts` nguyên tử theo từng bảng, không theo cả mart: giữa hai bảng có thể thấy trạng thái lệch ngắn.
11. Sandbox `ioc-cdc-sandbox` còn chạy (256 MB RAM) nhưng không dùng; topic và bảng di sản còn lại.
12. Bảng `report_form` có dòng JSON ~1,5 MB: trần 16 MB đang đủ; cấu hình hiện đặt ở 3 nơi (topic, producer Connect, `max.message.bytes`).

## 16. Chưa xác minh

- Hành vi Debezium khi đặt lại offset hoặc `DELETE /connectors/cdc-ioc-source/offsets` ở phiên bản 3.7.1 (không thử, không được phép ghi).
- Tham số retry nội bộ của source khi đứt kết nối Postgres (không đặt `errors.*`).
- Hành vi Cosmos/dbt khi `select` rỗng (mục 7.1).
- Cơ chế chi tiết của bộ điều phối commit sink (chỉ dựa thiết kế plugin).
- Xóa cột, đổi tên, đổi kiểu cột nguồn (mục 11.6); thêm bảng vào publication sau khi connector đã có offset.
- Xung đột `optimize`/`expire_snapshots` 03:30 với commit của sink khi nguồn đang ghi.
- Tốc độ tăng WAL của nguồn dưới tải bình thường; thời gian từ lúc connector dừng đến lúc chạm trần 2 GB.
- Độ trễ đầu-cuối đo thực tế dưới tải (số liệu 16-17 phút là tính từ cấu hình và một lần chạy; các bảng đang yên lặng).
- Giờ khởi động thực tế của run 02:00 ngày 21/12 (chạy bù do hệ thống khởi động lại hay do nguyên nhân khác).
- Quan hệ giữa `ALERT_WEBHOOK_URL` thực tế (trống) và việc có ai nhận cảnh báo.
