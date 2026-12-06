# Kết quả chạy thật demo luồng C (CDC) và D (IoT), 2026-12-03

Máy RAM 10 GB, khả dụng khoảng 1,6 GB lúc chạy. Không start/stop container, không ghi DB nguồn `ioc_laocai`, không commit.

## Luồng C: `bash scripts/demo/demo.sh c all` ĐẠT 6/6 (tổng khoảng 152s)

| Bước | Kết quả | Giây | Bằng chứng | Lời thoại |
|---|---|---|---|---|
| 1 kiểm tra connector | ĐẠT | 1 | 2 connector RUNNING, slot `dbz_lakehouse_cdc` active | "Đây là cơ sở dữ liệu thử nghiệm riêng, không phải DB IOC thật. Debezium đọc nhật ký giao dịch, sink ghi vào Iceberg, cả hai đang chạy." |
| 2 nhập liệu | ĐẠT | 1 | biểu `demo_cdc_*`: thêm, sửa, xóa ô | "Tôi đóng vai người nhập liệu: tạo một biểu, sửa một ô, xóa một ô, thêm một ô. Ứng dụng nguồn không phải thay đổi gì." |
| 3 sự kiện Redpanda | ĐẠT | 3 | 5 sự kiện c, c, u, d, c (offset 1623470-1623474) | "Mỗi thao tác thành một sự kiện trên bus, đúng thứ tự commit, kể cả thao tác xóa." |
| 4 changelog Iceberg | ĐẠT | 67 | đủ 5 dòng kèm LSN; độ trễ commit -> Iceberg tối đa 65s | "Lakehouse giữ toàn bộ lịch sử thay đổi, chỉ ghi thêm. Độ trễ khoảng một phút, chủ yếu do chu kỳ commit của sink." |
| 5 dbt merge | ĐẠT | 51 | MERGE 4 model, dbt 21s (cả lệnh 37s); ô sửa = 70849.5, ô xóa biến mất; commit -> bảng hiện tại 106s | "dbt gộp changelog thành trạng thái hiện tại. Hiện chưa có mart nào đọc cdc_state, CDC đang tắt mặc định, nên luồng dừng ở bảng trạng thái." |
| 6 đối chiếu | ĐẠT | 29 | ô demo khớp; RECON 4/4 OK (report_cell 1.435.627 = 1.435.627) | "Đối chiếu số dòng và checksum giữa nguồn và lakehouse: cả bốn bảng khớp." |

- Bước đơn lẻ: `c 3` ĐẠT (1s).
- `reset c`: ĐẠT, 97s (xóa biểu demo, chờ sự kiện delete, dbt merge lại). Đối chiếu sau reset: 4/4 OK (270 / 1628 / 146993 / 1435625), nguồn còn 0 biểu `demo_cdc`.
- `c 6` ngay sau reset: KHÔNG (đúng thiết kế: chưa có dữ liệu demo, phải chạy bước 2 trước).
- Khi demo từng bước: chạy 2 -> 6 theo thứ tự. Bước 2 tự xóa biểu demo của lần trước.

## Luồng D: `bash scripts/demo/demo.sh d all` ĐẠT 8/8 (tổng khoảng 103s)

**Phải nói rõ khi demo:** trạm duy nhất (DUSTROID Trấn Yên) đang OFFLINE; số đo mới nhất là 2026-11-30 14:48:26 giờ VN (cũ khoảng 68 giờ). Poller, bus, Iceberg vẫn chạy (bản tin mới mỗi khoảng 33s) nhưng giá trị đo không đổi.

| Bước | Kết quả | Giây | Bằng chứng | Lời thoại |
|---|---|---|---|---|
| 1 poller qua gateway | ĐẠT | 1 | log gateway status=200, chu kỳ khoảng 33s | "Cứ khoảng nửa phút hệ thống gọi API đối tác qua cổng gateway, log cho thấy trả về thành công." |
| 2 TimescaleDB | ĐẠT | 1 | 7 chỉ số; heartbeat 1s; 3200 chu kỳ ok, 0 lỗi | "Đường nóng giữ giá trị mới nhất. Trạm đang mất kết nối nên số đo dừng ở ngày 30/11; hệ thống phản ánh đúng, không tự bịa số." |
| 3 trang HTML, cảnh báo | ĐẠT | 1 | HTTP 200; 1 cảnh báo critical "trạm OFFLINE" từ 2026-12-01 09:42 UTC | "Trang giám sát đọc đường nóng, và cảnh báo mất trạm đã tự bật." |
| 4 Redpanda | ĐẠT | 33 | high-watermark 2292 -> 2293 | "Song song, mỗi lần lấy dữ liệu, bản tin JSON gốc được đẩy lên bus." |
| 5 Iceberg raw | ĐẠT | 33 | đúng bản tin vừa xem có trong raw, tối đa 28s; tổng 2293 | "Chưa đầy nửa phút, chính bản tin đó đã nằm trong kho lưu trữ lâu dài." |
| 6 mart môi trường | ĐẠT | 15 | dbt PASS=6; `gia_tri_moi_nhat` 7 dòng, `theo_gio` 7 dòng | "dbt tách JSON, khử trùng và tạo bảng phục vụ báo cáo môi trường." |
| 7 đối chiếu | ĐẠT | 19 | Kafka = raw 2293/2293 (trễ 1 bản tin chưa commit); Timescale = fct 7/7; 7 giá trị khớp | "Ba nơi khớp nhau: bus không mất, không trùng; số đo ở đường nóng và mart giống hệt." |
| 8 camera | ĐẠT (chỉ trang/API) | 0 | MediaMTX OK; 9 camera: 6 idle, 3 offline | "Camera nằm cùng trang. Hình chỉ lên khi máy ở mạng được phép, ví dụ 4G. Trạng thái idle chưa chứng minh camera xem được." |

- Bước đơn lẻ: `d 2` ĐẠT.
- `demo.sh check`: sẵn sàng; `demo.sh list` hiện đủ bước C, D.
- Bước 7 ghi thêm 2 dòng vào `iceberg.gov.recon_result` mỗi lần chạy (hành vi sẵn có của script đối chiếu); C bước 6 cũng ghi vào đó.
- D không có `flow_reset` (chỉ đọc nguồn, không tạo dữ liệu demo).

## Chưa kiểm chứng / câu hỏi mở
- Hình camera thực tế chưa được thử (không probe, chưa thử từ 4G). 3 camera đang offline: cần kiểm tra trước demo.
- Trạm có online lại trước giờ demo không? Nếu không, giữ lời thoại "trạm đang OFFLINE".
- Độ trễ C đo một lần; bước 4 và 5 gồm cả thời gian chạy giữa các bước.
