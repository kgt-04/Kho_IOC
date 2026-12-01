#!/usr/bin/env python3
"""Đo API đối tác: tham số lọc, rate limit (burst nhỏ), tần suất cập nhật dữ liệu.

Dùng: python3 measure-api-update-frequency-and-rate-limit.py [phút_poll=10] [giây_giữa_2_lần=5]
Kết quả: api-output/poll-log.jsonl + tóm tắt in ra màn hình.
"""
import importlib.util
import json
import sys
import time
from datetime import datetime
from pathlib import Path
from statistics import median

HERE = Path(__file__).parent
spec = importlib.util.spec_from_file_location("client", HERE / "call-partner-api.py")
client = importlib.util.module_from_spec(spec)
spec.loader.exec_module(client)  # tái dùng call() + load_env() (DRY)

BASE = "https://iot.ccam.io.vn/v1/open"
CODE = "CENVI-LC-DUSTROID-01"
KEY = client.load_env(HERE / ".env")["X-Partner-Key"]
LOG = HERE / "api-output" / "poll-log.jsonl"


def get(path):
    t0 = time.time()
    r = client.call(BASE + path, KEY)
    r["latency_ms"] = round((time.time() - t0) * 1000)
    return r


def parse(ts):
    return datetime.fromisoformat(ts.replace("Z", "+00:00"))


def probe_filters():
    print("== Tham số lọc / phân trang")
    for q in ["?size=1", "?size=1000", "?province_key=lao_cai", "?province_key=khong_co",
              "?environment_type=AIR", "?status=ACTIVE", "?connection_status=OFFLINE", "?foo=bar"]:
        r = get("/stations" + q)
        try:
            d = json.loads(r["body"])
            print(f"  {q:35} {r.get('status')} total={d.get('total')} items={len(d.get('items', []))} size={d.get('size')}")
        except Exception:
            print(f"  {q:35} {r.get('status')} {r.get('error')} {r.get('body', b'')[:80]!r}")
        time.sleep(0.5)


def probe_rate_limit(n=30):
    print(f"== Burst {n} request liên tiếp (dừng khi gặp 429)")
    lat = []
    for i in range(n):
        r = get(f"/stations/{CODE}")
        lat.append(r["latency_ms"])
        if r.get("status") != 200:
            print(f"  request #{i+1}: status={r.get('status')} {r.get('error')} headers={r.get('headers')}")
            return
    print(f"  {n}/{n} OK, không bị chặn. latency median={median(lat)}ms max={max(lat)}ms")


def poll(minutes, step):
    print(f"== Poll {minutes} phút, mỗi {step}s")
    LOG.parent.mkdir(exist_ok=True)
    changes, last_sig, errors, end = [], None, 0, time.time() + minutes * 60
    with LOG.open("w", encoding="utf-8") as f:
        while time.time() < end:
            r = get(f"/stations/{CODE}")
            now = datetime.now().astimezone().isoformat(timespec="seconds")
            if r.get("status") != 200:
                errors += 1
                f.write(json.dumps({"at": now, "error": r.get("error")}) + "\n")
            else:
                d = json.loads(r["body"])
                sig = (d["latest_measured_at"], d["station"]["last_received_at"])
                vals = {p["code"]: p["value"] for p in d["parameters"]}
                f.write(json.dumps({"at": now, "latency_ms": r["latency_ms"], "measured": sig[0],
                                    "received": sig[1], "values": vals}, ensure_ascii=False) + "\n")
                if sig != last_sig:
                    changes.append((parse(sig[0]), parse(sig[1])))
                    last_sig = sig
            f.flush()
            time.sleep(step)
    ms = [c[0] for c in changes]
    gaps = [(b - a).total_seconds() for a, b in zip(ms, ms[1:])]
    print(f"  số lần dữ liệu đổi: {len(changes)}, lỗi: {errors}")
    if gaps:
        print(f"  khoảng cách measured_at: min={min(gaps):.0f}s median={median(gaps):.0f}s max={max(gaps):.0f}s")
    if changes:
        lag = [(r - m).total_seconds() for m, r in changes]
        print(f"  độ trễ received-measured: median={median(lag):.1f}s max={max(lag):.1f}s")


if __name__ == "__main__":
    minutes = float(sys.argv[1]) if len(sys.argv) > 1 else 10
    step = float(sys.argv[2]) if len(sys.argv) > 2 else 5
    probe_filters()
    probe_rate_limit()
    poll(minutes, step)
