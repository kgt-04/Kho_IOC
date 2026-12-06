# Kịch bản demo 4 luồng dữ liệu

> Số liệu từ các lần chạy thật ngày 03/12/2026. Bằng chứng chi tiết: [A, B](../../plans/reports/demo-luong-a-b-results.md) · [C, D](../../plans/reports/demo-luong-c-d-results.md).

## 1. Chuẩn bị (trước giờ demo 30 phút)

- [ ] `bash scripts/demo/demo.sh check` báo **sẵn sàng**, RAM khả dụng ≥ 1.200 MB.
- [ ] Đóng bớt ứng dụng trên Windows; không chạy pipeline đêm (`ingest_raw_*`) trong lúc demo; **không chạy demo CDC cùng lúc nạp raw** (dữ liệu thử lọt vào kho) (máy 10 GB).
- [ ] Mở sẵn và đăng nhập các tab (tài khoản/mật khẩu trong `.env`, không chiếu `.env` lên màn hình):

| Màn hình                                | URL                    | Dùng ở                             |
| ----------------------------------------- | ---------------------- | ------------------------------------ |
| Airflow                                   | http://127.0.0.1:8085  | A, phần điều phối                |
| Superset                                  | http://127.0.0.1:8088  | A                                    |
| Trang IoT (bản đồ, cảnh báo, camera) | http://127.0.0.1:8800  | D                                    |
| OpenMetadata                              | http://127.0.0.1:8585  | Quản trị: danh mục, lineage, test |
| Storage S3                                | http://127.0.0.1:12535 | Xem file Parquet                     |

- [ ] Mở tay trước: một dashboard Superset, tab **Lineage** của `mart_dieu_hanh.phan_anh` trong OpenMetadata (**chưa được kiểm chứng tự động**). --> mở một dash ở superset load cực lâu, cần kiểm tra thêm	
- [ ] Muốn chiếu camera: nối mạng được phép (4G), mở trang IoT, thử từng camera trước.
- [ ] Chạy `bash scripts/demo/demo.sh reset b` và `reset c` nếu đã tập dượt.

## 2. Cách chạy

| Kiểu           | Lệnh                                         | Khi nào                |
| --------------- | --------------------------------------------- | ----------------------- |
| Từng bước    | `bash scripts/demo/demo.sh <a\|b\|c\|d> <số>` | Phần giải thích      |
| Cả một luồng | `bash scripts/demo/demo.sh <luồng> all`    | Chạy nhanh một luồng |
| Cả 4 luồng    | `bash scripts/demo/demo.sh e2e`             | Phần "bấm một nút"  |

Mỗi bước in **Đầu vào / Xử lý / Đầu ra**, chạy lệnh thật và báo đạt/không. Chạy đúng thứ tự số.

**Đã chạy `e2e` liền 4 luồng ngày 03/12:** 28/28 bước đạt, tổng ~8 phút (A ~1,5 · B ~3,7 · C ~1,3 · D ~1,7). Thời gian từng bước ở mục 4 là của lần chạy riêng từng luồng; thực tế dao động.

**Nói đúng về "e2e":** đây là script demo gọi lần lượt các bước thật (dbt, Trino, Kafka…) trên tập nhỏ. Pipeline tự động hằng đêm là chuỗi `ingest_raw_*` → `core_silver_dwh` → `mart_*` (12 + 1 + 7 DAG, ~54 phút lượt gần nhất); cho leader xem lịch sử run trên Airflow, **không chạy lại trong buổi demo**.

## 3. Trình tự đề xuất (~30 phút)

| Phần                   | Phút | Nội dung                                                                               |
| ----------------------- | ----- | --------------------------------------------------------------------------------------- |
| Mở đầu               | 3     | Sơ đồ `docs/architecture/diagrams/kien-truc-moi-openmetadata.png`: 5 khối, 2 dải |
| Luồng A                | 7     | Từng bước (máy chạy ~3 phút)                                                      |
| Luồng B                | 8     | Từng bước (~5 phút)                                                                 |
| Luồng C                | 5     | Từng bước (~2,5 phút)                                                               |
| Luồng D                | 4     | Từng bước (~2 phút)                                                                 |
| Quản trị + hỏi đáp | 3+    | OpenMetadata, Airflow                                                                   |

Mẹo: bước chạy lâu (30–75 giây) thì nói lời thoại **trong lúc chờ**.

## 4. Lời thoại từng bước

### A — DB nghiệp vụ (phản ánh hiện trường): theo một con số qua mọi tầng

| Bước         | Giây | Nói gì                                                                                                         |
| -------------- | ----- | ---------------------------------------------------------------------------------------------------------------- |
| a 1 nguồn     | 14    | "Dữ liệu tại nguồn IOC, hệ thống chỉ đọc. Có 718 phản ánh, ta theo con số này qua từng tầng."    |
| a 2 raw        | 48    | "Chụp vào tầng raw trên Iceberg, tự đối chiếu số dòng, chữ ký bảng và 50 dòng mẫu."              |
| a 3 silver     | 25    | "Silver chuẩn hóa tên cột. Không mất, không nhân dòng."                                                 |
| a 4 dwh        | 33    | "Kho dữ liệu tính thêm thời gian xử lý và cờ trễ hạn: 51 phản ánh trễ hạn, trung bình 138 giờ." |
| a 5 mart       | 13    | "Mart là bảng công bố cho báo cáo. Nhiều phản ánh nhất là vệ sinh môi trường."                    |
| a 6 kiểm thử | 29    | "Có kiểm thử và nhật ký mỗi lần chạy. Số ở mart khớp số ở nguồn."                                 |
| a 7 giao diện | 7     | "Người dùng xem Superset, vận hành xem Airflow, nguồn gốc dữ liệu tra ở OpenMetadata."                 |

### B — File CSV/XLSX: chặn lỗi ngay tại cửa

| Bước                | Giây | Nói gì                                                                                           |
| --------------------- | ----- | -------------------------------------------------------------------------------------------------- |
| b 1 file, hợp đồng | 0     | "Đơn vị ngoài gửi file. Hợp đồng dữ liệu quy định cột bắt buộc và kiểu."          |
| b 2 nạp hợp lệ     | 54    | "Mỗi dòng mang tên file và mã băm, truy được về đúng file gốc."                       |
| b 3 từ chối         | 71    | "File sai bị chặn, nêu rõ dòng và cột. Dữ liệu đang có không bị ảnh hưởng."        |
| b 4 gửi trùng       | 39    | "Gửi lại cùng file không nhân đôi số liệu."                                               |
| b 5 silver            | 40    | "Dữ liệu file ánh xạ về cùng mô hình chuẩn với hệ thống nội bộ."                     |
| b 6 mart              | 75    | "Mart hiện đủ 6 tờ khai theo trạng thái; chỉ số liệu đã duyệt mới được công bố." |
| b 7 nhật ký         | 32    | "Nhận, bỏ qua, từ chối đều có nhật ký để kiểm toán."                                  |

### C — CDC: người dùng nhập liệu, thay đổi tự chảy vào lakehouse

| Bước           | Giây | Nói gì                                                                                                                          |
| ---------------- | ----- | --------------------------------------------------------------------------------------------------------------------------------- |
| c 1 connector    | 1     | "Đây là DB thử nghiệm riêng, không phải DB IOC thật. Debezium đọc nhật ký giao dịch."                               |
| c 2 nhập liệu  | 1     | "Tôi tạo biểu, sửa một ô, xóa một ô, thêm một ô. Ứng dụng nguồn không phải đổi gì."                           |
| c 3 sự kiện    | 3     | "Mỗi thao tác thành một sự kiện, đúng thứ tự, kể cả xóa."                                                            |
| c 4 changelog    | 67    | "Lakehouse giữ toàn bộ lịch sử thay đổi. Độ trễ khoảng một phút do chu kỳ ghi."                                     |
| c 5 merge        | 51    | "dbt gộp thành trạng thái hiện tại. **Hiện chưa có mart/dashboard đọc bảng này**, CDC đang tắt mặc định." |
| c 6 đối chiếu | 29    | "Đối chiếu nguồn và lakehouse: cả bốn bảng khớp."                                                                        |

### D — IoT và camera

> **Nói trước:** trạm duy nhất (DUSTROID Trấn Yên) đang **OFFLINE**, số đo mới nhất 30/11 lúc 14:48. Kiểm tra lại trạng thái ngay trước demo.

| Bước                | Giây | Nói gì                                                                                                                             |
| --------------------- | ----- | ------------------------------------------------------------------------------------------------------------------------------------ |
| d 1 poller            | 1     | "Cứ khoảng nửa phút gọi API đối tác qua gateway, trả về thành công."                                                     |
| d 2 hot path          | 1     | "Đường nóng giữ giá trị mới nhất. Trạm mất kết nối nên số dừng ở 30/11; hệ thống không bịa số."                |
| d 3 trang, cảnh báo | 1     | "Cảnh báo mất trạm đã tự bật."                                                                                               |
| d 4 Redpanda          | 33    | "Song song, bản tin gốc được đẩy lên bus."                                                                                   |
| d 5 Iceberg           | 33    | "Dưới nửa phút, bản tin đó đã vào kho lâu dài."                                                                          |
| d 6 mart              | 15    | "dbt tách, khử trùng, tạo bảng báo cáo môi trường."                                                                        |
| d 7 đối chiếu      | 19    | "Bus, kho và đường nóng khớp nhau."                                                                                            |
| d 8 camera            | 0     | "Camera nằm cùng trang; hình chỉ lên khi máy ở mạng được phép." (script mới kiểm tra trang/API, chưa kiểm tra hình) |

## 5. Câu leader hay hỏi

| Câu hỏi                               | Trả lời                                                                                                                                                                                        |
| --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Đã chạy production chưa?            | Chưa. Đây là UAT trên một máy 10 GB; production cần máy ≥ 32 GB, backup ra máy khác, diễn tập khôi phục.                                                                         |
| File của sở lấy thế nào?           | Thiết kế: tool cài ở máy cán bộ, chỉ kết nối ra, gửi về cổng nhận có phân quyền. **Chưa xây**; demo B dùng thư mục file mẫu.                                        |
| Vì sao không SFTP?                    | Phải mở và tự kiểm soát cổng vào; tool đẩy về một cổng có quản lý thì cấp/thu quyền theo từng nơi.                                                                          |
| Chất lượng dữ liệu kiểm ở đâu? | Hợp đồng file, đối chiếu ở raw, test dbt sau từng model, bảng `dq_*`. OpenMetadata hiển thị 41 test; **chưa có thông báo từ OpenMetadata** và chưa profiler ở nguồn. |
| Sao dbt không tự xử lý, cần Trino? | dbt sinh và quản lý SQL, Trino là engine tính. Dữ liệu hiện tại chưa cần engine thứ hai.                                                                                             |
| Có đụng DB thật không?             | DB IOC ở đây là bản dựng tại máy UAT. Pipeline chỉ đọc; riêng demo CDC ghi vài dòng gắn tiền tố `demo_cdc_` rồi xóa. Production cần xin bật `wal_level=logical`, user replication, giám sát slot.                                                         |
| Mất máy thì sao?                     | Có script backup (catalog, metadata, S3) và DB sao lưu riêng, nhưng **cùng một máy**, chưa có lịch, chưa diễn tập khôi phục.                                               |
| Cảnh báo gửi đi đâu?              | Hiện hiển thị trên trang IoT; kênh gửi ngoài (webhook) chưa cấu hình.                                                                                                                  |

## 6. Khi lỗi giữa chừng

| Triệu chứng                            | Xử lý                                                                                                   |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Bước báo ✘                           | Đọc dòng lỗi, chạy lại đúng bước đó. `e2e` dừng luồng ở bước lỗi và sang luồng sau. |
| Chậm, treo                              | `free -m`; đừng chạy hai lệnh demo cùng lúc (dbt có khóa, bước sau sẽ chờ).                 |
| `c 6` báo KHÔNG ngay sau `reset c` | Đúng thiết kế: chạy lại từ `c 2`.                                                                |
| `c 4` chưa thấy sự kiện            | Chờ thêm ~1 phút (chu kỳ ghi của sink).                                                              |
| Trino lỗi hoặc container tắt          | `docker ps`; chuyển sang chiếu báo cáo kết quả đã chạy ở đầu tài liệu.                    |
