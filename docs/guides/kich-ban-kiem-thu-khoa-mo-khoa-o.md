# Kịch bản kiểm thử: khoá / mở khoá ô (cell) trong biểu báo cáo IOC

> Soạn 09/12/2026. **Chưa có đặc tả chức năng khoá ô** trong repo. Phần "Giả định" suy từ cấu trúc DB nguồn (dump 26/11/2026) và dùng thông lệ của nghiệp vụ biểu báo cáo. Mọi dòng phụ thuộc giả định đánh dấu **[GĐ-n]**, cần dev/BA xác nhận trước khi chạy.

## 1. Căn cứ từ hệ thống hiện có (đã kiểm trên DB)
| Điều đã thấy | Hệ quả cho kiểm thử |
|---|---|
| `report_form` có `lock_reason`, `locked_at_utc`, `locked_by` (hiện 0 biểu bị khoá), `ngung_at_utc` (137 biểu ngừng dùng) | Có khoá **cấp biểu**; kiểm tương tác với khoá cấp ô |
| `report_cell` chỉ có `id, row_id, col_key, num_value, text_value`: **không có cột khoá** | Khoá ô nếu có thì nằm ở bảng/JSON khác hoặc chưa tồn tại: cần dev chỉ rõ chỗ lưu |
| `report_form_query.allow_lock` (boolean) | Có cờ cho phép khoá ở cấu hình truy vấn biểu |
| `report_sheet.status`: nhap, cho_duyet, da_duyet, tra_lai; `row_version` | Khoá ô phải đối chiếu với trạng thái tờ khai và kiểm soát ghi đồng thời |
| `report_cell_change.action`: import (86.484), edit (19.511), restore (18.972), phien_ban | Nhật ký sửa ô đã có: khoá/mở khoá phải ghi vào đây hoặc nơi tương đương |
| `report_form.formulas_json`, `carry_json`, `hoi_khi_tong_da_duyet`, `tu_dinh_chinh` | Công thức, chuyển số kỳ trước, tự điều chỉnh: các đường ghi vào ô cần kiểm khi ô bị khoá |
| CDC bắt 4 bảng `report_*` | Nếu thêm cột khoá vào `report_cell` thì ảnh hưởng đường CDC (mục 9) |

## 2. Giả định (cần xác nhận)
- **GĐ-1** Khoá ô áp dụng cho từng ô (tờ khai × dòng × cột `col_key`), không phải cả biểu.
- **GĐ-2** Ô bị khoá: người dùng thường không sửa, không xoá, không dán đè được; vẫn xem được.
- **GĐ-3** Chỉ vai trò được cấp quyền (ví dụ người duyệt, quản trị biểu) mới khoá, mở khoá.
- **GĐ-4** Khoá và mở khoá bắt buộc ghi nhật ký (ai, khi nào, ô nào, lý do).
- **GĐ-5** Khoá ô không làm đổi trạng thái tờ khai; trạng thái `da_duyet` có thể đã chặn sửa độc lập.
- **GĐ-6** Khoá ô gắn với một phiên bản tờ khai và được giữ khi tạo phiên bản mới (cần xác nhận).

## 3. Phạm vi, môi trường, dữ liệu
- **Trong phạm vi:** giao diện nhập liệu, API, nhập từ Excel, công thức, chuyển số kỳ trước, phiên bản, nhật ký, phân quyền, hiệu năng.
- **Ngoài phạm vi:** dựng dashboard, kho dữ liệu (chỉ kiểm điểm giao tiếp ở mục 9).
- **Dữ liệu thử:** 1 biểu nhiều dòng (≥ 50 dòng × 10 cột) có công thức; 1 biểu có `carry_json`; 3 tờ khai ở các trạng thái nhap, cho_duyet, da_duyet; ít nhất 4 người dùng (nhập liệu, duyệt, quản trị, người không thuộc đơn vị).
- **Môi trường:** UAT, DB khôi phục từ dump. **Không chạy trên dữ liệu thật.** Sao lưu DB trước khi thử.

## 4. Ký hiệu
Ưu tiên: **P1** bắt buộc, **P2** quan trọng, **P3** bổ sung. Loại: CN chức năng, PQ phân quyền, TT trạng thái, DL dữ liệu, ĐT đồng thời, NK nhật ký, BM bảo mật, HN hiệu năng, GD giao diện, TH tích hợp.

## 5. Khoá / mở khoá cơ bản
| Mã | Loại | Ưu | Tiền điều kiện | Bước | Kết quả mong đợi |
|---|---|---|---|---|---|
| KO-01 | CN | P1 | Tờ khai `nhap`, người có quyền khoá | Chọn 1 ô, khoá, nhập lý do | Ô hiển thị trạng thái khoá; lưu thành công; có bản ghi nhật ký |
| KO-02 | CN | P1 | Ô đã khoá | Người nhập liệu thử sửa giá trị | Không sửa được, báo rõ "ô đã khoá"; giá trị không đổi trong DB |
| KO-03 | CN | P1 | Ô đã khoá | Người có quyền mở khoá | Ô sửa lại được; nhật ký có bản ghi mở khoá |
| KO-04 | CN | P1 | Nhiều ô | Khoá một vùng (hàng, cột, khối chọn) | Mọi ô trong vùng khoá; ô ngoài vùng không đổi |
| KO-05 | CN | P2 | Vùng đã khoá | Mở khoá chỉ một ô trong vùng | Chỉ ô đó mở; các ô còn lại vẫn khoá |
| KO-06 | CN | P2 | Ô đã khoá | Khoá lại ô đang khoá | Không lỗi, không nhân đôi bản ghi (idempotent), thông báo hợp lý |
| KO-07 | CN | P2 | Ô chưa khoá | Mở khoá ô chưa khoá | Không lỗi, trạng thái không đổi |
| KO-08 | CN | P2 | Ô trống (chưa có giá trị) | Khoá ô trống | Theo đặc tả: khoá được hoặc báo rõ; không tạo giá trị rỗng sai |
| KO-09 | DL | P1 | Ô khoá | Tải lại trang, đăng nhập lại, đổi trình duyệt | Trạng thái khoá giữ nguyên |
| KO-10 | CN | P3 | Lý do bắt buộc? | Khoá không nhập lý do | Theo đặc tả (bắt buộc hoặc cho phép trống); thông báo nhất quán |
| KO-11 | DL | P3 | Lý do dài, ký tự đặc biệt, tiếng Việt có dấu | Khoá với lý do 1.000 ký tự, `'`, `"`, `<script>` | Lưu đúng, hiển thị đúng, không lỗi hay chạy mã |

## 6. Phân quyền và cô lập đơn vị
| Mã | Loại | Ưu | Bước | Kết quả mong đợi |
|---|---|---|---|---|
| KO-20 | PQ | P1 | Người nhập liệu thường bấm khoá | Không có nút hoặc báo không đủ quyền; API trả 403 |
| KO-21 | PQ | P1 | Người nhập liệu mở khoá ô do người duyệt khoá | Bị từ chối |
| KO-22 | PQ | P1 | Người duyệt khoá và mở khoá ô của đơn vị mình | Thành công |
| KO-23 | PQ | P1 | Người của đơn vị A khoá ô của tờ khai đơn vị B (gọi API với `sheet_id` của B) | 403 hoặc 404; không đổi dữ liệu (kiểm tra IDOR) |
| KO-24 | PQ | P2 | Quản trị cấp cao hơn khoá ô đơn vị cấp dưới | Theo ma trận quyền được duyệt |
| KO-25 | PQ | P2 | Thu hồi quyền khoá của một người đang đăng nhập, người đó khoá tiếp | Bị từ chối ở lần gọi kế tiếp, không cần đăng nhập lại |
| KO-26 | PQ | P2 | Người khoá ô nghỉ việc, tài khoản bị vô hiệu | Người khác có quyền vẫn mở khoá được; không ô nào bị "kẹt" |
| KO-27 | PQ | P3 | Nhiều kho (stc, phường, xã…) cùng tên biểu | Khoá ở kho này không ảnh hưởng ô cùng `col_key` của kho khác |

## 7. Tương tác với trạng thái tờ khai, biểu và công thức
| Mã | Loại | Ưu | Tiền điều kiện | Bước | Kết quả mong đợi |
|---|---|---|---|---|---|
| KO-30 | TT | P1 | Tờ khai `cho_duyet`, có ô khoá | Trả lại (`tra_lai`) | Ô khoá giữ nguyên (theo GĐ-5) hoặc theo đặc tả; không mất khoá |
| KO-31 | TT | P1 | Tờ khai `da_duyet` | Khoá và mở khoá ô | Theo đặc tả: được hoặc bị chặn; thông báo nhất quán với việc sửa ô |
| KO-32 | TT | P1 | Tờ khai `tra_lai` có ô khoá | Người nhập sửa các ô khác rồi trình lại | Ô khoá vẫn không sửa được; ô khác sửa bình thường |
| KO-33 | TT | P2 | Biểu bị khoá cấp biểu (`locked_at_utc`) | Mở khoá một ô | Biểu còn khoá thì ô không sửa được dù đã mở khoá cấp ô |
| KO-34 | TT | P2 | Biểu `ngung_at_utc` | Khoá, mở khoá ô | Theo đặc tả; không lỗi 500 |
| KO-35 | CN | P1 | Ô nhập tay bị khoá; ô khác có công thức dùng nó | Sửa ô nguồn của công thức (ô khác) | Ô khoá vẫn giữ giá trị; ô tính từ công thức tính lại đúng |
| KO-36 | CN | P1 | Ô **kết quả công thức** bị khoá | Đổi ô đầu vào | Theo đặc tả: giữ giá trị cũ hoặc báo xung đột; không âm thầm ghi đè |
| KO-37 | CN | P1 | Biểu có `carry_json` (chuyển số kỳ trước) | Tạo tờ khai kỳ mới khi ô kỳ trước bị khoá | Ô kỳ mới nhận số chuyển; khoá không bị sao chép sai (theo đặc tả) |
| KO-38 | CN | P1 | Ô khoá | Nhập lại từ Excel (import) file có giá trị khác ở ô đó | Ô khoá không bị ghi đè; báo cáo import liệt kê ô bị bỏ qua |
| KO-39 | CN | P1 | Ô khoá | "Khôi phục phiên bản" (`restore`) | Ô khoá không bị đè, hoặc có cảnh báo rõ; không mất dữ liệu |
| KO-40 | CN | P2 | Ô khoá | Dán nhiều ô (copy-paste) đè lên vùng chứa ô khoá | Chỉ ô khoá bị bỏ qua, các ô khác dán bình thường, có thông báo |
| KO-41 | CN | P2 | Ô khoá | Xoá dòng chứa ô khoá; xoá cả tờ khai | Theo đặc tả (chặn hoặc cho xoá có cảnh báo); không để lại khoá mồ côi |
| KO-42 | CN | P2 | Biểu `tu_dinh_chinh` | Tự điều chỉnh khi ô liên quan bị khoá | Không ghi đè ô khoá |
| KO-43 | CN | P3 | Ô khoá | Xuất Excel | Ô khoá xuất đúng giá trị; có thể đánh dấu khoá (theo đặc tả) |

## 8. Đồng thời, nhật ký, bảo mật, hiệu năng
| Mã | Loại | Ưu | Bước | Kết quả mong đợi |
|---|---|---|---|---|
| KO-50 | ĐT | P1 | A và B cùng mở tờ khai; A khoá ô; B (chưa tải lại) sửa ô đó | B bị chặn hoặc nhận xung đột (`row_version`); không ghi đè |
| KO-51 | ĐT | P1 | A khoá, B mở khoá cùng ô cùng lúc | Kết quả nhất quán một trạng thái; nhật ký ghi đủ cả hai; không lỗi 500 |
| KO-52 | ĐT | P2 | Hai phiên cùng khoá một ô | Chỉ một bản ghi khoá (không trùng) |
| KO-53 | NK | P1 | Khoá rồi mở khoá một ô | Nhật ký có: người, thời điểm UTC, `sheet`, `row`, `col_key`, hành động khoá hoặc mở khoá, lý do |
| KO-54 | NK | P2 | Thử sửa ô khoá bị chặn | Có ghi nhận lần thử (theo đặc tả) hoặc ít nhất không ghi nhận sửa thành công |
| KO-55 | NK | P2 | Xem nhật ký | Không sửa, không xoá được bản ghi nhật ký khoá |
| KO-60 | BM | P1 | Gọi API sửa ô bằng cách bỏ qua giao diện (Postman) với ô đã khoá | Từ chối ở **máy chủ**, không chỉ ẩn nút |
| KO-61 | BM | P1 | Sửa tham số: đổi `sheet_id`, `row_id`, `col_key` khi gọi API khoá | Không khoá, mở khoá được ô ngoài quyền (IDOR, kiểm cả ID dạng UUID đoán được) |
| KO-62 | BM | P2 | Gửi cờ khoá giả trong thân yêu cầu sửa ô (mass assignment) | Bị bỏ qua; không tự mở khoá được |
| KO-63 | BM | P2 | Phiên hết hạn, token sai | 401; không đổi dữ liệu |
| KO-64 | BM | P2 | Giá trị lý do chứa mã độc, SQL | Không thực thi; lưu và hiển thị an toàn |
| KO-70 | HN | P2 | Khoá 10.000 ô một lần (vùng lớn) | Hoàn tất trong thời gian chấp nhận được (ngưỡng do BA đặt); không treo giao diện |
| KO-71 | HN | P3 | Tờ khai 5.000 ô, 500 ô khoá | Tải và cuộn mượt, không chậm bất thường |
| KO-72 | HN | P3 | 50 người cùng khoá ô khác nhau của nhiều tờ khai | Không lỗi, không deadlock |

## 9. Giao diện và tích hợp
| Mã | Loại | Ưu | Bước | Kết quả mong đợi |
|---|---|---|---|---|
| KO-80 | GD | P2 | Nhìn ô khoá và ô thường | Phân biệt rõ (biểu tượng, màu, gợi ý khi rê chuột kèm lý do và người khoá) |
| KO-81 | GD | P2 | Dùng bàn phím (Tab, Enter) với ô khoá | Không nhập được; focus không kẹt |
| KO-82 | GD | P3 | Thu nhỏ màn hình, trình duyệt Chrome, Edge, Firefox | Hiển thị đúng ở các trình duyệt chính |
| KO-83 | GD | P3 | Thông báo lỗi | Tiếng Việt có dấu, nêu rõ nguyên nhân, không lộ chi tiết kỹ thuật |
| KO-90 | TH | P1 | Nếu thêm cột khoá vào `report_cell` | CDC (Debezium → Iceberg) vẫn chạy: cột mới xuất hiện trong `cdc_ioc_public__report_cell`, `cdc_state` vẫn khớp số dòng nguồn (`doi_chieu_cdc` lệch 0) |
| KO-91 | TH | P1 | Khoá, mở khoá nhiều ô rồi chờ lượt `cdc_lam_moi` | Số liệu silver, mart không đổi nếu chỉ đổi cờ khoá (không đổi giá trị) |
| KO-92 | TH | P2 | Mở khoá và sửa giá trị trong khi CDC chạy | Sự kiện sửa đến Iceberg theo đúng thứ tự (`_lsn`); `cdc_state` giữ giá trị cuối |
| KO-93 | TH | P3 | Dump và khôi phục DB (bảng khoá) | Trạng thái khoá giữ nguyên sau khôi phục |

## 10. Điều kiện vào, ra
- **Vào:** có đặc tả khoá ô được duyệt; môi trường UAT sẵn sàng; dữ liệu thử đã nạp; ma trận quyền được duyệt.
- **Ra:** 100% ca P1 đạt; ≥ 90% ca P2 đạt; không còn lỗi mức nghiêm trọng (mất dữ liệu, bypass khoá, lộ dữ liệu chéo đơn vị); lỗi còn lại có kế hoạch.
- **Tạm dừng:** lỗi chặn (không khoá được ô, API 500 liên tục) hoặc môi trường hỏng.

## 11. Câu hỏi cần dev và BA trả lời
1. Khoá ô lưu ở đâu (bảng nào, cột nào)? Có ở môi trường hiện tại chưa?
2. Ma trận quyền: ai khoá, ai mở khoá, có "chỉ người khoá mới mở được" không?
3. Khoá có theo phiên bản tờ khai, và có giữ khi sang kỳ mới (`carry_json`) không?
4. Khoá ô có áp dụng khi tờ khai `da_duyet` không?
5. Ô công thức bị khoá xử lý thế nào khi ô đầu vào đổi?
6. Import Excel và `restore` bỏ qua ô khoá hay báo lỗi cả lô?
7. Nhật ký khoá ghi vào `report_cell_change` (thêm `action`) hay bảng riêng?
8. Ngưỡng hiệu năng chấp nhận (số ô, thời gian)?

## 12. Rủi ro kiểm thử
- Chưa có đặc tả: các ca đánh dấu [GĐ] có thể sai và phải viết lại sau khi có đặc tả.
- Chưa thấy chức năng khoá ô ở dump: có thể chưa phát triển, khi đó tài liệu này dùng làm cơ sở viết đặc tả.
- Ca đồng thời (KO-50 đến 52) khó tái hiện bằng tay, cần công cụ gọi API song song.
