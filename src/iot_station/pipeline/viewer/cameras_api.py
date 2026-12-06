"""API camera: danh sách (static/cameras.json) + trạng thái lấy từ API MediaMTX. KHÔNG trả URL nguồn/đăng nhập.

Trạng thái: online (đang có luồng) | idle (sẵn sàng, sourceOnDemand chưa kéo vì chưa ai xem)
            | offline (kiểm tra chủ động ?probe=1 không lên được) | pending (chưa có IP).
"""
import json
import os
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from fastapi import APIRouter

MTX_API = os.environ.get("MEDIAMTX_API_URL", "http://mediamtx:9997")
MTX_HLS = os.environ.get("MEDIAMTX_HLS_URL", "http://mediamtx:8888")
CACHE_SEC = 5
PROBE_CACHE_SEC = 30
CAM_FILE = Path(__file__).parent / "static" / "cameras.json"

router = APIRouter()
_cache = {"t": 0.0, "paths": {}}
_probe = {"t": 0.0, "res": {}}


def _get(url: str, timeout: float):
    with urllib.request.urlopen(url, timeout=timeout) as r:
        return r.status, r.read()


def _mtx_paths():
    """Map tên path -> thông tin MediaMTX (cache vài giây). Lỗi API -> None."""
    if time.time() - _cache["t"] < CACHE_SEC:
        return _cache["paths"]
    try:
        _, body = _get(f"{MTX_API}/v3/paths/list?itemsPerPage=200", 3)
        _cache["paths"] = {p["name"]: p for p in json.loads(body).get("items", [])}
    except Exception:
        _cache["paths"] = None
    _cache["t"] = time.time()
    return _cache["paths"]


def _probe_one(path: str) -> bool:
    """Xin playlist HLS: kích hoạt kéo nguồn on-demand; 200 = camera lên được."""
    try:
        status, _ = _get(f"{MTX_HLS}/{path}/index.m3u8", 20)
        return status == 200
    except Exception:
        return False


def _run_probe(paths):
    if time.time() - _probe["t"] >= PROBE_CACHE_SEC:
        with ThreadPoolExecutor(max_workers=6) as ex:
            _probe["res"] = dict(zip(paths, ex.map(_probe_one, paths)))
        _probe["t"] = time.time()
        _cache["t"] = 0.0  # đọc lại trạng thái sau khi kéo nguồn
    return _probe["res"]


def _video(info):
    for t in info.get("tracks2") or []:
        pr = t.get("codecProps") or {}
        if "width" in pr:
            return {"codec": t["codec"], "width": pr["width"], "height": pr["height"]}
    return None


@router.get("/api/cameras")
def cameras(probe: bool = False):
    cams = json.loads(CAM_FILE.read_text(encoding="utf-8"))
    probed = _run_probe([c["path"] for c in cams if not c.get("pending")]) if probe else {}
    paths = _mtx_paths()
    out = []
    for c in cams:
        item = {"path": c["path"], "name": c["name"], "site": c["site"]}
        info = (paths or {}).get(c["path"])
        if c.get("pending"):
            item.update(status="pending", note=c["pending"])
        elif paths is None:
            item.update(status="unknown", note="không gọi được MediaMTX")
        elif info is None:
            item.update(status="offline", note="chưa khai báo path")
        elif info.get("ready"):
            item.update(status="online", video=_video(info), tracks=info.get("tracks"))
        elif probed.get(c["path"]) is False:
            item.update(status="offline", note="không kéo được luồng")
        else:
            item["status"] = "idle"
        out.append(item)
    return {"mediamtx_ok": paths is not None, "cameras": out}
