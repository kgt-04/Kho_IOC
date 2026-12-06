"""DAG demo luồng C (CDC đọc thẳng ioc_laocai, DB bản dựng tại máy) và D (IoT). Cần Airflow Connection `cdc_ioc_demo`
(tạo một lần: scripts/demo/setup-airflow-connections.sh)."""
import json
import os
import time
import urllib.request
import uuid

from airflow.sdk import BaseHook

from demo_flows_common import dbt, demo_dag, expect, one, query, show, wait_until
from ioc_lakehouse_common import DATA_DIR

STATE = DATA_DIR / "inbox" / "_demo_state" / "c.json"   # giữ giữa các lần Trigger từng bước
CONNECT = os.getenv("CONNECT_URL", "http://kafka-connect:8083")
VIEWER = os.getenv("IOT_VIEWER_URL", "http://iot-viewer:8000")
CDC_VARS = ["--vars", "{cdc_enabled: true}"]
CDC_LOG = "iceberg.raw.cdc_ioc_public__report_cell"
CDC_STATE = "iceberg.raw.cdc_state_ioc_public__report_cell"


def get_json(url: str):
    with urllib.request.urlopen(url, timeout=15) as r:
        return json.load(r)


def source_db(statements: list) -> list:
    """Chạy trong 1 giao dịch trên ioc_laocai bằng role demo (chỉ ghi dòng tiền tố demo_cdc_); trả dòng của câu cuối nếu có."""
    import psycopg2
    c = BaseHook.get_connection("cdc_ioc_demo")
    conn = psycopg2.connect(host=c.host, port=c.port, user=c.login, password=c.password, dbname=c.schema)
    try:
        with conn, conn.cursor() as cur:
            for sql in statements:
                cur.execute(sql)
            return cur.fetchall() if cur.description else []
    finally:
        conn.close()


def state() -> dict:
    if not STATE.exists():
        raise AssertionError("KHÔNG ĐẠT: chưa có dữ liệu demo, chạy bước 2 trước")
    return json.loads(STATE.read_text())


def ids(s: dict) -> str:
    return ",".join(f"'{s[k]}'" for k in ("upd", "del", "new"))


def c_connector():
    for name in ("cdc-ioc-source", "iceberg-sink-raw-cdc-ioc"):
        s = get_json(f"{CONNECT}/connectors/{name}/status")
        states = [s["connector"]["state"]] + [t["state"] for t in s["tasks"]]
        expect(all(x == "RUNNING" for x in states), f"{name}: {states}")


def c_nhap_lieu():
    f, s_, r, upd, dele, new = (str(uuid.uuid4()) for _ in range(6))
    tag = int(time.time())
    val = f"{tag % 100000}.5"
    source_db(["delete from report_form where code like 'demo\\_cdc\\_%'"])
    source_db([
        "insert into report_form (id, code, display_code, name, dept_code, dept_name, group_code, group_name, period_type, base_period, is_free, sort_order, created_at_utc, updated_at_utc) "
        f"values ('{f}','demo_cdc_{tag}','demo_cdc_{tag}','Biểu demo CDC','DEMO','Phòng demo','DEMO','Nhóm demo','NAM','2026',false,9997,now() at time zone 'utc',now() at time zone 'utc')",
        "insert into report_sheet (id, form_id, period, current_version, status, source, row_version, created_at_utc, updated_at_utc) "
        f"values ('{s_}','{f}','2026',1,'draft','demo_cdc',1,now() at time zone 'utc',now() at time zone 'utc')",
        f"insert into report_row (id, sheet_id, version, ordinal, kind, level) values ('{r}','{s_}',1,1,'data',0)",
        f"insert into report_cell (id, row_id, col_key, num_value, text_value) values ('{upd}','{r}','c_sua',100,'giá trị cũ'),('{dele}','{r}','c_xoa',200,'sẽ bị xóa')",
    ])
    source_db([
        f"update report_cell set num_value={val}, text_value='đã sửa {tag}' where id='{upd}'",
        f"delete from report_cell where id='{dele}'",
        f"insert into report_cell (id, row_id, col_key, num_value, text_value) values ('{new}','{r}','c_moi',300,'ô mới')",
    ])
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps({"upd": upd, "del": dele, "new": new, "val": val}))
    for row in source_db([f"select col_key, num_value, text_value from report_cell where row_id='{r}' order by col_key"]):
        print(row)
    print(f"Đã commit: ô c_sua = {val}, ô c_xoa đã xóa, ô c_moi mới thêm")


def c_changelog():
    where = f"from {CDC_LOG} where cast(id as varchar) in ({ids(state())})"
    wait_until(lambda: one(f"select count(*) {where}") >= 5, 240, "đủ 5 sự kiện trong changelog")
    show("Mỗi thao tác là một sự kiện (c/u/d)", f"select _op, col_key, num_value, text_value {where} order by _lsn")


def c_merge():
    s = state()
    dbt("run", "-s", "tag:cdc", *CDC_VARS)
    table = CDC_STATE
    show("Trạng thái hiện tại", f"select col_key, num_value, text_value, _op from {table} where cast(id as varchar) in ({ids(s)}) order by col_key")
    expect(one(f"select count(*) from {table} where cast(id as varchar)='{s['upd']}' and num_value=decimal '{s['val']}'") == 1, "ô sửa mang giá trị mới")
    expect(one(f"select count(*) from {table} where cast(id as varchar)='{s['del']}'") == 0, "ô đã xóa không còn")


def c_doi_chieu():
    s = state()
    src = source_db([f"select col_key, text_value from report_cell where id in ({ids(s)}) order by col_key"])
    tgt = query(f"select col_key, text_value from {CDC_STATE} where cast(id as varchar) in ({ids(s)}) order by col_key")["rows"]
    print("nguồn:", src, "\nlakehouse:", tgt)
    expect([list(x) for x in src] == tgt, "ô demo khớp giữa nguồn và lakehouse")
    out = dbt("run-operation", "cdc_recon_all")
    expect(out.count("'OK'") == 4, "đối chiếu toàn bảng 4/4 OK")


demo_c = demo_dag("demo_c_cdc", "**Luồng C** — nhập liệu ở ioc_laocai (dòng demo_cdc_) → Debezium → Redpanda → Iceberg → dbt merge. Chưa có mart đọc kết quả.", [
    ("kiem_tra_connector", "Debezium đọc nhật ký giao dịch của DB nguồn ioc_laocai (bản dựng tại máy).", c_connector),
    ("nhap_lieu", "Tạo biểu, sửa một ô, xóa một ô, thêm một ô. Ứng dụng nguồn không đổi gì.", c_nhap_lieu),
    ("changelog", "Lakehouse giữ toàn bộ lịch sử thay đổi; trễ khoảng một phút.", c_changelog),
    ("dbt_merge", "Gộp thành trạng thái hiện tại.", c_merge),
    ("doi_chieu", "Nguồn và lakehouse khớp nhau.", c_doi_chieu),
])


def hot(sql: str) -> list:
    import psycopg2
    with psycopg2.connect(os.environ["IOT_DATABASE_URL"]) as conn, conn.cursor() as cur:
        cur.execute(sql)
        return cur.fetchall()


def d_hot():
    for row in hot("select station_code, param_code, value, measured_at from latest_measurements order by 1,2"):
        print(row)
    age = hot("select extract(epoch from now()-last_success_at)::int from poller_heartbeat")[0][0]
    hours = hot("select extract(epoch from now()-max(measured_at))::int/3600 from latest_measurements")[0][0]
    print(f"LƯU Ý: số đo mới nhất cách đây {hours} giờ")
    expect(age <= 120, f"poller lấy API thành công cách đây {age}s")


def d_canh_bao():
    d = get_json(f"{VIEWER}/api/alerts")
    print("cảnh báo đang bật:", d["counts"])
    for a in d["firing"]:
        print(f"- [{a['severity']}] {a['title']} | {a['station_name']}")
    print("Mở http://127.0.0.1:8800 để xem bản đồ, cảnh báo, camera")


def d_iceberg():
    before = one("select count(*) from iceberg.raw.iot__stations_raw")
    wait_until(lambda: one("select count(*) from iceberg.raw.iot__stations_raw") > before, 180, "bản tin mới trong Iceberg")
    show("Bản tin mới nhất", "select station_code, fetched_at, _kafka_offset from iceberg.raw.iot__stations_raw order by fetched_at desc limit 3")


def d_mart():
    dbt("run", "-s", "+mart_moi_truong__gia_tri_moi_nhat", "+mart_moi_truong__theo_gio")
    show("Giá trị mới nhất", "select ten_tram, ma_chi_so, gia_tri, don_vi, thoi_diem_do_vn from iceberg.mart_moi_truong.gia_tri_moi_nhat order by 1,2")


def d_doi_chieu():
    a = sorted((s, p, round(float(v), 3)) for s, p, v in hot("select station_code, param_code, value from latest_measurements"))
    b = sorted((s, p, round(float(v), 3)) for s, p, v in query("select ma_tram, ma_chi_so, gia_tri from iceberg.mart_moi_truong.gia_tri_moi_nhat")["rows"])
    print("đường nóng:", a, "\nmart:", b)
    expect(bool(a) and a == b, f"{len(a)} giá trị mới nhất khớp")


demo_d = demo_dag("demo_d_iot", "**Luồng D** — API trạm → TimescaleDB (nóng) và Redpanda → Iceberg → mart môi trường.", [
    ("duong_nong", "Giá trị mới nhất và nhịp lấy dữ liệu.", d_hot),
    ("canh_bao", "Cảnh báo hiển thị trên trang IoT.", d_canh_bao),
    ("vao_iceberg", "Bản tin gốc qua bus vào kho lâu dài.", d_iceberg),
    ("mart", "Tách, khử trùng, tạo bảng báo cáo môi trường.", d_mart),
    ("doi_chieu", "Đường nóng và mart khớp nhau.", d_doi_chieu),
])
