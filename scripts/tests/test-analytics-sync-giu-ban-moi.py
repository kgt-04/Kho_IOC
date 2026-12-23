#!/usr/bin/env python3
"""Test đơn vị cho chế độ "chỉ giữ bản mới nhất" của đồng bộ analytics (nhóm có "keep_deleted": false), không cần mạng, Trino hay token.
Lakehouse và trang nguồn được giả trong bộ nhớ; state/export ghi vào thư mục tạm.

  python3 scripts/tests/test-analytics-sync-giu-ban-moi.py

Kiểm: (1) dòng bị sửa/bỏ ở nguồn bị XÓA HẲN khỏi lakehouse, (2) bảng nguồn thành rỗng thì lakehouse và state cũng rỗng và dòng quay lại vẫn được nạp,
(3) nhóm cũ (keep_deleted mặc định) vẫn chỉ ĐÁNH DẤU _deleted_at, (4) mọi nhóm trong watchlist.json hợp lệ và alias không trùng.
"""
import json
import os
import sys
import tempfile
import types
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TMP = tempfile.mkdtemp(prefix="sync-test-")
os.environ["DATA_DIR"] = TMP
(Path(TMP) / "sync").mkdir()
(Path(TMP) / "export").mkdir()
sys.path.insert(0, str(ROOT / "src" / "data_loader"))

stub = types.ModuleType("lakehouse_writer")      # engine -> lakeio import lakehouse_writer (cần Trino); giả để import được
stub.q = lambda cur, sql: []
stub.lit = lambda v: "NULL" if v is None else "'" + str(v).replace("'", "''") + "'"
stub.connect = lambda: None
sys.modules["lakehouse_writer"] = stub

from analytics_sync import engine, lakeio, state  # noqa: E402

LAKE = {}   # tên bảng -> {hash: {"row": dict, "deleted": bool}}


class FakeLake:
    """Thay các hàm ghi lakehouse bằng bộ nhớ, giữ đúng ngữ nghĩa của lakeio thật."""
    @staticmethod
    def exists(cur, name): return name in LAKE
    @staticmethod
    def ensure(cur, name, cols): LAKE.setdefault(name, {})
    @staticmethod
    def existing(cur, name, hashes): return {h for h in hashes if h in LAKE.get(name, {})}
    @staticmethod
    def insert(cur, name, cols, rows, hashes):
        for r, h in zip(rows, hashes):
            LAKE[name][h] = {"row": r, "deleted": False}
    @staticmethod
    def mark_deleted(cur, name, hashes):
        for h in hashes:
            if h in LAKE[name]:
                LAKE[name][h]["deleted"] = True
    @staticmethod
    def purge(cur, name, hashes):
        for h in hashes:
            LAKE[name].pop(h, None)
    @staticmethod
    def live_hashes(cur, name, nguon=None):
        return {h for h, v in LAKE.get(name, {}).items() if not v["deleted"] and (nguon is None or v["row"].get("nguon_xa") == nguon)}


for fn in ("exists", "ensure", "existing", "insert", "mark_deleted", "purge", "live_hashes"):
    setattr(lakeio, fn, getattr(FakeLake, fn))


class FakeClient:
    def __init__(self): self.rows = []
    def paged(self, kind, params, body): return iter(list(self.rows))


def table(n, size):
    return {"tableName": "tbl_a", "totalRecords": n, "tableSizeBytes": size, "history": {"structureVersion": 1}}


class GiuBanMoi(unittest.TestCase):
    def setUp(self):
        LAKE.clear()
        for f in Path(TMP, "sync").glob("*"):
            f.unlink()
        self.st = state.State("t")
        self.cl = FakeClient()
        engine.WATCHLIST["_moi"] = {"databases": {"a": "x"}, "export": {"exclude_contact": True}, "keep_deleted": False}
        engine.WATCHLIST["_cu"] = {"databases": {"b": "y"}, "export": {"exclude_contact": True}}
        self.n = 0

    def sync(self, group, alias, rows):
        self.cl.rows = rows
        self.n += 1
        engine.sync_table(self.cl, self.st, None, group, alias, "dbid", table(len(rows), 100 + self.n), "check")

    def lake(self, alias):
        return LAKE[self.st.lake_name(alias, "tbl_a", lakeio.table_name(alias, "tbl_a"))]

    def test_dong_bi_sua_bi_xoa_han(self):
        self.sync("_moi", "a", [{"id": 1, "ten": "A"}, {"id": 2, "ten": "B"}, {"id": 3, "ten": "C"}])
        self.assertEqual(len(self.lake("a")), 3)
        self.sync("_moi", "a", [{"id": 1, "ten": "A"}, {"id": 2, "ten": "B sửa"}, {"id": 3, "ten": "C"}])   # sửa 1 dòng = bỏ 1 + thêm 1
        rows = self.lake("a")
        self.assertEqual(len(rows), 3, "lakehouse phải còn đúng 3 dòng của bản mới nhất")
        self.assertFalse(any(v["deleted"] for v in rows.values()), "không còn dòng đánh dấu xóa")
        self.assertIn("B sửa", [v["row"]["ten"] for v in rows.values()])
        self.assertNotIn("B", [v["row"]["ten"] for v in rows.values()])

    def test_dong_bi_bo_han(self):
        self.sync("_moi", "a", [{"id": 1}, {"id": 2}])
        self.sync("_moi", "a", [{"id": 1}])
        self.assertEqual(len(self.lake("a")), 1)

    def test_bang_thanh_rong_roi_co_lai(self):
        self.sync("_moi", "a", [{"id": 1}, {"id": 2}])
        self.sync("_moi", "a", [])
        self.assertEqual(len(self.lake("a")), 0, "bảng nguồn rỗng thì lakehouse rỗng")
        self.assertEqual(self.st.hashes("a", "tbl_a"), set(), "state cũng phải rỗng")
        self.sync("_moi", "a", [{"id": 1}, {"id": 2}])        # dòng quay lại phải được nạp lại, không bị bỏ sót vì hash cũ
        self.assertEqual(len(self.lake("a")), 2)

    def test_nhom_cu_van_chi_danh_dau(self):
        self.sync("_cu", "b", [{"id": 1}, {"id": 2}])
        self.sync("_cu", "b", [{"id": 1}])
        rows = self.lake("b")
        self.assertEqual(len(rows), 2, "nhóm cũ giữ dấu vết")
        self.assertEqual(sum(v["deleted"] for v in rows.values()), 1)

    def test_khong_doi_khong_ghi_gi(self):
        self.sync("_moi", "a", [{"id": 1}])
        before = json.dumps(LAKE, sort_keys=True, default=str)
        self.cl.rows = [{"id": 1}]
        engine.sync_table(self.cl, self.st, None, "_moi", "a", "dbid", table(1, 101), "check")   # cùng dấu vân tay
        self.assertEqual(before, json.dumps(LAKE, sort_keys=True, default=str))


class Watchlist(unittest.TestCase):
    def setUp(self):
        self.wl = json.loads((ROOT / "src/data_loader/analytics_sync/watchlist.json").read_text(encoding="utf-8"))

    def test_alias_khong_trung_va_hop_le(self):
        import re
        seen = []
        for g, spec in self.wl.items():
            self.assertRegex(g, r"^[a-z0-9_]+$")
            self.assertTrue(spec["databases"] or spec.get("database_prefixes"), g)
            for alias in list(spec["databases"]) + list(spec.get("database_prefixes", {})):
                self.assertRegex(alias, r"^[a-z0-9_]+$", alias)
                seen.append(alias)
        self.assertEqual(len(seen), len(set(seen)), "alias trùng giữa các nhóm")

    def test_ten_csdl_khong_trung(self):
        names = [n for spec in self.wl.values() for n in list(spec["databases"].values()) + list(spec.get("database_prefixes", {}).values())]
        self.assertEqual(len(names), len(set(names)))

    def test_moi_nhom_chi_giu_ban_moi_va_bo_lien_he(self):
        for g, spec in self.wl.items():
            self.assertIs(spec.get("keep_deleted"), False, g)
            self.assertIs(spec["export"]["exclude_contact"], True, g)

    def test_khong_co_csdl_du_lieu_ca_nhan(self):
        cam = ("người dùng", "Khai sinh", "Khai tử", "Hôn nhân", "hộ tịch", "Khám bệnh", "Người có công", "cán bộ", "hội viên", "đoàn viên", "Văn bằng")
        for spec in self.wl.values():
            for n in list(spec["databases"].values()) + list(spec.get("database_prefixes", {}).values()):
                self.assertFalse(any(c.lower() in n.lower() for c in cam), f"CSDL có thể chứa dữ liệu cá nhân: {n}")
                self.assertNotIn("CNTT", n, f"thiết bị CNTT có cột số CCCD và tên người dùng: {n}")


class XuatBanKhongCoCaNhan(unittest.TestCase):
    """Bản xuất mở cho bên ngoài: không được lọt cột định danh cá nhân. Danh sách dưới đây là tên cột THẬT đã gặp trong 154 bảng đã nạp."""
    NHAY_CAM = ["ho_va_ten_bi_thu_chi_bo", "ho_va_ten_truong_thon_to_truong", "so_cccd_bi_thu_chi_bo", "so_cccd_truong_thon_to_truong",
                "so_dinh_danh_ca_nhan_truong_thon_to_truong", "so_dien_thoai_bi_thu_chi_bo", "ten_chu_co_so_nguoi_dai_dien", "nguoi_dai_dien",
                "nguoi_dai_dien_phap_luat", "nguoi_dai_dien_theo_phap_luat", "sdt_nguoi_dai_dien", "dien_thoai_giam_doc", "giam_doc", "dien_thoai_hieu_truong",
                "ho_ten_nguoi_lao_dong", "ho_ten_nguoi_quan_ly_diem_dich_vu_buu_chinh", "can_bo_phu_trach_moi_truong_ho_ten_sdt", "dia_chi_so_nha_ten_duong",
                "dia_chi_email_lien_he", "dien_thoai", "email", "fax", "ten_chu_dau_tu_ha_tang",
                "ma_dinh_danh_ho_ten_so_dien_thoai_nguoi_quan_ly_diem_dich_vu"]
    DUOC_GIU = ["ten_cua_hang", "xa_phuong", "vi_do", "kinh_do", "muc_do_nguy_co", "dia_chi_chi_tiet", "dia_chi_day_du", "co_thiet_bi_thu_hoi_hoi",
                "ma_trang_thiet_bi_thu_hoi_hoi_xang_dau", "so_cot_bom", "dien_tich_km2", "ten_don_vi", "ten_tai_nguyen_du_lich"]

    def test_bo_cot_ca_nhan(self):
        from analytics_sync import export
        kept = export.keep_columns({c: c for c in self.NHAY_CAM + self.DUOC_GIU}, True, None)
        self.assertEqual(sorted(kept), sorted(self.DUOC_GIU), "cột nhạy cảm lọt ra bản xuất hoặc cột công khai bị bỏ nhầm")

    def test_bo_cot_theo_nhom(self):
        from analytics_sync import export
        wl = json.loads((ROOT / "src/data_loader/analytics_sync/watchlist.json").read_text(encoding="utf-8"))
        cols = {c: c for c in ("dia_chi", "ten_co_so", "loai_hinh", "xa_phuong")}
        self.assertEqual(sorted(export.keep_columns(cols, True, wl["attp"]["export"]["exclude_columns"])), ["loai_hinh", "xa_phuong"])
        self.assertEqual(sorted(export.keep_columns(cols, True, None)), ["dia_chi", "loai_hinh", "ten_co_so", "xa_phuong"], "nhóm khác vẫn giữ địa chỉ tổ chức")
        self.assertIs(wl["ngan_sach"]["export"]["enabled"], False, "dữ liệu ngân sách chỉ dùng nội bộ, không xuất API")


class GomTheoXa(unittest.TestCase):
    def test_expand_khop_tien_to_va_chi_lay_xa_phuong(self):
        engine.find_databases = lambda client, force=False: {
            "CSDL Thu ngân sách": ["a"], "CSDL Thu ngân sách - Phường Cam Đường": ["b"], "CSDL Thu ngân sách - Xã Bảo Hà": ["c"],
            "CSDL Thu ngân sách tổng hợp": ["d"], "CSDL Chi ngân sách - Phường Lào Cai": ["e"], "CSDL khác - Xã X": ["f"]}
        out = engine.expand(None, {"databases": {"x": "CSDL khác - Xã X"}, "database_prefixes": {"thu_ns": "CSDL Thu ngân sách", "chi_ns": "CSDL Chi ngân sách"}})
        got = {(a, t, m) for a, t, m in out}
        self.assertIn(("x", "CSDL khác - Xã X", None), got)
        self.assertFalse(any(t == "CSDL Thu ngân sách" for _, t, _ in out), "bản cấp tỉnh mặc định bị bỏ (tổng hợp của xã, quá lớn)")
        self.assertIn(("thu_ns__xa_bao_ha", "CSDL Thu ngân sách - Xã Bảo Hà", ("thu_ns", "Xã Bảo Hà")), got)
        self.assertIn(("chi_ns__phuong_lao_cai", "CSDL Chi ngân sách - Phường Lào Cai", ("chi_ns", "Phường Lào Cai")), got)
        self.assertFalse(any(t == "CSDL Thu ngân sách tổng hợp" for _, t, _ in out), "tên chỉ bắt đầu giống nhau không được tính là bản theo xã")
        self.assertEqual(len(out), 4)
        bat = engine.expand(None, {"databases": {}, "include_toan_tinh": True, "database_prefixes": {"thu_ns": "CSDL Thu ngân sách"}})
        self.assertIn(("thu_ns__toan_tinh", "CSDL Thu ngân sách", ("thu_ns", "Toàn tỉnh")), bat)

    def test_bang_qua_lon_khong_lam_dung_ca_luot(self):
        LAKE.clear()
        for f in Path(TMP, "sync").glob("*"):
            f.unlink()
        st = state.State("h")
        engine.WATCHLIST["_ns"] = {"databases": {}, "export": {"exclude_contact": True, "enabled": False}, "keep_deleted": False}
        engine.find_databases = lambda client, force=False: {"CSDL x": ["id1"]}

        class Cl(FakeClient):
            def paged(self, kind, params, body):
                if kind == "tables":
                    return iter([{**table(1, 1), "tableName": "to", "dataType": "STRUCTURED"}, {**table(1, 1), "tableName": "nho", "dataType": "STRUCTURED"}])
                return iter([{"a": 1}] * (engine.MAX_ROWS + 1)) if params["table"] == "to" else iter([{"a": 1}])
        n = engine.sync_db(Cl(), st, None, "_ns", "x", "CSDL x", "check", ("k", "Xã A"))
        self.assertEqual(n, 0)
        self.assertEqual(len(LAKE[lakeio.table_name("k", "nho")]), 1, "bảng nhỏ vẫn được nạp dù bảng lớn lỗi")
        self.assertTrue(any(r["kind"] == "error" for r in st.db.execute("select * from events")), "bảng lỗi phải có nhật ký")

    def test_hai_xa_cung_noi_dung_vao_chung_mot_bang(self):
        LAKE.clear()
        for f in Path(TMP, "sync").glob("*"):
            f.unlink()
        st = state.State("g")
        engine.WATCHLIST["_ns"] = {"databases": {}, "export": {"exclude_contact": True, "enabled": False}, "keep_deleted": False}
        cl = FakeClient()
        rows = [{"chi_tieu": "Thuế", "so": "10"}]
        for i, (alias, xa) in enumerate((("thu_ns__xa_a", "Xã A"), ("thu_ns__xa_b", "Xã B"))):
            cl.rows = rows       # hai xã có dòng giống hệt nhau
            engine.sync_table(cl, st, None, "_ns", alias, "d", table(1, 100 + i), "check", ("thu_ns", xa))
        lake = LAKE[lakeio.table_name("thu_ns", "tbl_a")]
        self.assertEqual(len(lake), 2, "một bảng chung chứa dòng của cả hai xã, không bị gộp nhầm")
        self.assertEqual(sorted(v["row"]["nguon_xa"] for v in lake.values()), ["Xã A", "Xã B"])
        cl.rows = []         # xã A hết dữ liệu: chỉ dòng của xã A bị bỏ
        engine.sync_table(cl, st, None, "_ns", "thu_ns__xa_a", "d", table(0, 99), "check", ("thu_ns", "Xã A"))
        self.assertEqual([v["row"]["nguon_xa"] for v in LAKE[lakeio.table_name("thu_ns", "tbl_a")].values()], ["Xã B"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
