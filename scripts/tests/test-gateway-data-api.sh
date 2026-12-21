#!/usr/bin/env bash
# Kiểm thử API dữ liệu /data/v1/ qua gateway đang chạy: xác thực theo mã, tách quyền với mã tải file, ETag/304, định dạng, chỉ phần thay đổi, thu hồi.
# Tạo vài mã thử rồi thu hồi hết.   bash scripts/tests/test-gateway-data-api.sh      (cần bản xuất: python -m analytics_sync.run --mode export)
set -uo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
H=http://127.0.0.1:${GATEWAY_PORT:-8090}
D=$H/data/v1/xang_dau
AUTH=(-u "ioc:$GATEWAY_UI_PASSWORD"); POST=(-X POST -H 'Content-Type: application/json' -H 'X-Quan-Tri: 1')
pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "  ĐẠT  $1"; pass=$((pass+1)); else echo "  LỖI  $1 (mong $3, được $2)"; fail=$((fail+1)); fi; }
code() { sleep 0.35; curl -s -o /dev/null -w '%{http_code}' -m 20 "$@"; }   # nghỉ 0,35 giây: hạn mức 5 yêu cầu/giây theo mã
jget() { python3 -c "import sys,json; d=json.load(sys.stdin); print($1)" 2>/dev/null; }
mk() { curl -s "${AUTH[@]}" "${POST[@]}" -d "{\"nguon\":\"$1\",\"don_vi\":\"$2\"}" $H/quan-tri/api/ma/tao; }
revoke() { curl -s -o /dev/null "${AUTH[@]}" "${POST[@]}" -d "{\"id\":\"$1\"}" $H/quan-tri/api/ma/thu-hoi; }
r=$(mk api:xang_dau "KIEM THU API"); API_ID=$(jget "d['id']" <<<"$r"); API=$(jget "d['ma_kich_hoat']" <<<"$r")
r=$(mk demo "KIEM THU TAI FILE"); UP_ID=$(jget "d['id']" <<<"$r"); UP=$(jget "d['ma_kich_hoat']" <<<"$r")
B=(-H "Authorization: Bearer $API")
cu() { sleep 0.35; curl -s "${B[@]}" "$@"; }

echo "== Xác thực và phân quyền"
check "không mã bị từ chối" "$(code $D/manifest)" 401
check "mã sai bị từ chối" "$(code -H 'Authorization: Bearer sai' $D/manifest)" 401
check "mã tải file KHÔNG đọc được API dữ liệu" "$(code -H "Authorization: Bearer $UP" $D/manifest)" 403
check "mã API KHÔNG tải file lên được" "$(code "${B[@]}" -X POST -H 'X-File-Name: a.csv' -H 'X-Sha256: 0' -d x $H/ingest/v1/files)" 403
check "mã API không dùng được /ingest/v1/me" "$(code "${B[@]}" $H/ingest/v1/me)" 403
check "bộ dữ liệu không tồn tại" "$(code "${B[@]}" $H/data/v1/khong_co/manifest)" 404
check "tên bảng lạ / dò đường dẫn bị từ chối" "$(code "${B[@]}" "$D/tables/..%2f..%2ftokens")" 404
check "POST bị chặn" "$(code "${B[@]}" -X POST $D/manifest)" 405
check "mã API không vào được cổng quản trị" "$(code "${B[@]}" $H/quan-tri/api/tong-quan)" 401

echo "== Manifest và dữ liệu"
m=$(cu $D/manifest)
check "manifest có 10 bảng" "$(jget "len(d['tables'])" <<<"$m")" 10
check "manifest có phiên bản số" "$(jget "isinstance(d['version'], int) and d['version']>0" <<<"$m")" True
T=xd_chinh.ct_cuahangxangdau
check "ndjson: 231 dòng, mỗi dòng có _row_id" "$(cu "$D/tables/$T" | python3 -c "import sys,json; r=[json.loads(l) for l in sys.stdin]; print(len(r), all('_row_id' in x for x in r))")" "231 True"
check "json có total và rows" "$(cu "$D/tables/$T?format=json&limit=5" | jget "(d['total'], len(d['rows']))")" "(231, 5)"
check "offset hoạt động" "$(cu "$D/tables/$T?format=json&limit=5&offset=230" | jget "len(d['rows'])")" 1
check "csv có dòng tiêu đề + 231 dòng" "$(cu "$D/tables/$T?format=csv" | python3 -c "import sys,csv; print(len(list(csv.reader(sys.stdin))))")" 232
check "format lạ bị từ chối" "$(code "${B[@]}" "$D/tables/$T?format=xml")" 400
check "limit không phải số bị từ chối" "$(code "${B[@]}" "$D/tables/$T?limit=abc")" 400
check "KHÔNG lộ cột điện thoại/email (bảng có cột liên hệ)" "$(cu "$D/tables/xd_mo.tbl_mo_thongtin_cuahang_xangdau" | grep -ciE 'so_dien_thoai|email')" 0
check "manifest ghi rõ cột liên hệ đã bỏ" "$(jget "len(d['tables']['xd_mo.tbl_mo_thongtin_cuahang_xangdau']['contact_columns_excluded'])" <<<"$m")" 2

echo "== ETag: không đổi thì 304"
etag=$(curl -s -D - -o /dev/null "${B[@]}" "$D/tables/$T" | grep -i '^etag:' | tr -d '\r' | cut -d' ' -f2)
check "có ETag" "$([ -n "$etag" ] && echo co)" co
check "If-None-Match khớp -> 304 (không tải lại)" "$(code "${B[@]}" -H "If-None-Match: $etag" "$D/tables/$T")" 304
check "ETag khác -> 200" "$(code "${B[@]}" -H 'If-None-Match: "khac"' "$D/tables/$T")" 200

echo "== Chỉ phần thay đổi"
v=$(jget "d['version']" <<<"$m")
check "since = phiên bản hiện tại: không có thay đổi" "$(cu "$D/changes?since=$v" | jget "d['tables']")" "{}"
check "since = hiện tại-1: chỉ bảng đổi ở phiên bản cuối" "$(cu "$D/changes?since=$((v-1))" | jget "len(d['tables'])")" 1
check "since=0: có thay đổi của mọi bảng" "$(cu "$D/changes?since=0" | jget "len(d['tables'])")" 10
check "since=0: added của $T đủ 231 dòng" "$(cu "$D/changes?since=0" | jget "len(d['tables']['$T']['added'])")" 231
check "thiếu since bị từ chối" "$(code "${B[@]}" "$D/changes")" 400

echo "== Nhật ký và thu hồi"
check "ghi nhật ký có mã truy cập" "$(grep -c "\"token_id\": \"$API_ID\".*\"status\": \"served\"" data/ingest/access.log.jsonl | awk '{print ($1>0)}')" 1
check "thu hồi mã API" "$(code "${AUTH[@]}" "${POST[@]}" -d "{\"id\":\"$API_ID\"}" $H/quan-tri/api/ma/thu-hoi)" 200
check "mã đã thu hồi bị từ chối ngay" "$(code "${B[@]}" $D/manifest)" 403

echo "== Hạn mức theo mã"
codes=$(for i in $(seq 40); do curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $UP" $D/manifest; done | sort | uniq -c | tr -s ' ' | tr '\n' ';')
check "gọi dồn dập bị chặn 429 (hạn mức riêng cho mỗi mã)" "$(grep -c ' 429' <<<"$codes" | awk '{print ($1>0)}')" 1
revoke "$UP_ID"

echo; echo "Kết quả: $pass đạt, $fail lỗi"
[ "$fail" -eq 0 ]
