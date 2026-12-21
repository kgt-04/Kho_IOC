"""Bước dbt của luồng crawl: sinh model cho bảng mới, chạy model của lô, thử lại model lỗi do Trino quá tải, giữ nội dung lỗi."""
import re
import subprocess
import time

from crawl_flow_state import ROOT, WORK

MODELS = ROOT / "src" / "dbt_lakehouse" / "crawl_project" / "models" / "silver"
DBT = ["docker", "exec", "-w", "/opt/dbt/crawl_project", "ioc-airflow", "/opt/venv/bin/dbt", "run", "--project-dir", "/opt/dbt/crawl_project",
       "--profiles-dir", "/opt/dbt", "--target-path", "/tmp/crawl-target"]
FAILED = re.compile(r"(?:Database|Compilation|Runtime) Error in model (\S+)")


def ensure_models(names):
    """Bảng mới thêm trên trang sau lần quét chưa có model; dbt -s bỏ qua tên không tồn tại mà không báo -> sinh ngay."""
    for name in names:
        path = MODELS / f"{name}.sql"
        if not path.exists():
            path.write_text("-- sinh tự động bởi scripts/tools/generate-crawl-models.py, đừng sửa tay\n"
                            f"-- gom bảng: {name[3:]} (bảng mới, thêm khi chạy luồng)\n{{{{ crawl_union('{name[3:]}') }}}}\n", encoding="utf-8")
            print("  thêm model cho bảng mới:", name, flush=True)


def run(names, batch_no, family):
    """Trả {"ok", "err", "failed": [model lỗi]}. Model lỗi thử lại tối đa 2 lần, từng cái một (nhẹ dần)."""
    ensure_models(names)
    p = subprocess.run(DBT + ["--threads", "4", "-s", *names], capture_output=True, text=True)
    out, failed = p.stdout, sorted(set(FAILED.findall(p.stdout)))
    if not re.search(r"PASS=(\d+) WARN=\d+ ERROR=(\d+)", out):
        print(out[-500:], flush=True)
        failed = sorted(set(names))   # dbt không chạy xong (vd mất kết nối): coi cả lô lỗi để chạy lại
    for attempt in (1, 2):
        if not failed:
            break
        time.sleep(20)
        again = subprocess.run(DBT + ["--threads", "1", "-s", *failed], capture_output=True, text=True).stdout
        still = sorted(set(FAILED.findall(again)))
        print(f"  thử lại lần {attempt}: {len(failed)} model lỗi -> còn {len(still)}", flush=True)
        out += "\n" + again
        failed = still
    lines = out.splitlines()   # giữ nội dung lỗi để chẩn đoán (raw sẽ bị xóa ngay sau lô)
    errs = ["\n".join(lines[i:i + 4]) for i, ln in enumerate(lines) if re.search(r"(Database|Compilation|Runtime) Error", ln)]
    if errs:
        with (WORK / "loi-dbt.log").open("a", encoding="utf-8") as f:
            f.write(f"=== lô {batch_no} {family}\n" + "\n".join(errs) + "\n")
    return {"ok": len(names) - len(failed), "err": len(failed), "failed": failed}
