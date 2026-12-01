# Phase 10 — Camera: luồng thời gian thực (Redpanda → ClickHouse TTL) — máy 32 GB

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D4, D6 · bản vẽ: "10k camera, lưu N ngày rồi xóa, lọc theo ngày lịch sử"

## Overview
- **Ưu tiên:** Theo nhu cầu · **Trạng thái:** Chờ đặc tả camera + 32 GB · **Ước lượng:** 4–6 ngày
- Dashboard trạng thái 10k camera gần thời gian thực + lịch sử N ngày tự xóa.

## Key Insights
- **Không truyền video** qua pipeline — chỉ sự kiện/trạng thái/metadata (video thuộc VMS).
- Ước tính: 10k camera × 1 sự kiện/10 giây ≈ 1.000 msg/s → 1 broker đủ ở dev; prod 3 broker.
- "Xóa sau N ngày" là tính năng TTL gốc của ClickHouse; Iceberg không hợp cho xóa theo hàng liên tục.

## Requirements
- Topic `camera.status`, `camera.events` (khóa = `camera_id`, 6–12 partition), hợp đồng qua Schema Registry.
- ClickHouse: bảng Kafka engine → materialized view → `MergeTree` có `TTL ts + INTERVAL N DAY`; bảng trạng thái mới nhất (`ReplacingMergeTree`).
- Kho lạnh dài hạn trên Iceberg **nếu** governance yêu cầu.
- Bộ giả lập 10k camera để thử tải.

## Architecture
`API camera →(WSO2)→ Redpanda → ClickHouse (N ngày, TTL) → dashboard thời gian thực` ; nhánh tùy chọn `Redpanda → Iceberg (lạnh)`.

## Related Code Files
- Tạo: `infra/clickhouse/`, `scripts/streaming/camera-simulator.py`, `src/streaming/` (schema Avro/JSON), service `clickhouse` (profile `streaming`)

## Implementation Steps
1. Chốt đặc tả dữ liệu camera và N ngày.
2. Tạo topic + schema; giả lập 10k camera.
3. Dựng ClickHouse, bảng/MV/TTL; trạng thái mới nhất.
4. Dashboard (Metabase có driver ClickHouse; hoặc Grafana nếu cần làm mới từng giây — chốt khi có đặc tả).
5. Thử tải, đo độ trễ, kiểm TTL xóa đúng; đối chiếu số sự kiện gửi ↔ nhận.

## Todo List
- [ ] Đặc tả · [ ] topic + schema · [ ] giả lập · [ ] ClickHouse + TTL · [ ] dashboard · [ ] thử tải + đối chiếu

## Success Criteria
- 10k camera giả lập, 1.000 msg/s ổn định; trạng thái mới nhất trễ < vài giây; truy vấn lịch sử N ngày < 2 giây; dữ liệu quá N ngày bị xóa; không mất sự kiện (đối chiếu đếm).

## Risk Assessment
- Phụ thuộc đặc tả camera chưa có; RAM cần 32 GB.

## Security Considerations
- Vị trí camera có thể nhạy cảm (hạ tầng an ninh) → phân quyền dashboard theo vai trò.

## Next Steps
- Phase 12 (bản đồ camera).
