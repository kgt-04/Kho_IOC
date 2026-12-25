#!/usr/bin/env python3
"""Chuyển schema Iceberg sang vị trí S3 theo tầng: s3://lakehouse/warehouse/<tầng>/<schema>/ (không đổi tên schema).

Trino (JDBC catalog) không đổi được vị trí bảng/schema có sẵn và không đổi tên schema, nên mỗi schema đi qua 2 lần chép:
  S  ->  S__mig (vị trí mới)  ->  xóa S, tạo lại S (vị trí mới)  ->  chép về S  ->  xóa S__mig.
Trước mỗi lần xóa đều đối chiếu số dòng từng bảng; lệch là dừng, dữ liệu vẫn còn ở schema cũ hoặc schema tạm.
Giữ nguyên DDL (cột, chú thích, phân vùng, định dạng) bằng SHOW CREATE TABLE, chỉ bỏ thuộc tính location.
Schema chỉ có bảng tạm dựng lại được (audit_*, dbt_test__audit): dùng --rong để bỏ qua chép, chỉ xóa và tạo lại rỗng.

Chạy trong container airflow:
  docker exec -e PYTHONPATH=/opt/loader -e DATA_DIR=/data ioc-airflow /opt/venv/bin/python /opt/loader/di_chuyen_schema.py --plan mart_chi_tieu
  ... di_chuyen_schema.py --apply mart_chi_tieu mart_dieu_hanh      (cần dừng DAG ghi/đọc các schema này trước)
  ... di_chuyen_schema.py --apply --rong audit_mart_chi_tieu
Tầng: xem hàm tang(). Đã chuyển rồi thì --plan báo "đã đúng vị trí" và --apply bỏ qua.
"""
import argparse
import re
import sys
import time

import lakehouse_writer as lake

from lakehouse_layout import ROOT, tang, vi_tri  # noqa: E402  (bố cục S3 dùng chung với nơi tạo schema)


class Db:
    def __init__(self):
        self.cur = lake.connect().cursor()

    def q(self, sql):
        self.cur.execute(sql)
        return self.cur.fetchall()

    def schema_location(self, schema):
        r = self.q(f"show create schema iceberg.\"{schema}\"")[0][0]
        m = re.search(r"location = '([^']*)'", r)
        return m.group(1) if m else None

    def bang(self, schema):
        rows = self.q(
            "select table_name, table_type from iceberg.information_schema.tables "
            f"where table_schema = '{schema}' order by 1")
        return [n for n, t in rows if t == "BASE TABLE"], [n for n, t in rows if t != "BASE TABLE"]

    def dem(self, schema, bang):
        return self.q(f'select count(*) from iceberg."{schema}"."{bang}"')[0][0]

    def ddl(self, schema, bang):
        s = self.q(f'show create table iceberg."{schema}"."{bang}"')[0][0]
        return re.sub(r",\n\s*location = '[^']*'", "", s)


def doi_ten(ddl, nguon, dich, bang):
    return ddl.replace(f'iceberg.{nguon}.{bang}', f'iceberg."{dich}"."{bang}"', 1) \
              .replace(f'iceberg."{nguon}"."{bang}"', f'iceberg."{dich}"."{bang}"', 1)


def chep(db, ddl_goc, nguon, dich, bang):
    db.q(doi_ten(ddl_goc, nguon, dich, bang))
    db.q(f'insert into iceberg."{dich}"."{bang}" select * from iceberg."{nguon}"."{bang}"')


def ke_hoach(db, schema):
    dich = vi_tri(schema)
    hien = db.schema_location(schema)
    bang, khac = db.bang(schema)
    return dich, hien, bang, khac


def plan(db, schemas):
    for s in schemas:
        dich, hien, bang, khac = ke_hoach(db, s)
        tt = "đã đúng vị trí" if hien and hien.rstrip("/") == dich.rstrip("/") else "CẦN CHUYỂN"
        print(f"{s}: {tt} | hiện: {hien or '(mặc định)'} | đích: {dich} | {len(bang)} bảng, {len(khac)} view/khác")
        if khac:
            print(f"   !! có view/đối tượng khác, không tự chuyển: {khac}")


def apply(db, schemas, rong):
    for s in schemas:
        dich, hien, bang, khac = ke_hoach(db, s)
        if hien and hien.rstrip("/") == dich.rstrip("/"):
            print(f"[{s}] đã đúng vị trí, bỏ qua")
            continue
        if khac:
            print(f"[{s}] DỪNG: có view/đối tượng khác {khac}")
            continue
        tmp = f"{s}__mig"
        t0 = time.time()
        if rong:
            db.q(f'drop schema if exists iceberg."{s}" cascade')
            db.q(f'create schema iceberg."{s}" with (location=\'{dich}\')')
            print(f"[{s}] tạo lại rỗng ở {dich} ({len(bang)} bảng cũ đã xóa)")
            continue
        ddl = {b: db.ddl(s, b) for b in bang}
        dem0 = {b: db.dem(s, b) for b in bang}
        db.q(f'drop schema if exists iceberg."{tmp}" cascade')
        db.q(f'create schema iceberg."{tmp}" with (location=\'{dich}\')')
        for b in bang:
            chep(db, ddl[b], s, tmp, b)
        lech = [(b, dem0[b], db.dem(tmp, b)) for b in bang if db.dem(tmp, b) != dem0[b]]
        if lech:
            print(f"[{s}] DỪNG sau lần chép 1: lệch số dòng {lech}; schema cũ còn nguyên, schema tạm {tmp} còn để kiểm tra")
            continue
        db.q(f'drop schema iceberg."{s}" cascade')
        db.q(f'create schema iceberg."{s}" with (location=\'{dich}\')')
        for b in bang:
            chep(db, ddl[b], tmp, s, b)
        lech = [(b, dem0[b], db.dem(s, b)) for b in bang if db.dem(s, b) != dem0[b]]
        if lech:
            print(f"[{s}] DỪNG sau lần chép 2: lệch {lech}; dữ liệu đầy đủ vẫn nằm ở {tmp}, KHÔNG xóa nó")
            continue
        db.q(f'drop schema iceberg."{tmp}" cascade')
        print(f"[{s}] xong: {len(bang)} bảng, {sum(dem0.values())} dòng, khớp 100%, {time.time()-t0:.0f}s -> {dich}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--plan", action="store_true")
    g.add_argument("--apply", action="store_true")
    ap.add_argument("--rong", action="store_true", help="chỉ tạo lại schema rỗng (bảng tạm dựng lại được)")
    ap.add_argument("schemas", nargs="+")
    a = ap.parse_args()
    d = Db()
    if a.plan:
        plan(d, a.schemas)
    else:
        apply(d, a.schemas, a.rong)
