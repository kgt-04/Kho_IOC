"""Kiểm chứng: mọi model/seed/test của dbt nằm trong ĐÚNG MỘT DAG lakehouse (không mất, không trùng).

Chạy trong container (đọc DAG thật đã dựng + manifest):
  docker exec -i ioc-airflow python - < scripts/tools/check-dag-coverage.py
Mã thoát 1 nếu có thiếu/trùng.
"""
import logging
import sys
from collections import defaultdict

sys.path.insert(0, "/opt/airflow/dags")
logging.disable(logging.WARNING)

from airflow.dag_processing.dagbag import DagBag  # noqa: E402

import lakehouse_dag_groups as groups  # noqa: E402

nodes = groups.nodes()
by_name = {n["name"]: k for k, n in nodes.items()}
by_fqn = {".".join(n["fqn"]): k for k, n in nodes.items()}
models = {k for k, n in nodes.items() if n["resource_type"] in ("model", "seed", "snapshot")}
tests = {k for k, n in nodes.items() if n["resource_type"] == "test"}
built, tested = defaultdict(set), defaultdict(set)  # node -> {dag_id}
errors: list[str] = []


def resolve(token: str) -> str | None:
    token = token.removeprefix("fqn:")
    return by_fqn.get(token) or by_name.get(token)


bag = DagBag("/opt/airflow/dags")
errors += [f"lỗi import {f}: {e.splitlines()[-1]}" for f, e in bag.import_errors.items()]
lakehouse = {i: d for i, d in bag.dags.items() if "lakehouse" in d.tags and (
    i == groups.CORE_DAG or i.startswith((groups.RAW_PREFIX, groups.MART_PREFIX)) or i == "lakehouse_daily")}

for dag_id, dag in lakehouse.items():
    for task in dag.tasks:
        select = getattr(task, "select", None)
        if not select:
            continue
        kind = type(task).__name__
        exclude = getattr(task, "exclude", None) or []
        excluded = {resolve(t) for t in (exclude if isinstance(exclude, list) else exclude.split())}
        for token in (select if isinstance(select, list) else select.split()):
            key = resolve(token)
            if key is None:
                errors.append(f"{dag_id}.{task.task_id}: selector không khớp node nào: {token}")
                continue
            if key in tests:                       # test singular chọn đích danh
                tested[key].add(dag_id)
                continue
            if "Test" not in kind:                 # run / seed / build
                built[key].add(dag_id)
            if "Test" in kind or "Build" in kind:  # dbt chọn eager: mọi test có ref tới node này
                for t in tests:
                    if t not in excluded and key in nodes[t]["depends_on"]["nodes"]:
                        tested[t].add(dag_id)

for label, universe, seen in (("model/seed", models, built), ("test", tests, tested)):
    for k in sorted(universe):
        if len(seen[k]) != 1:
            errors.append(f"{label} {nodes[k]['name']}: {'KHÔNG thuộc DAG nào' if not seen[k] else sorted(seen[k])}")

print(f"DAG lakehouse: {len(lakehouse)}")
for dag_id, dag in sorted(lakehouse.items()):
    print(f"  {dag_id:34} task={len(dag.tasks):3}  model/seed={sum(dag_id in s for s in built.values()):3}"
          f"  test={sum(dag_id in s for s in tested.values()):2}")
print(f"Tổng task: {sum(len(d.tasks) for d in lakehouse.values())}")
print(f"model/seed: {sum(len(built[k]) == 1 for k in models)}/{len(models)} thuộc đúng 1 DAG")
print(f"test      : {sum(len(tested[k]) == 1 for k in tests)}/{len(tests)} thuộc đúng 1 DAG")
unused = groups.unused_raw_models()
for t in sorted(tests, key=lambda k: nodes[k]["name"]):
    if len({groups.dag_of(nodes[p]) for p in nodes[t]["depends_on"]["nodes"] if p in nodes}) > 1:
        print(f"test nhiều tầng: {nodes[t]['name']} -> {sorted(tested[t])}")
print(f"model raw chưa được tầng sau dùng: {len(unused)}")
for e in errors:
    print("LỖI:", e)
print("KẾT QUẢ:", "KHÔNG ĐẠT" if errors else "ĐẠT")
sys.exit(1 if errors else 0)
