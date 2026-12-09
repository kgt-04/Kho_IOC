# Báo cáo: dữ liệu trên analytics.laocai.gov.vn và đề xuất đưa vào kho

> Lập 09/12/2026 từ bản quét chỉ đọc. Số liệu đo trực tiếp trừ khi ghi "ước tính". Phân loại rủi ro dữ liệu cá nhân dựa trên **tên CSDL**, chưa ai xác nhận, cần chủ dữ liệu duyệt.

## 1. Tóm tắt
- Trang có **11.988 CSDL** (PostgreSQL). Chỉ **3.992 (33%) có dữ liệu**; 7.993 (67%) không có bảng nào hoặc bảng rỗng.
- 3.992 CSDL có dữ liệu gồm **11.932 bảng, 23,5 triệu dòng, 6,83 GB** (kích thước trên nguồn). 20 CSDL lớn nhất chiếm 89% số dòng.
- Cấu trúc lặp rất nhiều: **92% CSDL thuộc 350 nhóm có tập bảng giống hệt nhau** (phần lớn là mỗi xã, phường một CSDL, 100 đơn vị). Gộp theo nhóm thì từ khoảng 4.000 CSDL còn vài trăm bảng.
- Các CSDL lớn nhất đều là **dữ liệu cá nhân** (người dùng, hội viên, khai sinh, khai tử, hôn nhân). Nhóm không có dữ liệu cá nhân (ngân sách, tài sản công, hạ tầng) cũng lớn (khoảng 5 triệu dòng, 1,3 GB).
- Đã đưa vào kho **3 CSDL** (chợ, cầu đường bộ, an toàn thực phẩm), đủ luồng raw → silver → mart → dashboard.
- Đề xuất: nạp theo nhóm, bắt đầu từ nhóm không có dữ liệu cá nhân, sau khi chủ dữ liệu cho phép (mục 7).

## 2. Cách lấy dữ liệu
- Công cụ: `src/analytics_crawler/` (chỉ gọi API đọc, không thêm, sửa, xoá). Chạy tay trên máy, cần token đăng nhập (hết hạn khoảng 8 giờ; phần tự làm mới **chưa kiểm chứng**).
- Quét metadata: `scan.py` (số bảng, số dòng mỗi CSDL), `scan_tables.py` (danh sách bảng). Kết quả ở `data/crawl/scan.jsonl`, `tables.jsonl` (git bỏ qua). Tốc độ khoảng 3,4 lời gọi mỗi giây: quét toàn bộ mất khoảng 1 giờ.
- Nạp kho: `scripts/tools/crawl-va-nap.sh <CSDL>` → file nén → `load_crawl.py` → `iceberg.raw.ext_analytics__*`; DAG `nap_crawl_analytics` dựng silver và `mart_dia_ban`.
- **CDC không áp dụng** cho nguồn này (chỉ có API web, không có quyền replication). Cập nhật bằng crawl lại định kỳ.

## 3. Thống kê

| Loại CSDL | Số lượng | Tỷ lệ |
|---|---|---|
| Không có bảng | 7.218 | 60% |
| Có bảng, 0 dòng | 775 | 6% |
| Có dữ liệu | 3.992 | 33% |

| Số dòng trong CSDL có dữ liệu | Số CSDL |
|---|---|
| 1–99 | 2.784 |
| 100–999 | 595 |
| 1.000–9.999 | 577 |
| 10.000–99.999 | 18 |
| ≥ 100.000 | 18 |

Chỉ khoảng 1.208 CSDL (10%) có từ 100 dòng trở lên; phần lớn còn lại là bảng danh mục hoặc cấu hình vài dòng.

## 4. Cấu trúc và khả năng gom nhóm
- Mọi bảng đều có cấu trúc (STRUCTURED). Trung vị 2 bảng mỗi CSDL, nhiều nhất 550.
- **1.724 tên bảng khác nhau**: 1.594 tên chỉ ở một CSDL, phần còn lại lặp ở nhiều CSDL (nhiều tên có mặt ở đúng 100 CSDL).
- Tên bảng cho biết vai trò: `tk_` thống kê (8.837 bảng, 7,8 triệu dòng), `ct_` chi tiết (1.162 bảng, 7,8 triệu dòng), `khcn_` (407), `dm_` danh mục (24), `stg_*` và hậu tố `_T2`, `_T3` là bảng trung gian hoặc bản chụp.
- **Có bảng trùng nội dung** (ví dụ `ct_` và `tk_canbolamcongtackiemtradang` cùng 1.005 dòng; CSDL người dùng có nhiều bản gộp 750 nghìn đến 1 triệu dòng). Chưa kiểm trùng hoàn toàn hay gần giống.
- Cách gom đề xuất: **họ CSDL** (cùng tên, khác xã, phường) → **một bảng raw có thêm cột đơn vị**.

Các họ lớn (theo tên, gom heuristic):

| Họ CSDL | CSDL | Dòng | MB (nguồn) | Rủi ro cá nhân (theo tên) |
|---|---|---|---|---|
| Người dùng | 100 | 11,33 triệu | 3.299 | Cao |
| Tài sản công | 100 | 2,01 triệu | 501 | Thấp |
| Chi ngân sách | 100 | 1,33 triệu | 302 | Thấp |
| Hội viên phụ nữ | 100 | 1,31 triệu | 537 | Cao |
| Thu ngân sách | 100 | 1,22 triệu | 212 | Thấp |
| Khai tử / Hôn nhân / Khai sinh | 3 / 1 / 1 | 0,99 / 0,99 / 0,45 triệu | 132 / 154 / 73 | Cao |
| Hội viên Hội nông dân | 100 | 0,99 triệu | 200 | Cao |
| Người có công | 87 | 277 nghìn | 103 | Cao |
| Danh mục dùng chung | 1 | 233 nghìn | 43 | Thấp |
| Cán bộ, công chức, viên chức | 100 | 161 nghìn | 76 | Cao |
| Trang thiết bị CNTT, Trạm BTS, Địa giới hành chính | 100, 98, 100 | 126 / 21 / 17 nghìn | 38 / 8 / 11 | Thấp |

## 5. So với DB dump (`ioc_laocai`)

| | DB dump | Dữ liệu trên trang |
|---|---|---|
| Bản chất | DB ứng dụng IOC (nhập liệu): tờ khai, biểu, người dùng | Kho dữ liệu tổng hợp, mỗi CSDL một chủ đề hoặc một xã |
| Tổ chức | 908 bảng, schema theo kho `ioc_<kho>_bieu`, bảng `report_*`, bảng biểu phẳng | Bảng `tk_`, `ct_`, `dm_`, mỗi bảng một chỉ tiêu |
| Tên bảng | `report_*`, `AspNet*`, `tt47_*`, `thqh_*` | `tk_*`, `ct_*`, `khcn_*` |
| Cột | Có kiểu, khoá chính, thời gian | Ở 3 CSDL đã xem: chủ yếu kiểu chữ, ít khoá chính |

- **Tên bảng trùng nhau: 0**, nên không ghép bằng tên bảng được.
- Có chồng lấn về chủ đề (ngân sách, tài sản công, hội viên) nhưng **chưa đối chiếu số liệu** hai nguồn. Chưa biết trang là bản tổng hợp từ dump hay độc lập.

## 6. Hiện trạng đã nạp

| CSDL | Dòng | Raw | Silver | Mart | Dashboard |
|---|---|---|---|---|---|
| Thông tin Chợ | 321 | có | có | có | có |
| Cầu hầm đường bộ | 183 | có | có | có | có |
| An toàn thực phẩm | 5.990 | có | có (bỏ cột cá nhân) | có (tổng hợp theo xã) | có |

Đã kéo về máy nhưng **không nạp**: CSDL hội viên Hội nông dân xã Mường Khương (6.855 dòng, có dữ liệu cá nhân). Dashboard: Superset `ioc-d8`.

Chất lượng dữ liệu đã gặp: vốn đầu tư chợ sai đơn vị (12 chợ trên 100 tỷ, cao nhất tương đương 35.846 tỷ); thiếu nhiều (năm xây dựng chợ 162/321, toạ độ cầu 21/183, ngày hết hạn giấy ATTP khoảng 2.039/5.990).

## 7. Đề xuất thực thi

| Giai đoạn | Việc | Kết quả | Ước tính |
|---|---|---|---|
| **0. Cho phép** | Hỏi chủ dữ liệu: được lấy các họ CSDL nào; họ có dữ liệu cá nhân thì điều kiện (che cột, chỉ tổng hợp, hay không lấy) | Danh sách họ CSDL được duyệt | Phía bạn, chưa tính được |
| **1. Nạp nhóm ít rủi ro** | Thu ngân sách, Chi ngân sách, Tài sản công, Danh mục, Địa giới hành chính, Trang thiết bị CNTT, Trạm BTS. Loader mới gộp họ CSDL thành một bảng raw có cột đơn vị | Khoảng 5 triệu dòng, ước tính 1,3 GB nguồn | 1–2 ngày |
| **2. Cấu trúc và chất lượng** | Quét schema đại diện từng họ; loại bảng trùng (`tk_` và `ct_`, `_T2`, `_T3`, `stg_`); kiểm kiểu và khoá | Danh mục bảng chuẩn, báo cáo trùng | 1 ngày |
| **3. Mô hình** | Silver và mart theo họ (ngân sách, tài sản công); đối chiếu với `ioc_laocai` (cùng chủ đề) và `dashboard 6. Tài sản công` | Mart `mart_dia_ban` mở rộng, dashboard, kết quả đối chiếu | 2–3 ngày |
| **4. Vận hành** | Kiểm chứng tự làm mới token; lịch crawl định kỳ; đưa metadata vào OpenMetadata (danh mục, mô tả, nhãn cá nhân); sao lưu | Chạy không cần người | 1–2 ngày |
| **5. Nhóm có dữ liệu cá nhân** | Chỉ khi giai đoạn 0 cho phép: che hoặc băm cột định danh trước khi vào silver; chỉ mart tổng hợp | Thống kê (số người, theo xã), không có dòng cá nhân | Tuỳ phạm vi |

**Dung lượng:** tổng nguồn 6,83 GB, nạp toàn bộ vào raw vẫn vừa ổ hiện tại (C còn khoảng 31 GB). Một ước tính sớm của tôi (35 GB) sai: nó ngoại suy từ một CSDL nhỏ, số đo thật nhỏ hơn nhiều.

## 8. Rủi ro
1. **Dữ liệu cá nhân** (người dân, hội viên, khai sinh, hôn nhân): chưa có quyền thì không nạp; kể cả bảng raw của họ nhạy cảm.
2. **Token:** hết hạn khoảng 8 giờ, tự làm mới chưa kiểm chứng; crawl dài cần giám sát.
3. **Tải lên máy chủ nguồn:** hiện khoảng 3,4 lời gọi mỗi giây, chỉ đọc; không nên tăng tốc khi chưa hỏi đơn vị vận hành trang.
4. **Chất lượng nguồn:** đơn vị tính sai, thiếu nhiều, nhiều bảng trùng; cần quy tắc kiểm trước khi lên mart.
5. **Không có CDC:** dữ liệu chỉ cập nhật theo lần crawl; cần quyết tần suất và cách phát hiện thay đổi.
6. **Phỏng đoán:** phân loại cá nhân theo tên CSDL, quan hệ với dump chưa đối chiếu.

## 9. Việc cần bạn quyết
1. Chủ dữ liệu đồng ý lấy những họ CSDL nào (giai đoạn 0)? Nếu chưa trả lời được, làm giai đoạn 1 với 7 họ ít rủi ro như trên có chấp nhận không?
2. Tần suất cập nhật mong muốn (hằng ngày, hằng tuần, theo yêu cầu).
3. Mục tiêu dùng dữ liệu: bổ sung cho dashboard hiện có, hay kho riêng để tra cứu? Việc này quyết định giai đoạn 3 làm mart nào.

## 10. Lệnh tham khảo
```bash
cd src/analytics_crawler
python3 scan.py --report                  # thống kê rỗng và có dữ liệu
python3 scan_tables.py                    # danh sách bảng của các CSDL có dữ liệu
scripts/tools/crawl-va-nap.sh "<id hoặc tên CSDL>"   # kéo và nạp vào kho
```
