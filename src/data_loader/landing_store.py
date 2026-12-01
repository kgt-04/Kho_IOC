"""Landing zone trên S3 (SeaweedFS): lưu FILE GỐC bất biến trước khi nạp.

Đường dẫn (docs/guides/naming-conventions-lakehouse.md):
  landing/<nguồn>/<thực_thể>/ingest_date=YYYY-MM-DD/<sha256>_<tên file>
  landing/_rejected/<nguồn>/<thực_thể>/ingest_date=YYYY-MM-DD/<sha256>_<tên file>   (file bị từ chối)
Khử trùng: cùng sha256 đã có trong landing của thực thể -> coi là file trùng, không nạp lại.
"""
import hashlib
import os
from datetime import date

import boto3
from botocore.config import Config

BUCKET = "landing"


def client():
    return boto3.client("s3", endpoint_url=os.environ.get("S3_ENDPOINT", "http://seaweedfs:8333"),
                        aws_access_key_id=os.environ["S3_ACCESS_KEY"],
                        aws_secret_access_key=os.environ["S3_SECRET_KEY"], region_name="us-east-1",
                        config=Config(s3={"addressing_style": "path"}, retries={"max_attempts": 3}))


def sha256_of(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def find_duplicate(s3, source: str, entity: str, digest: str):
    """Trả key landing đã có cùng sha256 (nếu có)."""
    for page in s3.get_paginator("list_objects_v2").paginate(Bucket=BUCKET, Prefix=f"{source}/{entity}/"):
        for obj in page.get("Contents", []):
            if os.path.basename(obj["Key"]).startswith(digest + "_"):
                return obj["Key"]
    return None


def put_original(s3, path: str, source: str, entity: str, digest: str, rejected: bool = False) -> str:
    prefix = f"_rejected/{source}/{entity}" if rejected else f"{source}/{entity}"
    key = f"{prefix}/ingest_date={date.today().isoformat()}/{digest}_{os.path.basename(path)}"
    s3.upload_file(path, BUCKET, key, ExtraArgs={"Metadata": {"sha256": digest, "source": source, "entity": entity}})
    return key
