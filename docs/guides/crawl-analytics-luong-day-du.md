# Luồng crawl đủ: mọi CSDL của analytics.laocai.gov.vn → raw → silver (dbt)

Chế độ **kiểm thử**: nạp, dựng model, đối chiếu, rồi **xóa sạch** dữ liệu sau mỗi lô (retention). Chưa tạo mart.

## Chạy

```bash
cd src/analytics_crawler
python3 run_crawl_flow.py --sample 1000 --batch 100   # chạy/chạy tiếp (bỏ qua CSDL đã đạt), mỗi bảng lấy tối đa 1.000 dòng
python3 run_crawl_flow.py --report                    # tiến độ, CSDL cần chạy lại, cột nghi chứa dữ liệu cá nhân
python3 run_crawl_flow.py --verify                    # còn sót bảng/file crawl nào không (kể cả file S3 mồ côi)
python3 run_crawl_flow.py --purge                     # xóa silver + file S3 mồ côi + thư mục tải
```

Cần token trong `src/analytics_crawler/.env` (`CRAWL_TOKEN`, sống khoảng 24 giờ). Hết hạn thì luồng báo `DỪNG: token hết hạn`
và chờ token mới; chạy lại lệnh trên là tiếp tục từ chỗ dừng. Cờ khác: `--only <từ khóa>`, `--redo`, `--limit N`,
`--keep-silver`/`--keep-raw` (chỉ để chẩn đoán), `--keep-cdc`.

## Luồng một lô (100 CSDL cùng họ, xếp theo họ rồi theo số dòng)

1. **Kiểm Trino** còn trả lời (đợi tới 10 phút nếu đang khởi động lại).
2. **Tải** từng CSDL (3 luồng) → **nạp raw** `iceberg.raw.ext_analytics__<csdl>_<id8>__<bảng>`; file tải xóa ngay.
3. **dbt** (`src/dbt_lakehouse/crawl_project`, project riêng): mỗi *loại bảng* một model `an_<bảng>` gom mọi CSDL có bảng đó, bỏ cột cá nhân,
   thêm `csdl_id`. Bảng mới thêm trên trang sau lần quét được **tự sinh model**. Model lỗi do Trino quá tải thử lại tối đa 2 lần.
4. **Đối chiếu** số dòng raw = silver theo từng CSDL. Một CSDL chỉ **đạt** khi nạp được, mọi model của nó chạy xong và số dòng khớp;
   ngược lại nó được xếp chạy lại ở lần sau (lý do ghi ở `data/crawl_flow/ket-qua.jsonl`).
5. **Retention**: xóa dòng silver của lô, xóa bảng raw. `--purge` xóa luôn bảng silver và **file S3 mồ côi** (Trino `drop table`
   không dọn hết file khi bảng lỗi giữa chừng).

Luồng tự **tạm dừng DAG `cdc_lam_moi`** khi chạy (hai luồng cùng dồn vào Trino 1,5 GB làm nó hết bộ nhớ) và bật lại khi kết thúc, trừ
khi DAG đó đã bị người dùng tạm dừng từ trước.

## Dữ liệu cá nhân

- Cột bị bỏ khỏi silver theo **tên** (`pii_tokens` trong `crawl_project/dbt_project.yml`, khớp theo từng đoạn tên cột + các tên viết liền
  như `socccd`, `sdtdidong`).
- Bộ quét **nội dung** ô (số điện thoại, CCCD 12 số, email) ghi cột nghi ngờ mà tên cột không lộ ra vào `data/crawl_flow/pii-nghi-ngo.jsonl`
  (chỉ tên cột và tỷ lệ, không có giá trị). **Cần người rà** rồi thêm mẫu vào `pii_tokens`. CMND 9 số chỉ lọc theo tên cột (quét nội dung báo nhầm toạ độ, mã).

## Kiểm thử

```bash
python3 scripts/tests/test-crawl-flow-don-vi.py                       # đặt tên bảng (11.932 bảng thật), quét cá nhân, lọc theo tên
python3 scripts/tests/test-crawl-raw-gia-tri.py "xăng dầu" "di tích"  # đối chiếu TỪNG GIÁ TRỊ file tải ↔ raw (cần token), rồi xóa
```

## Hiệu năng (đã đo trên máy local, Trino 1,5 GB)

- **Macro gom bảng** (`crawl_union`) chỉ còn MỘT truy vấn `information_schema.columns` cho mỗi model, thay vì một lần lấy cột cho từng bảng raw
  (hàng chục nghìn lần gọi mỗi lô). Đo với 30 bảng raw mỗi model: thời gian mỗi model 6–20 giây → 3 giây; SQL biên dịch giống hệt bản cũ.
  Mức giảm tăng theo số CSDL trong lô.
- **Nạp raw** tốt nhất ở lô INSERT 1.000 dòng/600.000 ký tự (~400 dòng/giây); lô lớn hơn chậm hơn. Quét nội dung cá nhân tốn ~1% thời gian nạp.
- Mỗi lô ghi `giay_tai_va_nap` và `giay_dbt` vào `ket-qua-lo.jsonl` để thấy thời gian nằm ở tải API (giới hạn ~3,4 lời gọi/giây) hay ở dbt.
  Mỗi lần gọi dbt tốn thêm ~10 giây cố định (đọc 1.781 file model).

## Giới hạn đã biết

- Silver toàn kiểu chữ (chưa ép số, ngày); chưa có mart; mỗi bảng mới lấy mẫu 1.000 dòng.
- Nạp bằng `INSERT … VALUES` qua Trino: chậm, và Trino 1,5 GB sập khi lô lớn (máy local). Hướng cải thiện: ghi Parquet thẳng S3, nạp vào một bảng theo
  loại bảng có cột `csdl_id` (bỏ macro gom bảng).
- Bảng nguồn có tên chứa `/` hoặc ký tự điều khiển, hoặc API trả 500/404, bị bỏ qua và ghi lỗi.
- Tên bảng raw dùng 3 phần ngăn bởi `__`; tên CSDL cắt ở 40 ký tự không được kết thúc bằng `_` (đã sửa; có test).
