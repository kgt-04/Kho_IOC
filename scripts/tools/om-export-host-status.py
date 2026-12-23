#!/usr/bin/env python3
"""Ghi data/status/may-chu.json cho trang tình trạng hệ thống (http://127.0.0.1:8090/trang-thai/): phần chỉ máy chủ
(host) mới thấy: container đang chạy + RAM (docker), RAM máy, và tóm tắt OpenMetadata (test theo trạng thái, sự cố mở,
chiều chất lượng, chứng nhận). Chỉ ĐỌC. Không in/ghi mật khẩu, token. Chạy:
  set -a; . ./.env; set +a; python3 scripts/tools/om-export-host-status.py
Nên đặt cron 5 phút (xem docs/07-giam-sat-om-superset.md); om-sync-all.sh cũng gọi ở cuối chuỗi.
"""
import importlib
import json
import os
import re
import subprocess
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

sys.dont_write_bytecode = True
OUT = Path(__file__).resolve().parents[2] / "data/status/may-chu.json"
MB = {"B": 1 / 1048576, "KiB": 1 / 1024, "MiB": 1, "GiB": 1024, "kB": 1 / 1024, "MB": 1, "GB": 1024}


def to_mb(text: str) -> float:
    m = re.match(r"([\d.]+)\s*(\w+)", text.strip())
    return round(float(m[1]) * MB.get(m[2], 0), 1) if m else 0.0


def docker_part():
    ps = subprocess.run(["docker", "ps", "-a", "--format", "{{.Names}}|{{.State}}|{{.Status}}"], capture_output=True, text=True, timeout=30)
    stats = subprocess.run(["docker", "stats", "--no-stream", "--format", "{{.Name}}|{{.MemUsage}}"], capture_output=True, text=True, timeout=60)
    pol = subprocess.run(["docker", "ps", "-aq"], capture_output=True, text=True, timeout=30).stdout.split()
    once = {l.split()[0].lstrip("/") for l in subprocess.run(
        ["docker", "inspect", "-f", "{{.Name}} {{.HostConfig.RestartPolicy.Name}}", *pol], capture_output=True, text=True,
        timeout=30).stdout.splitlines() if l.endswith(" no")}   # restart=no: tác vụ chạy một lần (init/policy), thoát là bình thường
    mem = {}
    for line in stats.stdout.splitlines():
        name, usage = line.split("|", 1)
        used, _, limit = usage.partition("/")
        mem[name] = (to_mb(used), to_mb(limit))
    out = []
    for line in ps.stdout.splitlines():
        name, state, status = line.split("|", 2)
        if name.startswith("ioc-"):
            out.append({"ten": name, "trang_thai": state, "chi_tiet": status, "mot_lan": name in once, "ram_mb": mem.get(name, (0, 0))[0],
                        "gioi_han_mb": mem.get(name, (0, 0))[1]})
    return sorted(out, key=lambda c: c["ten"])


def ram_part():
    info = {k: int(v.split()[0]) // 1024 for k, v in (l.split(":") for l in Path("/proc/meminfo").read_text().splitlines())}
    return {"tong_mb": info["MemTotal"], "con_lai_mb": info["MemAvailable"]}


def dia_part():
    """Dung lượng đĩa: ổ C: của Windows (qua /mnt/c) và đĩa ảo WSL (chứa volume Docker, S3, Postgres). Ngưỡng cảnh báo sớm."""
    import shutil
    out = {}
    for ten, duong_dan in (("c_windows", "/mnt/c"), ("wsl_docker", "/")):
        try:
            u = shutil.disk_usage(duong_dan)
        except OSError:
            continue
        out[ten] = {"tong_gb": round(u.total / 2**30, 1), "trong_gb": round(u.free / 2**30, 1), "trong_pct": round(100 * u.free / u.total, 1)}
    canh_bao = [f"{k}: chỉ còn {v['trong_gb']} GB ({v['trong_pct']}%)" for k, v in out.items() if v["trong_pct"] < 15 or v["trong_gb"] < 20]
    return {**out, "canh_bao": canh_bao}


def om_part():
    om = importlib.import_module("om-api-client")
    cases = om.listing("/dataQuality/testCases?fields=testCaseResult,testDefinition")
    defs = {d["name"]: d.get("dataQualityDimension") for d in om.listing("/dataQuality/testDefinitions")}
    status = Counter((c.get("testCaseResult") or {}).get("testCaseStatus", "Chưa chạy") for c in cases)
    bad = sorted({c["entityLink"].split("::")[2].split(">")[0] for c in cases
                  if (c.get("testCaseResult") or {}).get("testCaseStatus") not in (None, "Success")})
    inc = om.call("GET", "/dataQuality/testCases/testCaseIncidentStatus?limit=100&latest=true")["data"]
    open_inc = [{"test": (i.get("testCaseReference") or {}).get("name", "?")[:90], "trang_thai": i["testCaseResolutionStatusType"]}
                for i in inc if i["testCaseResolutionStatusType"] != "Resolved"]
    tables = om.listing("/tables?fields=certification&database=ioc-trino.iceberg")
    cert = Counter(((t.get("certification") or {}).get("tagLabel") or {}).get("name") for t in tables if t.get("certification"))
    return {"test": dict(status), "bang_loi": bad, "su_co_mo": open_inc, "so_test": len(cases),
            "chieu": dict(Counter(defs.get(c["testDefinition"]["name"]) or "Chưa gán" for c in cases)), "chung_nhan": dict(cert)}


def main():
    doc = {"tao_luc": datetime.now(timezone.utc).isoformat(), "loi": {}}
    for key, fn in (("container", docker_part), ("ram", ram_part), ("dia", dia_part), ("om", om_part)):
        try:
            doc[key] = fn()
        except (Exception, SystemExit) as e:  # noqa: BLE001 - khối lỗi không chặn khối khác
            doc["loi"][key] = f"{type(e).__name__}: {str(e)[:120]}"
    OUT.parent.mkdir(parents=True, exist_ok=True)
    tmp = OUT.with_suffix(".tmp")
    tmp.write_text(json.dumps(doc, ensure_ascii=False), encoding="utf-8")
    os.replace(tmp, OUT)
    print("Đã ghi", OUT.name, "| container:", len(doc.get("container", [])), "| lỗi:", doc["loi"] or "không")
    for c in doc.get("dia", {}).get("canh_bao", []):
        print("CẢNH BÁO ĐĨA:", c)


if __name__ == "__main__":
    main()
