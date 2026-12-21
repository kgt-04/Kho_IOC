#!/usr/bin/env python3
"""python -m analytics_sync.run [--mode auto|check|verify]   (chạy trong /opt/loader). In dòng cuối "KQ {json}".
Mã thoát: 0 ổn, 3 token hết hạn (cần người dán token mới), 1 lỗi khác."""
import argparse
import json
import sys

from . import engine

ap = argparse.ArgumentParser()
ap.add_argument("--mode", choices=["auto", "check", "verify", "export"], default="auto")
res = engine.run(ap.parse_args().mode)
print("KQ " + json.dumps(res, ensure_ascii=False))
sys.exit({"ok": 0, "token_expired": 3}.get(res["status"], 1))
