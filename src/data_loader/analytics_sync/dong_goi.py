"""Đóng gói bản xuất (data/export) thành MỘT file zip để gửi tay cho đối tác: mỗi bảng một file CSV (UTF-8 có BOM, mở thẳng bằng Excel), kèm README.

Chạy: python -m analytics_sync.dong_goi        (trong container Airflow: DATA_DIR=/data)
Kết quả (data/giao-doi-tac/):
  du-lieu-ioc-lao-cai-moi-nhat.zip      chỉ MỘT bản, luôn là bản mới nhất, mỗi lần đóng gói ghi đè bản trước: chỉ cần gửi file này
Dữ liệu lấy từ bản xuất đã bỏ cột liên hệ/cá nhân; module này lọc thêm một lần nữa theo watchlist.json để chắc chắn
(kể cả khi bản xuất cũ được tạo trước khi thêm quy tắc lọc).
"""
from __future__ import annotations

import csv
import io
import json
import os
import shutil
import time
import zipfile
from pathlib import Path

from . import export

DATA = Path(os.environ.get("DATA_DIR", "data"))
OUT = DATA / "giao-doi-tac"
KEEP = 5


def _watchlist() -> dict:
    return json.loads((Path(__file__).with_name("watchlist.json")).read_text(encoding="utf-8"))


def _rows(path: Path):
    with path.open(encoding="utf-8") as f:
        for line in f:
            if line.strip():
                yield json.loads(line)


def build() -> dict:
    wl = _watchlist()
    OUT.mkdir(parents=True, exist_ok=True)
    stamp = time.strftime("%Y%m%d-%H%M")
    tmp = OUT / f".dang-dong-goi-{stamp}.zip"
    thong_ke, tong_dong, tong_bang = [], 0, 0
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for gdir in sorted(p for p in (DATA / "export").iterdir() if p.is_dir()):
            g = gdir.name
            spec = wl.get(g, {})
            exp = spec.get("export", {})
            if not exp.get("enabled", True):
                continue
            n_bang = n_dong = 0
            for nd in sorted((gdir / "tables").glob("*.ndjson")):
                rows = list(_rows(nd))
                names = [c for c in (rows[0].keys() if rows else []) if not c.startswith("_")]
                if not names:
                    continue
                keep = export.keep_columns({c: c for c in names}, exp.get("exclude_contact", True), exp.get("exclude_columns"))
                cols = list(keep.values())
                buf = io.StringIO(newline="")
                w = csv.writer(buf, lineterminator="\r\n")
                w.writerow(cols)
                for r in rows:
                    w.writerow(["" if r.get(c) is None else r.get(c) for c in cols])
                z.writestr(f"{g}/{nd.stem}.csv", "\ufeff" + buf.getvalue())
                n_bang += 1
                n_dong += len(rows)
            if n_bang:
                thong_ke.append((g, spec.get("title", g), n_bang, n_dong))
                tong_bang += n_bang
                tong_dong += n_dong
        readme = [
            "DỮ LIỆU ĐỊA BÀN, HẠ TẦNG VÀ CƠ SỞ - TỈNH LÀO CAI",
            f"Thời điểm đóng gói: {time.strftime('%d/%m/%Y %H:%M')}",
            f"Số bộ: {len(thong_ke)}  |  Số bảng: {tong_bang}  |  Tổng số dòng: {tong_dong}",
            "",
            "Mỗi thư mục là một bộ dữ liệu; mỗi bảng là một file .csv (UTF-8, mở bằng Excel được; dòng đầu là tên cột).",
            "Chỉ chứa bản MỚI NHẤT của dữ liệu tại thời điểm đóng gói (không có lịch sử thay đổi).",
            "Đã loại các cột liên hệ và định danh cá nhân (họ tên, CCCD, điện thoại, email, địa chỉ cơ sở kinh doanh...).",
            "",
            "Danh sách bộ dữ liệu:",
        ] + [f"  - {g}/  {title}: {b} bảng, {d} dòng" for g, title, b, d in thong_ke] + [
            "",
            "Nguồn: hệ thống tổng hợp dữ liệu của tỉnh. Dùng nội bộ trong phạm vi được thỏa thuận; không công bố lại.",
        ]
        z.writestr("README.txt", "\ufeff" + "\r\n".join(readme) + "\r\n")
    final = OUT / "du-lieu-ioc-lao-cai-moi-nhat.zip"      # chỉ giữ MỘT bản mới nhất, ghi đè bản cũ (không tích lũy, đỡ đầy đĩa)
    os.replace(tmp, final)
    for old in OUT.glob("du-lieu-ioc-lao-cai-2*.zip"):    # dọn các bản theo ngày giờ của phiên bản trước
        old.unlink()
    return {"file": str(final), "mb": round(final.stat().st_size / 1048576, 1), "bo": len(thong_ke), "bang": tong_bang, "dong": tong_dong}


if __name__ == "__main__":
    print(json.dumps(build(), ensure_ascii=False))
