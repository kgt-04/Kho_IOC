# Phase 12 — Khai thác GIS / Map / App + API qua WSO2 — máy 32 GB

## Context Links
- [ADR-001](../../docs/adr/adr-001-lakehouse-target-architecture.md) D9 · bản vẽ: "khai thác: BI, GIS, Map, report…" · `raw.dl_ban_ghi` có `lat/lng`

## Overview
- **Ưu tiên:** Theo nhu cầu · **Trạng thái:** Chờ yêu cầu GIS · **Ước lượng:** 3–5 ngày
- Phục vụ bản đồ và ứng dụng khác bằng một **serving DB** truy vấn nhanh, xuất API qua WSO2.

## Key Insights
- Trino không phải kho phục vụ API độ trễ thấp/bản đồ → đẩy mart cần thiết sang PostGIS (reverse ETL).
- WSO2 nên dùng bản sẵn có của tổ chức (nếu có) để thống nhất xác thực và quản lý API.

## Requirements
- PostGIS: bảng không gian từ `mart_*` (điểm phản ánh, camera, đơn vị hành chính).
- Dịch vụ không gian: `pg_featureserv`/`pg_tileserv` (nhẹ) hoặc GeoServer (WMS/WFS) — chọn theo đội GIS.
- API dữ liệu (REST) qua WSO2: xác thực, rate-limit, nhật ký truy cập.
- Nhánh vào: API camera/hệ thống khác → WSO2 → Redpanda.

## Architecture
`mart_* → (dbt/Trino INSERT) → PostGIS → feature/tile service → WSO2 → GIS/Map/App`

## Related Code Files
- Tạo: `infra/postgis/`, model xuất dữ liệu sang PostGIS, cấu hình API trên WSO2 (theo quy trình tổ chức)

## Implementation Steps
1. Thu thập yêu cầu GIS (lớp bản đồ, định dạng, tần suất cập nhật).
2. Dựng PostGIS + dịch vụ không gian; đẩy dữ liệu từ mart.
3. Đăng ký API trên WSO2; thử từ ứng dụng mẫu.
4. Đối chiếu số đối tượng mart ↔ PostGIS ↔ API.

## Todo List
- [ ] Yêu cầu GIS · [ ] PostGIS + service · [ ] API WSO2 · [ ] đối chiếu

## Success Criteria
- Bản đồ hiển thị lớp phản ánh/camera; API trả đúng số đối tượng; truy cập có xác thực và nhật ký.

## Risk Assessment
- Phụ thuộc tổ chức (WSO2, đội GIS) và tọa độ dữ liệu nguồn có thể thiếu/sai → thêm kiểm tra DQ tọa độ.

## Security Considerations
- Lớp camera/hạ tầng nhạy cảm: phân quyền theo vai trò trên WSO2; không xuất cột định danh cá nhân.

## Next Steps
- Vận hành, mở rộng theo nguồn mới.



-> tôi muốn sau này nếu có nhiều cam, chúng ta show được gis ra, click vào sẽ ra được cam ở đó. 

->> ngoài ra tôi đã phát triển code và xử lí API sensor ở trạm quan sát rồi, bạn có thể xem ở /home/thanh/UAT_cmc/src/iot_station --> có thể merge và pipeline hiện tại nếu cần 



