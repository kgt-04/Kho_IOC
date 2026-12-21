#!/usr/bin/env python3
"""Test đơn vị cho luồng crawl, chạy trên dữ liệu thật đã quét (data/crawl/*.jsonl), không cần mạng hay Trino:
  - đặt tên bảng raw: luôn tách được đúng 3 phần, model suy ra từ tên raw luôn bằng model của tên bảng nguồn (lỗi "__" đã gặp);
  - quét nội dung tìm dữ liệu cá nhân;
  - bộ lọc cột cá nhân theo tên bắt được các cột đã từng lọt vào silver.

  python3 scripts/tests/test-crawl-flow-don-vi.py
"""
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "src" / "data_loader"), str(ROOT / "src" / "analytics_crawler")]

import yaml  # noqa: E402
from crawl_flow_pii import PROJECT, dropped_by_name  # noqa: E402
from crawl_names import RAW, family, model_name, model_name_of_raw, raw_table, table_slug  # noqa: E402
from pii_content_scan import ColumnScan, kinds  # noqa: E402


def jsonl(name):
    return [json.loads(x) for x in (ROOT / "data" / "crawl" / name).read_text(encoding="utf-8").splitlines()]


class TenBangRaw(unittest.TestCase):
    def test_moi_cap_csdl_bang_deu_hop_le(self):
        names = {d["id"]: d["name"] for d in jsonl("scan.jsonl")}
        tables = [t for t in jsonl("tables.jsonl") if "table" in t and t["db_id"] in names]
        self.assertGreater(len(tables), 10000)
        for t in tables:
            raw = raw_table(names[t["db_id"]], t["db_id"], t["table"])
            self.assertTrue(RAW.match(raw), raw)
            self.assertEqual(raw.count("__"), 2, raw)                         # "__" chỉ là dấu ngăn cách, không nằm trong tên
            self.assertEqual(model_name_of_raw(raw), model_name(t["table"]), raw)

    def test_ten_khong_tran_do_dai_postgres(self):
        for t in jsonl("tables.jsonl"):
            if "table" in t:
                self.assertLessEqual(len(table_slug(t["table"])), 60)

    def test_ho_csdl(self):
        self.assertEqual(family("CSDL cơ sở lưu trú du lịch - Xã Chiềng Ken"), "csdl cơ sở lưu trú du lịch")
        self.assertEqual(family(family("CSDL di tích - Phường Sa Pa")), family("CSDL di tích - Phường Sa Pa"))


class QuetNoiDung(unittest.TestCase):
    def test_nhan_dang_dung_loai(self):
        self.assertIn("dien_thoai", kinds("0912 345 678"))
        self.assertIn("dien_thoai", kinds("liên hệ +84912345678 gặp ông A"))
        self.assertIn("cccd_cmnd", kinds("012345678901"))
        self.assertIn("email", kinds("a.b@laocai.gov.vn"))
        for ok in ("Xã Sơn Lương", "2026", "1.250.000", "0123", "12/05/2026"):
            self.assertEqual(kinds(ok), [], ok)

    def test_chi_bao_cot_co_nhieu_o_khop(self):
        scan = ColumnScan()
        for i in range(10):
            scan.add("lien_he", f"09123456{i:02d}")
            scan.add("ghi_chu", "bình thường" if i else "0912345678")
            scan.add("trong", None)
        found = scan.suspects()
        self.assertEqual(list(found), ["lien_he"])
        self.assertEqual(found["lien_he"]["kind"], "dien_thoai")


class LocTheoTen(unittest.TestCase):
    TOKENS = yaml.safe_load(PROJECT.read_text(encoding="utf-8"))["vars"]["pii_tokens"]

    def test_cot_tung_lot_vao_silver_nay_bi_loc(self):
        for col in ("socccd", "socmnd", "sohochieu", "sdtdidong", "sdtcodinhcanhan", "emailkhac", "tennhanvien", "nguyenquan",
                    "noisinh", "que_quan_thon_to", "tru_quan_xa_phuong", "madantoc", "tongiao", "giam_doc", "hieu_truong",
                    "ngaycapcccd", "noi_dang_ky_ho_khau_thuong_tru", "ho_ten", "dien_thoai_ban"):
            self.assertTrue(dropped_by_name(col, self.TOKENS), col)

    def test_cot_thong_ke_khong_bi_loc_nham(self):
        for col in ("so_luong", "ten_don_vi", "nam_bao_cao", "tong_so", "ma_xa", "ky_so_lieu", "dien_tich_m2"):
            self.assertFalse(dropped_by_name(col, self.TOKENS), col)


if __name__ == "__main__":
    unittest.main(verbosity=2)
