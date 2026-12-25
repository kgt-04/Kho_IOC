"""Giám sát mức sản phẩm, chạy bằng DAG `giam_sat_chat_luong` (30 phút/lần). Thoát 1 nếu có điểm không đạt.

Ba phép kiểm, mỗi phép in một dòng [OK]/[LỖI]:
  1. Đối chiếu: lần đối chiếu MỚI NHẤT của mỗi bảng (gov.recon_result) không được FAIL/LECH. Một lần FAIL cũ đã được lần
     sau sửa thì không báo.
  2. Cột cá nhân theo TÊN CỘT ở raw/silver/dwh/mart_* (bổ sung cho seeds/gov/pii_register.csv, vốn khớp tên chính xác). Cột
     nằm trong danh sách duyệt (APPROVED) được bỏ qua.
  3. CDC còn sống: mọi connector Kafka Connect phải RUNNING.
Không ghi vào nguồn; chỉ SELECT qua Trino.
"""
import os
import re
import sys
from datetime import datetime, timezone



class _Lazy:   # nạp lakehouse_writer (cần thư viện trino) khi dùng thật, để test regex chạy được ở máy không có trino
    def __getattr__(self, name):
        import lakehouse_writer
        return getattr(lakehouse_writer, name)


lake = _Lazy()

SENSITIVE = re.compile(r"dien_thoai|sdt|email|thu_dien_tu|cccd|dinh_danh|ho_va_ten|ho_ten|nguoi_dai_dien|chu_co_so|(^|_)ten_chu($|_(?!c))|"
                       r"chu_dau_tu|chu_so_huu|nguoi_su_dung|nguoi_lien_he|bi_thu_chi_bo|truong_thon|giam_doc|hieu_truong|nguoi_quan_ly|"
                       r"can_bo_phu_trach|(^|_)so_nha($|_)|(^|_)fax($|_)|mat_khau|password|passwordhash|so_cmnd|(^|_)cmnd($|_)")
# Cột trùng mẫu nhưng đã duyệt là KHÔNG nhạy cảm (tên cột chứa từ khóa nhưng không phải dữ liệu cá nhân), dạng "schema.bảng.cột"
# hoặc "cột" (áp mọi nơi). Thêm vào đây kèm lý do, đừng bỏ qua im lặng.
APPROVED = {
    "emailconfirmed": "cờ true/false của ASP.NET, không phải địa chỉ email",
    "must_change_password": "cờ true/false bắt đổi mật khẩu",
    "cccd_last4": "4 số cuối CCCD để đối chiếu người dùng nội bộ (đã được bộ lọc nguồn giữ lại có chủ đích)",
    "raw.skhcn__phan_cong.ho_ten": "tên cán bộ nội bộ được phân công (nguồn hệ thống); KHÔNG đưa ra bản xuất đối tác",
}
# Ngoại lệ CÓ CHỦ ĐÍCH: raw của luồng crawl (ext_analytics__*) giữ NGUYÊN BẢN dữ liệu nguồn để dựng lại/kiểm chứng; silver (crawl_silver) mới bỏ cột cá nhân.
# Không tính là lỗi nhưng luôn in ra ở dòng [GHI CHÚ] để không bị lãng quên; quyền đọc raw phải chặt (xem docs/08).
RAW_NGUYEN_BAN = re.compile(r"^ext_analytics__")
NOTES: list[str] = []
CDC_STALE_HOURS = float(os.getenv("CDC_STALE_HOURS", "7"))   # cdc_lam_moi nghỉ 00:00-05:00 nên khoảng trống ban đêm tới ~6 giờ là bình thường


def check_recon(cur) -> list[str]:
    rows = lake.q(cur, "select target_table, status, checked_at, src_rows, tgt_rows from ("
                       " select *, row_number() over (partition by target_table order by checked_at desc) rn "
                       " from iceberg.gov.recon_result where checked_at > current_timestamp - interval '2' day) where rn = 1 and status <> 'OK'")
    return [f"đối chiếu {r[0]}: {r[1]} lúc {r[2]} (nguồn={r[3]} đích={r[4]})" for r in rows]


def check_pii(cur) -> list[str]:
    rows = lake.q(cur, "select table_schema, table_name, column_name from iceberg.information_schema.columns "
                       "where table_schema in ('raw','silver','dwh') or table_schema like 'mart\\_%' escape '\\'")
    hits = [(s, t, c) for s, t, c in rows if SENSITIVE.search(c.lower()) and c.lower() not in APPROVED
            and f"{s}.{t}.{c}".lower() not in APPROVED]
    keep = [h for h in hits if h[0] == "raw" and RAW_NGUYEN_BAN.match(h[1])]
    if keep:
        NOTES.append(f"raw nguyên bản của luồng crawl có {len(keep)} cột nghi cá nhân ở {len({h[1] for h in keep})} bảng (giữ có chủ đích, silver đã bỏ)")
    bad = [f"{s}.{t}.{c}" for s, t, c in hits if (s, t, c) not in keep]
    return [f"cột nghi cá nhân: {b}" for b in sorted(bad)[:30]] + ([f"... và {len(bad) - 30} cột nữa"] if len(bad) > 30 else [])


def check_cdc_fresh(cur) -> list[str]:
    """CDC còn sống: mọi connector Kafka Connect phải RUNNING (cả connector và task).
    Không đo tuổi bản ghi đối chiếu: hệ thống rảnh thì CDC không có thay đổi để ghi, và bản đối chiếu `raw_cdc` chỉ do
    `cdc_recon_all` thủ công tạo ra nên sẽ cũ dần và báo sai."""
    import json, urllib.request
    url = os.getenv("CONNECT_URL", "http://kafka-connect:8083") + "/connectors?expand=status"
    data = json.load(urllib.request.urlopen(url, timeout=15))
    out = []
    for name, v in data.items():
        st = v.get("status", {})
        bad = [st.get("connector", {}).get("state")] + [t.get("state") for t in st.get("tasks", [])]
        if any(s != "RUNNING" for s in bad):
            out.append(f"connector {name}: trạng thái {bad}")
    if not data:
        out.append("Kafka Connect không có connector nào")
    return out

def main() -> int:
    cur, rc = lake.connect().cursor(), 0
    for name, fn in (("doi_chieu", check_recon), ("cot_ca_nhan", check_pii), ("cdc_connector", check_cdc_fresh)):
        try:
            problems = fn(cur)
        except Exception as e:  # noqa: BLE001 - một phép kiểm lỗi không che các phép khác
            problems = [f"không chạy được: {type(e).__name__}: {str(e)[:150]}"]
        print(f"[{'OK' if not problems else 'LỖI'}] {name}")
        for p in problems:
            print("   -", p)
        rc |= bool(problems)
    for n in NOTES:
        print("[GHI CHÚ]", n)
    return rc


if __name__ == "__main__":
    sys.exit(main())
