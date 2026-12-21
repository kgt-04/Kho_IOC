"""Kiểm và dọn dữ liệu crawl còn sót VẬT LÝ trên S3 (retention).

`drop table` của Trino/Iceberg không dọn hết file khi bảng lỗi giữa chừng hoặc tiến trình bị ngắt: thư mục
`warehouse/<schema>/<bảng>-<uuid>` vẫn nằm lại trên SeaweedFS với dữ liệu cũ. Một thư mục là "mồ côi" khi không bảng nào đang
trỏ tới nó. Chỉ động tới: schema crawl_silver, và bảng raw của luồng crawl (tên có id8 hex: ext_analytics__<csdl>_<id8>__<bảng>).
Ba CSDL nạp ban đầu cho dashboard (không có id8) KHÔNG bị đụng.
"""
import os
import re

import boto3

BUCKET = "lakehouse"
RAW_FLOW = re.compile(r"^ext_analytics__.*_[0-9a-f]{8}__")


def s3():
    return boto3.client("s3", endpoint_url=os.environ["S3_ENDPOINT"], aws_access_key_id=os.environ["S3_ACCESS_KEY"],
                        aws_secret_access_key=os.environ["S3_SECRET_KEY"], region_name="us-east-1")


def live_dirs(cur, q, schema: str) -> set[str]:
    """Tên thư mục (cuối đường dẫn) mà các bảng đang sống của schema trỏ tới."""
    out = set()
    for (name,) in q(cur, f"select table_name from iceberg.information_schema.tables where table_schema = '{schema}'"):
        ddl = q(cur, f'show create table iceberg.{schema}."{name}"')[0][0]
        m = re.search(r"location = '([^']+)'", ddl)
        if m:
            out.add(m[1].rstrip("/").rsplit("/", 1)[-1])
    return out


def orphans(cur, q, client=None) -> dict[str, list[str]]:
    """{tiền tố S3: [thư mục mồ côi]} cho crawl_silver và raw của luồng crawl."""
    client, found = client or s3(), {}
    for schema, keep in (("crawl_silver", lambda d: True), ("raw", lambda d: bool(RAW_FLOW.match(d)))):
        prefix, live = f"warehouse/{schema}/", live_dirs(cur, q, schema)
        names = []
        for page in client.get_paginator("list_objects_v2").paginate(Bucket=BUCKET, Prefix=prefix, Delimiter="/"):
            names += [p["Prefix"][len(prefix):].rstrip("/") for p in page.get("CommonPrefixes", [])]
        has_file = lambda d: client.list_objects_v2(Bucket=BUCKET, Prefix=prefix + d + "/", MaxKeys=1).get("KeyCount", 0) > 0
        found[prefix] = sorted(d for d in names if keep(d) and d not in live and has_file(d))   # thư mục rỗng không tính
    return found


def count_files(client, prefix: str) -> int:
    return sum(len(p.get("Contents", [])) for p in client.get_paginator("list_objects_v2").paginate(Bucket=BUCKET, Prefix=prefix))


def verify(cur, q) -> dict:
    client = s3()
    found = orphans(cur, q, client)
    silver = q(cur, "select count(*) from iceberg.information_schema.tables where table_schema = 'crawl_silver'")[0][0]
    raw = [r[0] for r in q(cur, "select table_name from iceberg.information_schema.tables where table_schema = 'raw' "
                                "and table_name like 'ext\\_analytics\\_\\_%' escape '\\'") if RAW_FLOW.match(r[0])]
    return {"silver_tables": silver, "raw_tables_luong_crawl": len(raw),
            "thu_muc_mo_coi": {p: len(v) for p, v in found.items()},
            "file_mo_coi": sum(count_files(client, p + d + "/") for p, v in found.items() for d in v)}


def clean(cur, q) -> dict:
    client, deleted = s3(), 0
    for prefix, dirs in orphans(cur, q, client).items():
        for d in dirs:
            keys = [{"Key": o["Key"]} for page in client.get_paginator("list_objects_v2").paginate(Bucket=BUCKET, Prefix=prefix + d + "/")
                    for o in page.get("Contents", [])]
            for i in range(0, len(keys), 1000):
                client.delete_objects(Bucket=BUCKET, Delete={"Objects": keys[i:i + 1000]})
            deleted += len(keys)
    return {"file_da_xoa": deleted}
