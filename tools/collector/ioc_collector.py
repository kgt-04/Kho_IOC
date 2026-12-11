#!/usr/bin/env python3
"""Công cụ thu thập file IOC: không tham số -> giao diện; --once -> quét và gửi một lượt rồi thoát.

  ioc_collector.py --once --url http://localhost:8090 --folder <thư mục>   (mã lấy từ biến IOC_TOKEN hoặc cấu hình)
Mã thoát của --once: 0 = mọi thứ được nhận, 1 = có file bị từ chối / thiếu bộ, 2 = lỗi cấu hình / kết nối / mã.
"""
import argparse
import os
import sys

import collector_core as core


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--once", action="store_true")
    ap.add_argument("--check", action="store_true", help="chỉ kiểm tra kết nối")
    ap.add_argument("--url")
    ap.add_argument("--folder")
    ap.add_argument("--ca", help="file ca.crt khi cổng HTTPS dùng chứng chỉ riêng")
    ap.add_argument("--config", default=os.path.join(core.config_dir(), "config.json"))
    a = ap.parse_args()
    state_path = os.path.join(os.path.dirname(os.path.abspath(a.config)), "state.json")
    if not (a.once or a.check):
        import collector_gui  # chỉ nạp tkinter khi cần giao diện
        collector_gui.main(a.config, state_path)
        return 0
    cfg = core.read_json(a.config)
    for key, value in (("url", a.url), ("folder", a.folder), ("ca", a.ca), ("token", os.environ.get("IOC_TOKEN"))):
        if value:
            cfg[key] = value
    needed = ("url", "token") if a.check else ("url", "token", "folder")
    if any(not cfg.get(k) for k in needed):
        print("Thiếu cấu hình: " + ", ".join(k for k in needed if not cfg.get(k)))
        return 2
    try:
        if a.check:
            me = core.check(cfg)
            print(f"Kết nối tốt: nguồn {me['source']} ({me['unit']}); bộ cần: {', '.join(me['required'])}; "
                  f"đang chờ: {', '.join(me['staged']) or 'không'}")
            return 0
        results = core.sync(cfg, state_path)
    except (core.GatewayError, OSError) as e:
        print(f"LỖI: {e}")
        return 2
    for name, status, reason in results:
        print(f"{status:<12} {name:<20} {reason}")
    if not results:
        print("Không có file mới.")
    done = any(s == "complete" for _, s, _ in results)
    bad = any(s in ("rejected", "quarantined", "thiếu bộ") or (s == "staged" and not done) for _, s, _ in results)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
