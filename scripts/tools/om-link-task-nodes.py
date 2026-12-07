#!/usr/bin/env python3
"""Nút tác vụ RIÊNG cho từng bảng lakehouse trên lineage (không nút nào dùng chung): service pipeline `ioc-airflow-tac-vu`,
mỗi model một pipeline `<dag>__<model>`; cạnh dbt đi vào bảng đích được gắn lineageDetails.pipeline = nút của bảng ĐÍCH
(giữ nguyên sqlQuery, lineage cột, source). Không bao giờ nối nút với nhiều bảng khác ngoài các cạnh vào bảng của nó.

  set -a; . ./.env; set +a
  python3 scripts/tools/om-link-task-nodes.py [--layers mart,dwh,silver,raw] [--remove]
--remove: gỡ pipeline khỏi mọi cạnh rồi xóa service tác vụ (hoàn tác sạch). Mặc định mọi lớp; chỉ ĐỌC Airflow.
"""
import importlib
import sys

sys.dont_write_bytecode = True
om = importlib.import_module("om-api-client")
tag = importlib.import_module("om-tag-table-dag")  # af, facts, task_of, ICE
desc = importlib.import_module("om-pipeline-description")

SERVICE, KEEP = "ioc-airflow-tac-vu", ("sqlQuery", "columnsLineage", "source", "description", "expression")
LABEL = {"classification": "TacVu", "tag": "TacVu"}


def layers_arg():
    if "--layers" in sys.argv:
        return set(sys.argv[sys.argv.index("--layers") + 1].split(","))
    return {"raw", "silver", "dwh", "dq", "mart"}


def in_scope(schema, layers):
    return ("mart" in layers and schema.startswith("mart_")) or schema in layers


def ensure_service():
    om.call("PUT", "/services/pipelineServices", {
        "name": SERVICE, "displayName": "Tác vụ Airflow (từng bảng)", "serviceType": "CustomPipeline",
        "connection": {"config": {"type": "CustomPipeline"}},
        "description": "Mỗi bảng lakehouse một nút tác vụ riêng, chỉ dùng để hiện trên lineage: tên DAG, lịch, đọc từ đâu, ghi vào đâu. "
                       "Danh sách DAG thật ở service `ioc-airflow`."})
    om.call("PUT", "/classifications", {"name": LABEL["classification"], "description": "Nút tác vụ Airflow của một bảng."})
    om.call("PUT", "/tags", {"classification": LABEL["classification"], "name": LABEL["tag"], "description": "Nút tác vụ (từng bảng) trên lineage."})


def upstream_edges(table_id):
    g = om.call("GET", f"/lineage/table/{table_id}?upstreamDepth=1&downstreamDepth=0")
    nodes = {n["id"]: n for n in g.get("nodes", [])}
    return [(nodes[e["fromEntity"]], e.get("lineageDetails") or {}) for e in g.get("upstreamEdges", []) if e["fromEntity"] in nodes]


def put_edge(src, table_id, details, pipeline_id):
    new = {k: details[k] for k in KEEP if k in details}
    if pipeline_id:
        new["pipeline"] = {"id": pipeline_id, "type": "pipeline"}
    om.call("PUT", "/lineage", {"edge": {"fromEntity": {"id": src["id"], "type": src["type"]},
                                         "toEntity": {"id": table_id, "type": "table"}, "lineageDetails": new}})


def remove_all(tables):
    stripped = 0
    for t in tables:
        for src, d in upstream_edges(t["id"]):
            if d.get("pipeline"):
                put_edge(src, t["id"], d, None)
                stripped += 1
    svc = om.call("GET", f"/services/pipelineServices/name/{SERVICE}", missing_ok=True)
    if svc:
        om.call("DELETE", f"/services/pipelineServices/{svc['id']}?recursive=true&hardDelete=true")
    print(f"Gỡ pipeline khỏi {stripped} cạnh, xóa service {SERVICE}")


def node_text(dag_id, sched, task, parents, target, goi):
    text = (f"**DAG:** [{dag_id}](http://127.0.0.1:8585/pipeline/ioc-airflow.{dag_id}) · {sched}\n\n**Tác vụ:** `{task}`\n\n"
            f"**Đọc từ:** {', '.join(f'`{p}`' for p in parents) or 'nguồn Postgres ioc_laocai'}\n\n**Ghi vào:** `{target}`")
    return text + (f"\n\n**Gọi gì:** {goi}" if goi else "")


def main():
    layers = layers_arg()
    tables = {t["fullyQualifiedName"]: t for t in om.listing(f"/tables?database={tag.ICE}")}
    scoped = [t for f, t in tables.items() if in_scope(f.split(".")[-2], {"raw", "silver", "dwh", "dq"} | {"mart"})]
    if "--remove" in sys.argv:
        return remove_all(scoped)
    tag.af.login()
    ensure_service()
    made = edges = 0
    for dag_id, members in tag.facts.GROUPS.items():
        details = tag.af.af(f"/api/v2/dags/{dag_id}/details")
        task_ids = {t["task_id"] for t in tag.af.af(f"/api/v2/dags/{dag_id}/tasks")["tasks"]}
        sched = tag.facts.schedule_text(details).replace("`", "")
        goi = desc.manual(dag_id).get("goi_gi", "")
        for node in members:
            fqn = f"{tag.ICE}.{node['schema']}.{node['alias']}"
            table = tables.get(fqn)
            if not table or not in_scope(node["schema"], layers):
                continue
            ups = upstream_edges(table["id"])
            if node["schema"] == "raw" and (not ups or node["name"] in tag.facts.UNUSED):
                continue  # raw: không nút cho bảng chưa model nào dùng (66 bảng) và bảng không có cạnh vào
            task = tag.task_of(dag_id, node, task_ids)
            parents = [u["fullyQualifiedName"].removeprefix(tag.ICE + ".") for u, _ in ups if u["type"] == "table"]
            pipe = om.call("PUT", "/pipelines", {
                "name": f"{dag_id}__{node['name']}", "displayName": f"{dag_id} › {node['name']}", "service": SERVICE,
                "sourceUrl": f"{tag.af.URL}/dags/{dag_id}", "tasks": [{"name": task}],
                "tags": [{"tagFQN": "TacVu.TacVu", "source": "Classification", "labelType": "Manual", "state": "Confirmed"}],
                "description": node_text(dag_id, sched, task, parents, fqn.removeprefix(tag.ICE + "."), goi)})
            made += 1
            for src, d in ups:
                if (d.get("pipeline") or {}).get("id") != pipe["id"]:
                    put_edge(src, table["id"], d, pipe["id"])
                    edges += 1
    print(f"Nút tác vụ: {made}; cạnh mới gắn nút: {edges}; lớp: {sorted(layers)}")


if __name__ == "__main__":
    main()
