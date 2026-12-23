"""Đồng bộ tăng dần dữ liệu từ analytics.laocai.gov.vn theo danh sách theo dõi (watchlist.json). Chỉ ĐỌC trang.

Mỗi lần chạy, với mỗi CSDL theo dõi:
  1. 1 lời gọi lấy danh sách bảng -> dấu vân tay mỗi bảng (số dòng, dung lượng, phiên bản cấu trúc).
     (KHÔNG dùng lastDataUpdatedAt: trang chạy job làm mới hàng loạt nên mốc này đổi hằng ngày dù dữ liệu không đổi.)
  2. Dấu vân tay không đổi -> không tải gì, chỉ ghi sự kiện `unchanged`.
  3. Đổi (hoặc chế độ verify mỗi ngày) -> tải bảng, băm từng dòng, so với lần trước: chỉ CHÈN dòng mới, ĐÁNH DẤU dòng mất.
Mọi quyết định đều có sự kiện trong state.py (hiện ở trang quản trị).
"""
import hashlib
import json
import re
import time
from pathlib import Path

from . import api, export, lakeio, state

WATCHLIST = json.loads((Path(__file__).with_name("watchlist.json")).read_text(encoding="utf-8"))
# CSDL nhân theo xã/phường có tên "<tên gốc> - Phường|Xã|Thị trấn|Đặc khu <tên>"
XA = re.compile(r"^\s*[-–]\s*((?:Phường|Xã|Thị trấn|Đặc khu)\s+.+?)\s*$", re.I)


def expand(client, spec) -> list:
    """Danh sách (alias, tên CSDL, merge) của một nhóm. `databases` khớp theo tên đầy đủ (merge=None, bảng riêng cho từng CSDL).
    `database_prefixes` {khóa: tên gốc} khớp CSDL cấp tỉnh và mọi bản theo xã/phường; các bản này GỘP vào chung một bảng lakehouse theo loại bảng
    (raw.ext_sync__<khóa>__<bảng>) với thêm cột nguon_xa, thay vì mỗi xã một bảng (hàng nghìn bảng Iceberg nhỏ)."""
    out = [(alias, title, None) for alias, title in spec.get("databases", {}).items()]
    prefixes = spec.get("database_prefixes", {})
    if prefixes:
        dbs = find_databases(client)
        for key, base in prefixes.items():
            for title in sorted(dbs):
                if title == base:
                    # Bản cấp tỉnh chỉ là tổng hợp của các xã nhưng lớn gấp nhiều lần (thu ngân sách tỉnh 1,3 triệu dòng, có bảng quá MAX_ROWS): mặc định bỏ
                    if spec.get("include_toan_tinh", False):
                        out.append((f"{key}__toan_tinh", title, (key, "Toàn tỉnh")))
                elif title.startswith(base):
                    m = XA.match(title[len(base):])
                    if m:
                        out.append((f"{key}__{lakeio.slug(m.group(1))[:40]}", title, (key, m.group(1))))
    return out


def publish_export(group, *args):
    """Bản xuất cho API /data/v1: nhóm đặt "export": {"enabled": false} (chỉ dùng nội bộ cho dashboard) thì không xuất."""
    cfg = WATCHLIST[group].get("export", {})
    if not cfg.get("enabled", True):
        return 0
    return export.publish(group, *args, extra_exclude=cfg.get("exclude_columns"))
TREE_CACHE = state.DIR / "tree-cache.json"
WATCH_IDS = state.DIR / "watch-ids.json"
MAX_ROWS = 200_000


def find_databases(client, force=False) -> dict:
    """{tên hiển thị: id} của mọi CSDL; cây ~6 MB nên chỉ lấy lại sau 24 giờ hoặc khi cần."""
    try:
        cache = json.loads(TREE_CACHE.read_text(encoding="utf-8"))
        if not force and time.time() - cache["at"] < 86400:
            return cache["dbs"]
    except (OSError, ValueError, KeyError):
        pass
    dbs, stack = {}, list(client.call("tree"))
    while stack:
        n = stack.pop()
        stack.extend(n.get("children") or [])
        if n.get("type") == "DATABASE":
            dbs.setdefault(n.get("displayName"), []).append(n["id"])
    TREE_CACHE.write_text(json.dumps({"at": time.time(), "dbs": dbs}, ensure_ascii=False), encoding="utf-8")
    return dbs


def row_hashes(rows) -> list:
    """Băm ổn định từng dòng; dòng giống hệt nhau được đánh số thứ tự để không bị gộp."""
    seen, out = {}, []
    for r in rows:
        base = hashlib.sha256(json.dumps(r, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode()).hexdigest()
        seen[base] = seen.get(base, 0) + 1
        out.append(base if seen[base] == 1 else hashlib.sha256(f"{base}#{seen[base]}".encode()).hexdigest())
    return out


def fingerprint(t: dict) -> dict:
    return {"rows": t.get("totalRecords"), "size": t.get("tableSizeBytes"), "sv": (t.get("history") or {}).get("structureVersion")}


def drop_rows(cur, group, lake_name, hashes):
    """Dòng đã mất/bị sửa ở nguồn. Nhóm có "keep_deleted": false (chỉ giữ bản mới nhất) thì xóa hẳn khỏi lakehouse;
    ngược lại (mặc định, như cũ) chỉ đánh dấu _deleted_at để còn dấu vết."""
    if WATCHLIST[group].get("keep_deleted", True):
        lakeio.mark_deleted(cur, lake_name, hashes)
    else:
        lakeio.purge(cur, lake_name, hashes)


def sync_table(client, st, cur, group, alias, db_id, t, mode, merge=None) -> bool:
    """Trả True nếu dữ liệu bảng thật sự đổi. merge = (khóa bảng gộp, tên xã) khi nhiều CSDL cùng ghi vào một bảng lakehouse."""
    name, fp = t["tableName"], fingerprint(t)
    prev = st.table(alias, name)
    lake_key = merge[0] if merge else alias
    if mode == "export":       # dựng lại bản xuất từ trang (không đụng lakehouse/state): dùng khi mới bật API hoặc mất thư mục export
        if not WATCHLIST[group].get("export", {}).get("enabled", True):
            return False       # nhóm không có API: không tải lại hàng trăm nghìn dòng vô ích
        rows = list(client.paged("table_rows", {"db_id": db_id, "table": name}, {"dateRange": {"startTime": 0, "endTime": 0}})) if fp["rows"] else []
        hashes = row_hashes(rows)
        v = publish_export(group, alias, name, st.lake_name(alias, name, lakeio.table_name(lake_key, name)), rows, hashes, set(hashes), [], WATCHLIST[group].get("export", {}).get("exclude_contact", True))
        st.log("export", f"xuất lại toàn bộ {len(rows)} dòng, bản xuất v{v}", alias, name)
        return False
    fp_text = json.dumps(fp, sort_keys=True)
    if prev and prev["fingerprint"] == fp_text and mode != "verify":
        n = prev["unchanged_checks"] + 1
        st.touch(alias, name, unchanged_checks=None)
        st.log("unchanged", f"không đổi (lần kiểm thứ {n} liên tiếp; {fp['rows']} dòng, {fp['size']} byte)", alias, name, **fp)
        return False
    if not fp["rows"]:
        was_empty = not (prev and prev["rows"])
        st.touch(alias, name, fingerprint=fp_text, rows=0, unchanged_checks=None if prev and was_empty else 0)
        lake_name = st.lake_name(alias, name, lakeio.table_name(lake_key, name))
        gone = sorted(st.hashes(alias, name))
        v = publish_export(group, alias, name, lake_name, [], [], set(), gone, True) if (not prev or not was_empty) else None
        if gone:    # bảng nguồn thành rỗng: lakehouse và state phải phản ánh đúng (trước đây dòng cũ vẫn "còn sống")
            if lakeio.exists(cur, lake_name):
                drop_rows(cur, group, lake_name, gone)
            st.apply_hashes(alias, name, [], gone)
        st.log("baseline" if not prev else "unchanged" if was_empty else "changed", ("bảng rỗng (0 dòng)" if was_empty else "bảng trở thành rỗng (mọi dòng bị bỏ)") + (f"; bản xuất v{v}" if v else ""), alias, name, **fp)
        return bool(prev and not was_empty)
    rows = list(client.paged("table_rows", {"db_id": db_id, "table": name}, {"dateRange": {"startTime": 0, "endTime": 0}}))
    if len(rows) > MAX_ROWS:
        raise api.ApiError(f"bảng {name} quá {MAX_ROWS} dòng, không đồng bộ tăng dần được")
    if merge:   # cột nguồn nằm TRONG nội dung dòng để băm dòng của hai xã giống hệt nhau không trùng nhau trong bảng gộp
        rows = [{**r, "nguon_xa": merge[1]} for r in rows]
    hashes = row_hashes(rows)
    new_set, old_set = set(hashes), st.hashes(alias, name)
    lake_name = st.lake_name(alias, name, lakeio.table_name(lake_key, name))
    if not old_set and lakeio.exists(cur, lake_name):       # máy mới/mất state: dựng lại từ chính bảng trong lakehouse
        old_set = lakeio.live_hashes(cur, lake_name, merge[1] if merge else None)
    added = [(r, h) for r, h in zip(rows, hashes) if h not in old_set]
    removed = sorted(old_set - new_set)
    content = hashlib.sha256("".join(sorted(hashes)).encode()).hexdigest()
    if not added and not removed:
        st.touch(alias, name, fingerprint=fp_text, content_hash=content, rows=len(rows), last_fetched=int(time.time()), unchanged_checks=None)
        kind = "unchanged" if prev and prev["fingerprint"] == fp_text else "content_same"
        msg = ("đã tải kiểm tra, nội dung không đổi" if kind == "unchanged" else "dấu vân tay đổi nhưng nội dung từng dòng không đổi") + f" ({len(rows)} dòng)"
        st.log(kind, msg, alias, name, verified=True, **fp)
        return False
    cols = lakeio.safe_columns(lakeio.columns(rows))     # raw không chứa cột cá nhân (email, điện thoại, họ tên, CCCD, ...)
    lakeio.ensure(cur, lake_name, cols)
    have = lakeio.existing(cur, lake_name, [h for _, h in added]) if prev else set()   # lần trước ghi dở (chưa kịp cập nhật state): bỏ dòng đã có
    fresh = [(r, h) for r, h in added if h not in have]
    if fresh:
        lakeio.insert(cur, lake_name, cols, [r for r, _ in fresh], [h for _, h in fresh])
    if removed:
        drop_rows(cur, group, lake_name, removed)
    st.apply_hashes(alias, name, [h for _, h in added], removed)
    first = prev is None
    version = publish_export(group, alias, name, lake_name, rows, hashes, {h for _, h in added}, removed, WATCHLIST[group].get("export", {}).get("exclude_contact", True))
    st.touch(alias, name, fingerprint=fp_text, content_hash=content, rows=len(rows), last_fetched=int(time.time()), last_changed=int(time.time()), unchanged_checks=0,
             changes=(prev["changes"] if prev else 0) + (0 if first else 1))
    msg = f"lần đầu: nạp {len(added)} dòng" if first else f"đổi: +{len(added)} dòng mới, -{len(removed)} dòng bị bỏ/sửa (tổng {len(rows)})"
    st.log("baseline" if first else "changed", msg + f"; bản xuất v{version}", alias, name, added=len(added), removed=len(removed), rows_after=len(rows), version=version, **fp)
    return not first


def sync_db(client, st, cur, group, alias, title, mode, merge=None) -> int:
    dbs = find_databases(client)
    ids = dbs.get(title) or []
    if not ids:
        dbs = find_databases(client, force=True)
        ids = dbs.get(title) or []
    if len(ids) != 1:
        st.log("db_missing", f'không thấy CSDL "{title}" trên trang' if not ids else f'có {len(ids)} CSDL trùng tên "{title}", bỏ qua', alias)
        return 0
    db_id = ids[0]
    known = json.loads(WATCH_IDS.read_text(encoding="utf-8")) if WATCH_IDS.exists() else {}
    if known.get(alias) != db_id:
        st.log("db_resolved", f'CSDL "{title}" -> id {db_id[:8]}' + (f" (trước đó {known[alias][:8]}: bị tạo lại)" if known.get(alias) else ""), alias, id=db_id)
        WATCH_IDS.write_text(json.dumps({**known, alias: db_id}), encoding="utf-8")
    tables = [t for t in client.paged("tables", {"db_id": db_id}, {"keywords": None, "sorts": [], "active": None, "dataType": None}) if t.get("dataType") == "STRUCTURED"]
    before = st.tables(alias)
    names = {t["tableName"] for t in tables}
    for gone in set(before) - names:
        if before[gone]["fingerprint"] != "GONE":
            st.log("table_dropped", f"bảng {gone} không còn trên trang", alias, gone)
            st.touch(alias, gone, fingerprint="GONE")
    for t in tables:
        if before and t["tableName"] not in before:
            st.log("table_new", f"bảng mới xuất hiện: {t['tableName']} ({t.get('totalRecords')} dòng)", alias, t["tableName"])
        if before.get(t["tableName"]) and before[t["tableName"]]["fingerprint"] not in (None, "GONE") and json.loads(before[t["tableName"]]["fingerprint"]).get("sv") not in (None, fingerprint(t)["sv"]):
            st.log("structure_changed", "cấu trúc bảng đổi (phiên bản cấu trúc khác)", alias, t["tableName"])
    changed = 0
    for t in tables:
        try:
            changed += sync_table(client, st, cur, group, alias, db_id, t, mode, merge)
        except api.ApiError as e:     # một bảng lỗi (vd. quá MAX_ROWS) chỉ ghi nhật ký, không làm dừng cả lượt đồng bộ (TokenExpired vẫn dừng)
            st.log("error", f"bỏ qua bảng {t['tableName']}: {str(e)[:150]}", alias, t["tableName"])
    return changed


def run(mode: str = "auto", run_id: str | None = None) -> dict:
    """Chạy một vòng. mode: check | verify | auto (verify vào giờ SYNC_VERIFY_HOUR, mặc định 2h sáng)."""
    import lakehouse_writer as lake
    import os
    mode = ("verify" if time.localtime().tm_hour == int(os.environ.get("SYNC_VERIFY_HOUR", "2")) else "check") if mode == "auto" else mode
    st = state.State(run_id or time.strftime("%Y%m%d-%H%M%S"))
    events_from = st.db.execute("SELECT COALESCE(MAX(id),0) FROM events").fetchone()[0]
    st.run_start(mode)
    st.log("run_start", f"bắt đầu chế độ {mode}")
    checks = changes = 0
    changed_groups, status, note = [], "ok", ""
    cur = lake.connect().cursor()
    try:
        client = api.Client()
        for group, spec in WATCHLIST.items():
            if mode == "export" and not spec.get("export", {}).get("enabled", True):
                continue       # nhóm không có API: không cần dựng lại bản xuất
            entries = expand(client, spec)
            n = sum(sync_db(client, st, cur, group, alias, title, mode, merge) for alias, title, merge in entries)
            checks += len(entries)
            changes += n
            if n:
                changed_groups.append(group)
        note = f"{client.calls} lời gọi trang"
    except api.TokenExpired as e:
        status, note = "token_expired", str(e)
        st.log("token_expired", note)
    except Exception as e:  # noqa: BLE001
        status, note = "error", f"{type(e).__name__}: {str(e)[:200]}"
        st.log("error", note)
    st.log("run_end", f"{status}: {changes} bảng đổi; {note}")
    st.run_end(status, checks, changes, note)
    evs = [dict(r) for r in st.db.execute("SELECT * FROM events WHERE id>? ORDER BY id", (events_from,))]
    try:
        lakeio.log_events(cur, evs)
    except Exception as e:  # noqa: BLE001  nhật ký lên lakehouse lỗi không được làm hỏng đồng bộ
        st.log("error", f"không ghi được gov.analytics_sync_log: {str(e)[:120]}")
    return {"status": status, "mode": mode, "checks": checks, "tables_changed": changes, "changed_groups": changed_groups, "note": note}
