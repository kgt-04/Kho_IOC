"""Kiểm thử tích hợp công cụ đồng bộ analytics (src/data_loader/analytics_sync) trên trang thật + lakehouse thật. Cần token còn hạn
(data/sync/token.json) và các bảng ext_sync__xd_* đã nạp nền. Mô phỏng thay đổi bằng cách sửa state/lakehouse rồi chạy lại (nguồn thật không ép đổi được).

  python3 scripts/tests/test-analytics-sync.py
"""
import json, sqlite3, subprocess, sys
def eng(mode): 
    p=subprocess.run(["docker","exec","-w","/opt/loader","ioc-airflow","/opt/venv/bin/python","-m","analytics_sync.run","--mode",mode],capture_output=True,text=True)
    return json.loads([l for l in p.stdout.splitlines() if l.startswith("KQ ")][-1][3:])
def lakeq(sql):
    p=subprocess.run(["docker","exec","-i","-w","/opt/loader","ioc-airflow","/opt/venv/bin/python","-"],input=f"import lakehouse_writer as l;c=l.connect().cursor();print(l.q(c,{sql!r}))",capture_output=True,text=True)
    return eval(p.stdout.strip())
db=sqlite3.connect("data/sync/state.sqlite"); db.row_factory=sqlite3.Row
ok=lambda c,m: print(("  ĐẠT  " if c else "  LỖI  ")+m) or c
res=[]
print("== Nạp nền")
rows=lakeq("select 'a', count(*), count(_deleted_at) from iceberg.raw.\"ext_sync__xd_chinh__ct_cuahangxangdau\" union all select 'b', count(*), count(_deleted_at) from iceberg.raw.\"ext_sync__xd_chinh__tk_xangdau\"")
res.append(ok(rows[0][1:]==[231,0],f"ct_CuaHangXangDau: 231 dòng, 0 bị xóa ({rows[0][1:]})"))
t=[r[0] for r in lakeq("select table_name from iceberg.information_schema.tables where table_schema='raw' and table_name like 'ext\\_sync\\_\\_xd\\_chinh\\_\\_tk\\_xangdau%' escape '\\'")]
names=[x for x in t if x.startswith("ext_sync__xd_chinh__tk_xangdau") and x.split("tk_xangdau")[1] not in ("1","2","_xaphuong")]
res.append(ok(len(names)==2, f"tk_XangDau và tk_xangdau ở HAI bảng lakehouse riêng, không đè nhau ({sorted(names)})"))
tot=0
for tb in t:
    c,d=lakeq(f'select count(*), count(_deleted_at) from iceberg.raw."{tb}"')[0]; tot+=c; res.append(ok(d==0,f"{tb}: {c} dòng, 0 bị xóa"))
print("== Kiểm lần nữa: không đổi thì không tải")
r=eng("check"); res.append(ok(r["tables_changed"]==0 and "2 lời gọi" in r["note"], f"chỉ {r['note']}, không bảng nào đổi"))
n=db.execute("select count(*) from events where kind='unchanged' and run_id=(select run_id from runs order by started desc limit 1)").fetchone()[0]
res.append(ok(n==10, f"ghi {n}/10 sự kiện 'không đổi' (có nhật ký dù không đổi)"))
print("== Chế độ verify: tải so nội dung")
r=eng("verify"); res.append(ok(r["status"]=="ok" and r["tables_changed"]==0, f"verify xong, nội dung không đổi ({r['note']})"))
print("== Mô phỏng nguồn có dòng mới (xóa 1 dòng khỏi lakehouse + state rồi chạy verify)")
tb='ext_sync__xd_chinh__ct_cuahangxangdau'
h=lakeq(f'select _row_hash from iceberg.raw."{tb}" limit 1')[0][0]
lakeq(f'delete from iceberg.raw."{tb}" where _row_hash = \'{h}\'')
db.execute("delete from row_hashes where db_key='xd_chinh' and tbl='ct_CuaHangXangDau' and row_hash=?",(h,)); db.commit()
r=eng("verify"); c=lakeq(f'select count(*) from iceberg.raw."{tb}"')[0][0]
res.append(ok(r["tables_changed"]==1 and c==231, f"phát hiện +1 dòng và chèn đúng 1 dòng (lakehouse {c}/231, bảng đổi {r['tables_changed']})"))
print("== Mô phỏng nguồn bỏ 1 dòng (thêm hash ma vào state)")
db.execute("insert or replace into row_hashes values('xd_chinh','ct_CuaHangXangDau','hash-ma-khong-ton-tai',0,0)"); db.commit()
r=eng("verify"); res.append(ok(r["tables_changed"]==1,"phát hiện -1 dòng"))
msg=db.execute("select msg from events where kind='changed' and tbl='ct_CuaHangXangDau' order by id desc limit 1").fetchone()[0]; res.append(ok("-1 dòng" in msg,f"nhật ký ghi: {msg}"))
r=eng("check"); res.append(ok(r["tables_changed"]==0,"lần kiểm sau lại ổn định"))
print(f"\nKết quả: {sum(res)} đạt, {len(res)-sum(res)} lỗi"); sys.exit(0 if all(res) else 1)
