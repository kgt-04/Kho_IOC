#!/usr/bin/env python3
"""Test đơn vị cho thống kê của cổng quản trị gateway (src/ingest_api/admin_stats.py), không cần chạy dịch vụ.
Phần phân tích cấu hình chạy trên file cấu hình THẬT của gateway (infra/gateway); phần nhật ký dùng dòng đúng định dạng gw_json.

  python3 scripts/tests/test-quan-tri-gateway-don-vi.py
"""
import json
import os
import sys
import tempfile
import unittest
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src" / "ingest_api"))
import admin_stats as st  # noqa: E402

GW = ROOT / "infra" / "gateway"
NOW = datetime(2026, 12, 21, 8, 0, tzinfo=timezone.utc)


def http(path, status=200, client="10.0.0.1", duration=0.01, minutes_ago=5, type_="http"):
    t = (NOW - timedelta(minutes=minutes_ago)).strftime("%Y-%m-%dT%H:%M:%S+00:00")
    return {"time": t, "type": type_, "path": path, "status": status, "client": client, "duration": duration}


class PhanTichCauHinhThat(unittest.TestCase):
    def setUp(self):
        read = lambda p: (GW / p).read_text(encoding="utf-8")
        self.d = st.parse_limits(read("nginx.conf"), read("public-routes.conf"), read("snippets/server-common.conf"))
        self.route = {r["duong_dan"]: r for r in self.d["route"]}

    def test_vung_han_muc(self):
        self.assertEqual(self.d["vung"]["token_ingest"]["toc_do"], "5r/s")
        self.assertEqual(self.d["vung"]["ip_ingest"]["khoa"], "$binary_remote_addr")

    def test_route_ingest(self):
        r = self.route["/ingest/"]
        self.assertEqual([h["vung"] for h in r["han_muc"]], ["ip_ingest", "token_ingest"])
        self.assertEqual(r["body_toi_da"], "25m")
        self.assertEqual(r["dich"], "ingest-api:8000")
        self.assertFalse(r["mat_khau"])        # /ingest/ dùng mã đơn vị, không dùng mật khẩu cổng

    def test_quan_tri_luon_hoi_mat_khau(self):
        r = self.route["/quan-tri/"]
        self.assertTrue(r["mat_khau"])
        self.assertEqual(r["phuong_thuc"], "GET|HEAD|POST")

    def test_video_co_mat_khau_va_chi_doc(self):
        r = self.route["/video/"]
        self.assertTrue(r["mat_khau"])
        self.assertNotIn("POST", r["phuong_thuc"])

    def test_ket_noi_toi_da_moi_ip(self):
        self.assertEqual(self.d["ket_noi_toi_da_moi_ip"], 40)


class ThongKeNhatKy(unittest.TestCase):
    def test_gom_theo_route_va_ma(self):
        rows = [http("/ingest/v1/files", 201), http("/ingest/v1/me", 403), http("/ingest/v1/me", 429), http("/video/kt1/index.m3u8"),
                http("/quan-tri/api/tong-quan"), http("/health"), http("/x", type_="tcp"), http("/ingest/v1/me", minutes_ago=3000)]
        s = st.gateway_stats(rows, NOW - timedelta(hours=24))
        self.assertEqual(s["tong"], 5)                       # bỏ /health, dòng tcp và dòng quá cũ
        self.assertEqual(s["theo_route"], {"ingest": 3, "video": 1, "quan-tri": 1})
        self.assertEqual((s["bi_han_muc_429"], s["bi_tu_choi_401_403"], s["loi_5xx"]), (1, 1, 0))

    def test_do_tre_phan_vi(self):
        rows = [http("/ingest/a", duration=d / 1000) for d in range(1, 101)]
        s = st.gateway_stats(rows, NOW - timedelta(hours=1))
        self.assertEqual(s["do_tre_p50_ms"], 50)
        self.assertEqual(s["do_tre_p95_ms"], 95)

    def test_dong_hong_khong_lam_sap(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "access-2026-12-21.jsonl")
            Path(p).write_text(json.dumps(http("/ingest/a")) + "\nkhong phai json\n{bi cat", encoding="utf-8")
            self.assertEqual(len(st.tail_jsonl(p)), 1)

    def test_don_vi_theo_ma(self):
        t = lambda m: (NOW - timedelta(minutes=m)).isoformat()
        rows = [{"time": t(5), "token_id": "aa", "status": "complete", "file": "a.csv"}, {"time": t(2), "token_id": "aa", "status": "denied"},
                {"time": t(9), "token_id": "aa", "status": "token_created"}, {"time": t(1), "token_id": None, "status": "denied"},
                {"time": t(4000), "token_id": "bb", "status": "complete"}]
        s = st.unit_stats(rows, NOW - timedelta(days=1))
        self.assertEqual(list(s), ["aa"])
        self.assertEqual((s["aa"]["tong"], s["aa"]["trang_thai"]), (2, {"complete": 1, "denied": 1}))


class DonNhatKyCu(unittest.TestCase):
    def test_chi_xoa_file_qua_han(self):
        with tempfile.TemporaryDirectory() as d:
            for n in ("access-2026-12-01.jsonl", "access-2026-12-20.jsonl", "access-2026-12-21.jsonl", "ghi-chu.txt"):
                Path(d, n).write_text("{}", encoding="utf-8")
            self.assertEqual(st.prune_logs(d, 14, date(2026, 12, 21)), 1)
            self.assertEqual(sorted(os.listdir(d)), ["access-2026-12-20.jsonl", "access-2026-12-21.jsonl", "ghi-chu.txt"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
