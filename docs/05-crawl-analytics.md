# 05. Crawl toàn bộ analytics.laocai.gov.vn (kiểm thử độ phủ)

Dùng khi cần đưa **mọi** CSDL có dữ liệu của trang (11.991 CSDL, 4.311 có dữ liệu, ~25 triệu dòng) qua luồng để kiểm tra model dbt chạy được. Khác luồng [04](04-dong-bo-analytics.md): crawl theo lô, kiểm xong có thể xóa; không phải kênh cập nhật định kỳ.

Mã: `src/analytics_crawler/`. Token: `CRAWL_TOKEN` trong `.env` (cùng loại token mục 04, ~24 giờ). Chỉ gọi endpoint đọc.

## Các bước

```
scan.py                 → data/crawl/scan.jsonl   (đếm bảng/dòng mỗi CSDL, không tải dữ liệu; ~1 giờ cho 11.991 CSDL, bỏ qua CSDL đã quét)
run_crawl_flow.py       → theo lô 100 CSDL cùng họ: tải → raw → dbt crawl_project → đối chiếu → (xóa)
nap_crawl_analytics     → DAG bấm tay: `load_crawl.py` (src/data_loader) + dbt build tag:crawl cho 3 CSDL đã làm mart (chợ, cầu, ATTP)
```

Một CSDL chỉ "đạt" khi nạp được, mọi model chạy xong và số dòng raw = silver. Cột cá nhân bị bỏ theo tên và quét theo nội dung. Chạy lại thì bỏ qua CSDL đã đạt. `--keep-silver` giữ dữ liệu ở `crawl_silver`; không có thì xóa sau mỗi lô (kể cả file S3 mồ côi). `--verify` kiểm còn sót dữ liệu không. Tự pause `cdc_lam_moi` khi chạy.

## Chạy (trong WSL, không chạy được trên Windows trực tiếp vì `fcntl`)

```
# môi trường: Ubuntu WSL, python venv có thư viện của crawler, docker CLI trỏ docker.exe
cd src/analytics_crawler
python run_crawl_flow.py --keep-silver [--sample 20]     # --sample: 20 dòng/bảng để kiểm model
```

## Lưu ý

- Site dùng TLS cũ: `client.py` cho phép `UNSAFE_LEGACY_RENEGOTIATION` (chỉ client crawler) và dùng kho chứng chỉ hệ thống.
- Chạy cùng Trino + OpenMetadata làm Windows hết RAM (từng bị dừng giữa chừng); đóng ứng dụng khác hoặc tạm tắt OM.
- Trino cần ≥ 3,5 GB (`mem_limit 3584m`, heap 3G).
