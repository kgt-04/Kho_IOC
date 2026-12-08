"""Cây phân vùng: 1 call POST (đọc) trả toàn bộ nhóm + CSDL."""
import json
import logging

import config

log = logging.getLogger("tree")


def crawl_tree(client, store, use_cache=False):
    """Lưu node vào SQLite, trả về list dict CSDL (type == DATABASE).
    use_cache: dùng data/raw/tree.json đã lưu (nhanh) thay vì gọi lại API ~6MB."""
    cache = config.RAW_DIR / "tree.json"
    cached = use_cache and cache.exists()
    if cached:
        data = json.loads(cache.read_text(encoding="utf-8"))
        log.info("tree: dùng cache %s", cache)
    else:
        data = client.call("tree", body={})
        store.save_raw("tree.json", data)
    dbs = []

    def walk(nodes, parent_id=None):
        for n in nodes:
            if not cached:  # cache: nodes đã có trong SQLite, khỏi ghi lại 12k dòng
                store.upsert_node(n["id"], parent_id, n.get("displayName") or n.get("name"),
                              n["type"], {k: v for k, v in n.items() if k != "children"})
            if n["type"] == "DATABASE":
                dbs.append(n)
            walk(n.get("children") or [], n["id"])

    walk(data)
    log.info("tree: %d CSDL, %d nhóm", len(dbs),
             store.db.execute("SELECT COUNT(*) FROM nodes WHERE kind!='DATABASE'").fetchone()[0])
    return dbs
