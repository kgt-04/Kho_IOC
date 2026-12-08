"""Đối chiếu số dòng nguồn (src_ioc.public.<bảng>) với trạng thái CDC (iceberg.raw.cdc_state_ioc_public__<bảng>), in JSON.

Chạy bằng python công cụ (/opt/venv, có thư viện trino). Do cdc_lam_moi.py gọi; không import Airflow.
Nguồn vẫn đổi trong lúc đối chiếu nên người gọi cho phép lệch nhỏ (CDC_RECON_TOLERANCE).
"""
import json
import os

import trino

TABLES = ("report_form", "report_sheet", "report_row", "report_cell")


def main() -> None:
    conn = trino.dbapi.connect(
        host=os.environ.get("TRINO_HOST", "trino"), port=int(os.environ.get("TRINO_PORT", "8443")), user="dbt",
        http_scheme="https", auth=trino.auth.BasicAuthentication("dbt", os.environ["TRINO_DBT_PASSWORD"]),
        verify=os.environ.get("TRINO_CERT", "/certs/trino-cert.pem"))
    cur = conn.cursor()
    out = {}
    for t in TABLES:
        cur.execute(f"select (select count(*) from src_ioc.public.{t}), (select count(*) from iceberg.raw.cdc_state_ioc_public__{t})")
        src, state = cur.fetchone()
        out[t] = {"nguon": src, "cdc_state": state, "lech": state - src}
    print(json.dumps(out))


if __name__ == "__main__":
    main()
