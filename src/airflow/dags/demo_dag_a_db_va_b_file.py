"""Airflow DAG demo luồng A (DB nghiệp vụ, batch) và B (file CSV/XLSX). Cùng các bước với scripts/demo/flows/{a,b}."""
import shutil
from pathlib import Path

from demo_flows_common import dbt, demo_dag, expect, loader, one, show
from ioc_lakehouse_common import DATA_DIR

SRC, RAW = "src_ioc.ioc_dieu_hanh.phan_anh", "iceberg.raw.ioc_dieu_hanh__phan_anh"
SILVER, DWH = "iceberg.silver.stg_dieu_hanh_phan_anh", "iceberg.dwh.fct_phan_anh"
MART = "iceberg.mart_dieu_hanh.phan_anh"


def count(table: str) -> int:
    return one(f"select count(*) from {table}")


def same(before: str, after: str) -> None:
    x, y = count(before), count(after)
    expect(x > 0 and x == y, f"số dòng khớp: {before} = {x}, {after} = {y}")


def a_nguon():
    show("Trạng thái phản ánh tại nguồn (chỉ đọc)", f"select trang_thai, count(*) so_phan_anh from {SRC} group by 1 order by 2 desc")
    expect(count(SRC) > 0, f"nguồn có {count(SRC)} phản ánh")


def a_raw():
    dbt("run", "--select", "raw_ioc_dieu_hanh__phan_anh")
    same(SRC, RAW)


def a_silver():
    dbt("run", "--select", "stg_dieu_hanh_phan_anh")
    same(RAW, SILVER)


def a_dwh():
    dbt("run", "--select", "fct_phan_anh")
    show("Chỉ số tính thêm", f"select count(*) so_dong, round(avg(gio_xu_ly),1) gio_xu_ly_tb, count_if(xu_ly_tre) xu_ly_tre from {DWH}")
    same(SILVER, DWH)


def a_mart():
    dbt("run", "--select", "mart_dieu_hanh__phan_anh")
    show("Top lĩnh vực", f"select linh_vuc, count(*) so_phan_anh from {MART} group by 1 order by 2 desc limit 5")
    same(DWH, MART)


def a_kiem_thu():
    dbt("test", "--select", "raw_ioc_dieu_hanh__phan_anh", "stg_dieu_hanh_phan_anh", "fct_phan_anh",
        "mart_dieu_hanh__phan_anh", "assert_recon_latest_ok", "assert_no_pii_columns")
    show("Đối chiếu mới nhất", "select checked_at, target_table, src_rows, tgt_rows, sample_match, status from iceberg.gov.recon_result "
         "where target_table like '%ioc_dieu_hanh__phan_anh%' order by checked_at desc limit 3")
    same(SRC, MART)


demo_a = demo_dag("demo_a_db_batch", "**Luồng A** — DB nghiệp vụ → raw → silver → dwh → mart (phản ánh hiện trường). Nguồn chỉ đọc.", [
    ("xem_nguon", "Dữ liệu tại nguồn IOC, hệ thống chỉ đọc. Ta theo số dòng này qua từng tầng.", a_nguon),
    ("nap_raw", "Chụp vào raw trên Iceberg, tự đối chiếu số dòng, chữ ký bảng, mẫu.", a_raw),
    ("silver", "Chuẩn hóa tên cột, không mất không nhân dòng.", a_silver),
    ("dwh", "Tính thời gian xử lý và cờ trễ hạn.", a_dwh),
    ("mart", "Bảng công bố cho báo cáo.", a_mart),
    ("kiem_thu", "Kiểm thử và nhật ký; số ở mart khớp số ở nguồn.", a_kiem_thu),
])

SAMPLE = DATA_DIR / "samples" / "demo"
BAD = DATA_DIR / "inbox" / "_demo_b_bad"
SILVER_B = ["ext_demo__report_form", "ext_demo__report_sheet", "ext_demo__bieu_so_lieu", "ext_demo__bieu_danh_muc",
            "stg_report_form", "stg_report_sheet", "stg_bieu_so_lieu", "stg_bieu_danh_muc"]
MART_B = ["dim_bieu", "fct_trang_thai_bieu", "fct_so_lieu_da_duyet", "mart_tien_do_bieu__danh_sach_bieu",
          "mart_tien_do_bieu__trang_thai_bieu", "mart_tien_do_bieu__so_lieu_da_duyet"]


def raw_counts() -> list:
    return [count(f"iceberg.raw.ext_demo__{e}") for e in ("forms", "sheets", "values")]


def load_sample() -> str:
    return loader("--source", "demo", "--dir", str(SAMPLE))


def b_hop_dong():
    for name in ("forms.csv", "sheets.csv", "values.xlsx"):
        print(name, (SAMPLE / name).stat().st_size, "bytes")
    print("".join((SAMPLE / "sheets.csv").read_text(encoding="utf-8-sig").splitlines(True)[:4]))


def b_nap():
    loader("--source", "demo", "--purge")
    expect(load_sample().count("ĐÃ NẠP") == 3, "nạp đủ 3 file hợp lệ")
    show("Mỗi dòng raw mang tên file và mã băm", "select _source_file, substr(_sha256,1,16) sha256, count(*) so_dong "
         "from iceberg.raw.ext_demo__values group by 1,2")


def b_tu_choi():
    before = raw_counts()
    shutil.rmtree(BAD, ignore_errors=True)
    shutil.copytree(SAMPLE, BAD, copy_function=shutil.copyfile)
    sheet = Path(BAD / "sheets.csv")
    lines = sheet.read_text(encoding="utf-8-sig").splitlines()
    lines[0] = lines[0].replace(",status", "")
    sheet.write_text("\n".join(lines) + "\n", encoding="utf-8")
    out = loader("--source", "demo", "--dir", str(BAD), ok_codes=(1, 2))
    shutil.rmtree(BAD, ignore_errors=True)
    expect("TỪ CHỐI" in out, "file thiếu cột bắt buộc bị từ chối")
    expect(raw_counts() == before, f"raw giữ nguyên {before}")


def b_trung():
    before = raw_counts()
    expect(load_sample().count("BỎ QUA") == 3 and raw_counts() == before, "gửi lại cùng file: bỏ qua cả 3, không nhân đôi")


def b_silver():
    dbt("run", "--select", *SILVER_B)
    r = count("iceberg.raw.ext_demo__sheets")
    s = one("select count(*) from iceberg.silver.stg_report_sheet where kho='demo'")
    expect(r > 0 and r == s, f"tờ khai: raw {r} = silver {s}")


def b_mart():
    dbt("run", "--select", *MART_B)
    show("Tờ khai trên mart", "select ma_bieu, ky, trang_thai, da_duyet from iceberg.mart_tien_do_bieu.trang_thai_bieu where kho='demo' order by 1,2")
    r = count("iceberg.raw.ext_demo__sheets")
    m = one("select count(*) from iceberg.mart_tien_do_bieu.trang_thai_bieu where kho='demo'")
    expect(r == m, f"mart đủ {m} tờ khai (raw {r})")


def b_nhat_ky():
    dbt("test", "--select", *SILVER_B, *MART_B)
    show("Nhật ký nhận file", "select logged_at, entity, file, row_count, status from iceberg.gov.ingest_log "
         "where source='demo' order by logged_at desc limit 9")


demo_b = demo_dag("demo_b_file", "**Luồng B** — file CSV/XLSX → hợp đồng cột → raw → silver → mart.", [
    ("xem_file", "Đơn vị ngoài gửi file; hợp đồng quy định cột và kiểu.", b_hop_dong),
    ("nap_hop_le", "Mỗi dòng mang tên file và mã băm, truy được về file gốc.", b_nap),
    ("tu_choi_file_sai", "File sai bị chặn tại cửa, dữ liệu đang có không đổi.", b_tu_choi),
    ("gui_lai_trung", "Gửi lại cùng file không nhân đôi số liệu.", b_trung),
    ("silver", "Ánh xạ về cùng mô hình chuẩn với hệ thống nội bộ.", b_silver),
    ("mart", "Mart hiện đủ tờ khai theo trạng thái.", b_mart),
    ("nhat_ky", "Nhận, bỏ qua, từ chối đều có nhật ký.", b_nhat_ky),
])
