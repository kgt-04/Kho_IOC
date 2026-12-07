#!/usr/bin/env python3
"""Cho mỗi bảng lakehouse có model dbt biết DAG nào sinh ra nó (KHÔNG dùng lineage để nối DAG với bảng: hình quạt).

Ba thứ, idempotent: (1) tag `DAG.<tên dag>` (classification DAG) để lọc ở Explore; (2) custom property `sinh_boi_dag`, `lich_chay`,
`tac_vu` trên bảng; (3) dòng đầu mô tả bảng, trong khối `[//]: # (auto:begin dag)` ... `[//]: # (auto:end dag)` (OM xóa chú thích
HTML nên dùng dạng markdown); chữ người dùng sửa tay ngoài khối được giữ. Chỉ ĐỌC Airflow.

  set -a; . ./.env; set +a; python3 scripts/tools/om-tag-table-dag.py      (chạy sau om-enrich-catalog.py)
"""
import importlib
import re
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
af = importlib.import_module("om-sync-airflow")  # af.login(), af.af(): chỉ đọc Airflow
facts = importlib.import_module("om-pipeline-facts")

ICE, OM_UI = "ioc-trino.iceberg", "http://127.0.0.1:8585"
BEGIN, END = "[//]: # (auto:begin dag)", "[//]: # (auto:end dag)"
PROPS = {"sinh_boi_dag": "DAG Airflow sinh ra bảng này", "lich_chay": "Lịch chạy của DAG (diễn giải)", "tac_vu": "Tên task trong DAG dựng bảng này"}


def ensure_schema():
    om.call("PUT", "/classifications", {"name": "DAG", "mutuallyExclusive": True,
            "description": "DAG Airflow sinh ra bảng. Lọc ở Explore theo tag DAG.<tên dag> để xem mọi bảng của một DAG."})
    ttype = om.call("GET", "/metadata/types/name/table?fields=customProperties")
    have = {p["name"] for p in ttype.get("customProperties") or []}
    string = om.call("GET", "/metadata/types/name/string")
    for name, text in PROPS.items():
        if name not in have:
            om.call("PUT", f"/metadata/types/{ttype['id']}", {"name": name, "description": text,
                    "propertyType": {"id": string["id"], "type": "type"}})


def task_of(dag_id, node, task_ids):
    n = node["name"]
    for cand in (f"raw.{n}_run", f"core.{n}.run", f"core.{n}.seed", f"dq.{n}_run", f"dq.{n}.run"):
        if cand in task_ids:
            return cand
    return "ghi_va_kiem_tra" if dag_id.startswith("mart_") else "(chưa rõ)"


def block(dag_id, sched, task):
    return f"{BEGIN}\n**Sinh bởi:** [{dag_id}]({OM_UI}/pipeline/ioc-airflow.{dag_id}) · {sched} · tác vụ `{task}`\n{END}"


def merge(old, new_block):
    old = old or ""
    if BEGIN in old and END in old:
        head, rest = old.split(BEGIN, 1)
        return head + new_block + rest.split(END, 1)[1]
    return new_block + ("\n\n" + old if old.strip() else "")


def main():
    af.login()
    ensure_schema()
    tables = {t["fullyQualifiedName"]: t for t in om.listing(f"/tables?database={ICE}&fields=tags,extension")}
    done = changed = 0
    missing = []
    for dag_id, members in facts.GROUPS.items():
        details = af.af(f"/api/v2/dags/{dag_id}/details")
        task_ids = {t["task_id"] for t in af.af(f"/api/v2/dags/{dag_id}/tasks")["tasks"]}
        sched = facts.schedule_text(details).replace("`", "")
        tag = f"DAG.{dag_id}"
        om.call("PUT", "/tags", {"classification": "DAG", "name": dag_id, "description": f"Bảng do DAG `{dag_id}` sinh ra. {sched}."})
        for node in members:
            table = tables.get(f"{ICE}.{node['schema']}.{node['alias']}")
            if not table:
                missing.append(node["name"])
                continue
            task = task_of(dag_id, node, task_ids)
            tags = [t for t in table.get("tags") or [] if not t["tagFQN"].startswith("DAG.")]
            tags.append({"tagFQN": tag, "source": "Classification", "labelType": "Manual", "state": "Confirmed"})
            ext = {**(table.get("extension") or {}), "sinh_boi_dag": dag_id, "lich_chay": sched, "tac_vu": task}
            desc = merge(table.get("description"), block(dag_id, sched, task))
            ops = []
            if sorted(t["tagFQN"] for t in tags) != sorted(t["tagFQN"] for t in table.get("tags") or []):
                ops.append({"op": "add", "path": "/tags", "value": tags})
            if ext != (table.get("extension") or {}):
                ops.append({"op": "add", "path": "/extension", "value": ext})
            if desc != (table.get("description") or ""):
                ops.append({"op": "add", "path": "/description", "value": desc})
            done += 1
            if ops:
                om.call("PATCH", f"/tables/{table['id']}", ops, "application/json-patch+json")
                changed += 1
    print(f"Bảng có DAG: {done} (đã cập nhật {changed}); model chưa có bảng trong OM: {len(missing)} {missing[:5]}")


if __name__ == "__main__":
    main()
