# 3.992 CSDL trên analytics.laocai.gov.vn: có gì, và đối chiếu với DB dump

> Lập 10/12/2026. Nguồn số liệu: quét metadata 09/12 (số bảng, số dòng, tên bảng), đếm dòng toàn bộ DB dump `ioc_laocai` (bản 26/11), và kiểm mẫu 200 dòng ở 4 bảng. Phân lĩnh vực theo **từ khóa trong tên CSDL**, có thể xếp nhầm một số.
> Tài liệu cùng chủ đề: `bao-cao-crawl-analytics-laocai.md` (thống kê rỗng/có dữ liệu, đề xuất thực thi).

## 1. Kết luận chính
1. **Tài sản công trên trang là cùng một dữ liệu với DB dump.** 4 bảng chi tiết có số dòng bằng nhau tuyệt đối, và 200/200 khóa `_id` lấy mẫu ở mỗi bảng đều tìm thấy trong dump. Không cần crawl nhóm này: kho đã có.
2. **Phần còn lại của trang rộng hơn dump rất nhiều**: hộ tịch, hội viên, người dùng toàn tỉnh, ngân sách theo xã, người có công, giáo dục… Dump là DB của ứng dụng nhập biểu; trang là kho dữ liệu toàn tỉnh.
3. **Trang không thay được dump**: dữ liệu quy trình nhập biểu (tờ khai, ô số liệu, người duyệt, lịch sử sửa) chỉ có trong dump; tôi không thấy bảng tương ứng trên trang.
4. Hơn một nửa số dòng trên trang là **dữ liệu cá nhân** (người dùng, hộ tịch, hội viên).

## 2. Quy mô hai nguồn

| | DB dump `ioc_laocai` | Trang analytics |
|---|---|---|
| Số CSDL | 1 | 11.988 (3.992 có dữ liệu) |
| Số bảng | 909 (90 bảng rỗng) | 11.932 (ở CSDL có dữ liệu) |
| Số dòng | 2,8 triệu | 23,5 triệu |
| Dung lượng | 814 MB (đã khôi phục) | 6,83 GB (kích thước trên nguồn) |
| Bản chất | DB ứng dụng nhập liệu | Kho tổng hợp, mỗi CSDL một chủ đề hoặc một xã |
| Truy cập | Kết nối trực tiếp, CDC được | Chỉ API web, không CDC |
| Cập nhật | Dump đứng ở 26/11 (UAT) | Không rõ lịch cập nhật |

## 3. 3.992 CSDL chứa gì (theo lĩnh vực)

| Lĩnh vực | CSDL | Có dữ liệu | Số dòng | CSDL tiêu biểu | Dữ liệu cá nhân | Trong dump có? |
|---|---|---|---|---|---|---|
| Người dùng, định danh | 200 | 200 | 11.392.406 | Người dùng, Thư điện tử | Có | Chỉ 833 tài khoản của ứng dụng |
| Ngân sách, tài chính, thuế | 310 | 205 | 3.290.591 | Chi ngân sách, Thu ngân sách, Thu ngân sách (Bộ Tài chính) | Ít | Một phần, dạng biểu nhập của Sở Tài chính |
| Đoàn thể, hội viên | 501 | 401 | 2.563.970 | Hội phụ nữ, Hội nông dân, Cựu chiến binh | Có | Không |
| Hộ tịch | 301 | 6 | 2.439.608 | Hôn nhân, Khai tử, Khai sinh | Có | Không |
| **Tài sản công** | 200 | 100 | 2.007.153 | Tài sản công | Ít (có cột người quản lý) | **Có, trùng khớp** |
| Nhiệm vụ, kiến nghị, thủ tục | 708 | 262 | 470.487 | Thủ tục hành chính, Nhiệm vụ UBND tỉnh, Nhiệm vụ Tỉnh ủy | Một phần | Ít hơn nhiều |
| Cán bộ, tổ chức | 701 | 594 | 295.013 | Cán bộ công chức viên chức, Trang thiết bị CNTT | Có | Không |
| An sinh, người có công, lao động | 408 | 87 | 276.906 | Người có công | Có | Không |
| Giáo dục | 503 | 118 | 209.954 | Văn bằng chứng chỉ, Cơ sở giáo dục | Một phần | Không |
| Hạ tầng, giao thông, xây dựng, CNTT | 1.473 | 645 | 87.181 | Tổ công nghệ số cộng đồng, Trạm BTS, Địa giới hành chính | Ít | Không |
| Đất đai, nông nghiệp, môi trường, thiên tai | 1.236 | 340 | 58.098 | Giấy chứng nhận đất, Chăn nuôi, Khu vực nguy cơ sạt lở | Một phần | Không (dump chỉ có biểu nhập của ngành) |
| Y tế, an toàn thực phẩm | 605 | 160 | 50.980 | An toàn thực phẩm, Khám chữa bệnh | Một phần | Không |
| Văn hóa, du lịch, khoa học | 681 | 327 | 27.394 | Sáng kiến, Cơ sở lưu trú | Một phần | Không |
| Khác, chưa phân loại | 4.158 | 547 | 298.208 | Danh mục dùng chung, Chỉ số thống kê, CSDL Test | Chưa rõ | Chưa rõ |

Ghi chú: nhiều lĩnh vực có số CSDL gấp 100 vì mỗi xã, phường một CSDL. Trong "Hộ tịch" chỉ 6 CSDL có dữ liệu nhưng chứa 2,4 triệu dòng; các CSDL theo xã đều rỗng.

## 4. Đối chiếu chi tiết với dump

### 4.1 Tài sản công: trùng khớp

| Bảng trên trang | Bảng trong dump (`ioc_stc_bieu`) | Dòng trên trang | Dòng trong dump | Mẫu 200 khóa `_id` |
|---|---|---|---|---|
| `ct_taisancong` | `tsc_tai_san` | 111.900 | 111.900 | 200/200 |
| `ct_taisan_biendong` | `tsc_bien_dong` | 231.559 | 231.559 | 200/200 |
| `ct_taisan_kiemke` | `tsc_kiem_ke` | 217.470 | 217.470 | 200/200 |
| `ct_taisan_hao_mon_khau_hao` | `tsc_hao_mon_khau_hao` | 205.446 | 205.446 | 200/200 |

- Khác biệt cấu trúc: tên cột trên trang viết **HOA**, trong dump viết thường; số cột lệch nhẹ (ví dụ tài sản 45 và 40).
- Trên trang còn bản `tk_TaiSanCong_*` (thống kê) gần bằng bản chi tiết (biến động 233.683 so với 231.559), nên trong 2,0 triệu dòng của lĩnh vực này có nhiều bản lặp.
- **Chưa kiểm** giá trị từng cột, chỉ kiểm khóa và số dòng.

### 4.2 Cùng chủ đề nhưng khác dữ liệu

| Chủ đề | Dump | Trang | Nhận xét |
|---|---|---|---|
| Nhiệm vụ điều hành | `ioc_dieu_hanh.nhiem_vu`: 250 | Nhiệm vụ Tỉnh ủy 10.959; Nhiệm vụ UBND 22.023 | Trang đầy đủ hơn khoảng 100 lần; chưa biết 250 dòng của dump có nằm trong đó không |
| Phản ánh, kiến nghị | `ioc_dieu_hanh.phan_anh`: 718 (phản ánh hiện trường) | Ý kiến kiến nghị cử tri: 5.931 | Hai loại nghiệp vụ khác nhau |
| Người dùng | `AspNetUsers`: 833 | Kho người dùng gộp, hàng trăm nghìn người | Khác mục đích: tài khoản ứng dụng và danh bạ định danh |
| Thu, chi ngân sách | Biểu nhập của Sở Tài chính (`ioc_stc_bieu`) | Bảng thống kê theo xã, và dữ liệu mở của Bộ Tài chính | Cấu trúc khác hẳn, chưa đối chiếu số |
| Chỉ tiêu Tỉnh ủy | `tinh_uy.*` (31 bảng, 20 nghìn dòng) | CSDL chỉ số thống kê | Chưa đối chiếu |

### 4.3 Cái chỉ dump có
Quy trình nhập biểu: `report_form` (biểu), `report_sheet` (tờ khai và trạng thái duyệt), `report_row`, `report_cell` (1,4 triệu ô), `report_cell_change` (lịch sử sửa), phân quyền theo biểu, hạn nộp, nhật ký thao tác. Đây là nguồn của dashboard tiến độ và đang chạy CDC.

### 4.4 Cái chỉ trang có
Hộ tịch, hội viên các đoàn thể, người có công, văn bằng, thủ tục hành chính, giấy chứng nhận đất, trạm BTS, địa giới hành chính, các CSDL mở (chợ, cầu, an toàn thực phẩm), thu chi ngân sách theo xã.

## 5. Hệ quả cho kho

| Việc | Đề xuất |
|---|---|
| Tài sản công | **Không crawl.** Dùng bản trong dump (đã có dashboard "6. Tài sản công") |
| Ngân sách | Ứng viên nạp đầu tiên: nhiều dữ liệu, ít thông tin cá nhân, bổ sung cho biểu nhập |
| Địa giới hành chính, danh mục dùng chung | Nạp sớm: dùng làm bảng danh mục chuẩn để nối các nguồn theo xã |
| Nhiệm vụ Tỉnh ủy, UBND | Đối chiếu với 250 nhiệm vụ trong dump trước khi chọn nguồn chính |
| Người dùng, hộ tịch, hội viên, người có công | Không nạp khi chưa có sự cho phép; nếu được phép thì chỉ làm số tổng hợp |
| Bảng `tk_` trùng với `ct_` | Chỉ lấy `ct_` (chi tiết), tự tính thống kê trong kho |

## 6. Câu hỏi cần trả lời
1. Trang analytics và ứng dụng IOC có chung nguồn không? Vì sao tài sản công có ở cả hai, và bản nào là bản gốc?
2. Dữ liệu trên trang cập nhật theo lịch nào?
3. Đơn vị nào được phép cho lấy hộ tịch, hội viên, người dùng?

## 7. Giới hạn của đối chiếu này
- So khớp bằng **số dòng và khóa mẫu**, mới làm kỹ cho tài sản công. Các chủ đề khác chỉ so quy mô và tên.
- Có 56 bảng trong dump trùng số dòng với bảng nào đó trên trang; ngoài 4 bảng tài sản công, các cặp còn lại khác hẳn chủ đề nên là trùng ngẫu nhiên, không tính.
- Phân lĩnh vực dựa trên tên CSDL; nhóm "Khác" còn lớn.
- Dump là bản ngày 26/11, trang quét ngày 09/12: số liệu lệch thời điểm.
