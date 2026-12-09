#!/usr/bin/env python3
"""Quét NHẸ toàn bộ CSDL trên trang (CHỈ ĐỌC): mỗi CSDL 1 lần gọi tables/summary -> số bảng, số dòng. Không tải dữ liệu.

  python scan.py [--limit N]            ghi data/crawl/scan.jsonl (chạy lại thì bỏ qua CSDL đã quét)
  python scan.py --report               thống kê từ scan.jsonl
Tốc độ theo DELAY_SEC/CONCURRENCY trong .env (mặc định ~3 lần gọi/giây).
"""
import json
import sys
from concurrent.futures import ThreadPoolExecutor

import config
from client import ApiClient, AuthError

OUT = config.DATA_DIR / "scan.jsonl"


def databases():
    tree = json.loads((config.RAW_DIR / "tree.json").read_text(encoding="utf-8"))
    out, stack = [], list(tree)
    while stack:
        n = stack.pop()
        stack.extend(n.get("children") or [])
        if n["type"] == "DATABASE":
            out.append(n)
    return out


def report():
    rows = [json.loads(x) for x in OUT.read_text(encoding="utf-8").splitlines()]
    ok = [r for r in rows if "records" in r]
    nonempty = [r for r in ok if r["records"] > 0]
    print(f"đã quét {len(rows)} CSDL ({len(ok)} đọc được, {len(rows) - len(ok)} lỗi)")
    print(f"  có dữ liệu (>0 dòng): {len(nonempty)} ({100 * len(nonempty) / max(len(ok), 1):.1f}%)")
    print(f"  0 bảng             : {sum(r['tables'] == 0 for r in ok)}")
    print(f"  có bảng nhưng 0 dòng: {sum(r['tables'] > 0 and r['records'] == 0 for r in ok)}")
    print(f"  tổng dòng: {sum(r['records'] for r in ok):,}")
    for lo, hi in ((1, 100), (100, 1000), (1000, 10000), (10000, 100000), (100000, 10**12)):
        print(f"  {lo:>7}..{hi if hi < 10**12 else '∞':>7} dòng: {sum(lo <= r['records'] < hi for r in nonempty)}")
    print("  10 CSDL nhiều dòng nhất:")
    for r in sorted(nonempty, key=lambda r: -r["records"])[:10]:
        print(f"    {r['records']:>10,}  {r['tables']:>3} bảng  {r['name'][:70]}")


def main():
    if "--report" in sys.argv:
        return report()
    limit = int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else None
    done = {json.loads(x)["id"] for x in OUT.read_text(encoding="utf-8").splitlines()} if OUT.exists() else set()
    todo = [d for d in databases() if d["id"] not in done][:limit]
    print(f"cần quét {len(todo)} CSDL (đã có {len(done)})", flush=True)
    client, out = ApiClient(), OUT.open("a", encoding="utf-8")

    def scan(d):
        try:
            s = client.call("db_summary", {"db_id": d["id"]})
            rec = {"id": d["id"], "name": d.get("displayName"), "tables": s.get("totalTables") or 0, "records": s.get("totalRecords") or 0}
        except AuthError:
            raise
        except Exception as e:  # noqa: BLE001 - ghi lỗi, quét tiếp
            rec = {"id": d["id"], "name": d.get("displayName"), "error": str(e)[:120]}
        out.write(json.dumps(rec, ensure_ascii=False) + "\n")
        out.flush()

    try:
        with ThreadPoolExecutor(config.CONCURRENCY) as pool:
            for i, _ in enumerate(pool.map(scan, todo), 1):
                if i % 500 == 0:
                    print(f"  {i}/{len(todo)}", flush=True)
    except AuthError:
        print("401: token hết hạn, cập nhật .env rồi chạy lại (tiếp tục từ chỗ dừng)")
        return 1
    report()


if __name__ == "__main__":
    sys.exit(main() or 0)
