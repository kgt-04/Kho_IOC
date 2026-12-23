#!/usr/bin/env python3
"""Test offline mẫu cột cá nhân của giam_sat_san_pham.py: bắt đúng cột nhạy cảm, không báo nhầm cột nghiệp vụ.
Chạy: python scripts/tests/test-giam-sat-san-pham.py   (không cần Trino/Docker)."""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / "src" / "data_loader"))
import giam_sat_san_pham as g  # noqa: E402

PHAI_BAT = ["email", "dien_thoai", "ho_va_ten", "ho_ten", "cccd", "so_dien_thoai_chu_co_so", "ten_chu_co_so_nguoi_dai_dien",
            "ten_chu", "so_nha", "fax", "mat_khau", "passwordhash", "nguoi_dai_dien", "giam_doc", "so_cmnd"]
KHONG_BAT = ["ten_chuc_danh", "ten_chuc_vu", "so_nhap", "ma_xa", "ten_xa", "gia_tri", "so_luong", "thoi_diem_do_vn", "ten_cong_trinh",
             "ten_don_vi", "tong_so_hop_dong", "ky_hieu"]

loi = [c for c in PHAI_BAT if not g.SENSITIVE.search(c)] + [f"báo nhầm: {c}" for c in KHONG_BAT if g.SENSITIVE.search(c)]
for c in loi:
    print("LỖI:", c)
print(f"{len(PHAI_BAT)} cột nhạy cảm, {len(KHONG_BAT)} cột nghiệp vụ -> {'ĐẠT' if not loi else 'KHÔNG ĐẠT'}")
sys.exit(1 if loi else 0)
