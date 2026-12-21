#!/usr/bin/env bash
# Kiểm thử cổng quản trị gateway (/quan-tri/) đang chạy: xác thực, bảo vệ chéo trang, cấp/thu hồi mã thật, thống kê, hạn mức.
# Tạo 1 mã đơn vị thử rồi thu hồi (để lại 2 dòng nhật ký token_created/token_revoked).   bash scripts/tests/test-gateway-quan-tri.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
H=http://127.0.0.1:${GATEWAY_PORT:-8090}
S=https://127.0.0.1:${GATEWAY_HTTPS_PORT:-8490}
CA=infra/gateway/secrets/ca.crt
AUTH=(-u "ioc:$GATEWAY_UI_PASSWORD")
pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "  ĐẠT  $1"; pass=$((pass+1)); else echo "  LỖI  $1 (mong $3, được $2)"; fail=$((fail+1)); fi; }
code() { curl -s -o /dev/null -w '%{http_code}' -m 15 "$@"; }
jget() { python3 -c "import sys,json; d=json.load(sys.stdin); print($1)" 2>/dev/null; }
direct() { docker exec ioc-ingest-api wget -qS -O- "$@" http://127.0.0.1:8000/quan-tri/api/tong-quan 2>&1 || true; }   # gọi thẳng, bỏ qua Nginx
POST=(-X POST -H 'Content-Type: application/json' -H 'X-Quan-Tri: 1')

echo "== Xác thực (luôn hỏi mật khẩu)"
check "HTTP 127.0.0.1 không mật khẩu bị từ chối" "$(code $H/quan-tri/)" 401
check "HTTPS không mật khẩu bị từ chối" "$(code --cacert $CA $S/quan-tri/)" 401
check "sai mật khẩu bị từ chối" "$(code -u ioc:sai $H/quan-tri/)" 401
check "API không mật khẩu bị từ chối" "$(code $H/quan-tri/api/tong-quan)" 401
check "đúng mật khẩu vào được trang" "$(code "${AUTH[@]}" $H/quan-tri/)" 200
check "đúng mật khẩu qua HTTPS" "$(code "${AUTH[@]}" --cacert $CA $S/quan-tri/)" 200
check "/quan-tri chuyển hướng về /quan-tri/" "$(code "${AUTH[@]}" $H/quan-tri)" 301
check "app.js và style.css phục vụ được" "$(code "${AUTH[@]}" $H/quan-tri/app.js)$(code "${AUTH[@]}" $H/quan-tri/style.css)" 200200
check "trang không gán innerHTML (chống chèn mã)" "$(grep -cE '\.innerHTML|insertAdjacentHTML' src/ingest_api/admin_page/app.js)" 0

echo "== Không đi vòng qua gateway được"
check "gọi thẳng ingest-api không có khóa nội bộ bị từ chối" "$(direct | grep -c 'HTTP/1.0 403' | sed 's/^[1-9].*/403/')" 403
check "khóa nội bộ sai bị từ chối" "$(direct --header='X-Admin-Key: sai' | grep -c 'HTTP/1.0 403' | sed 's/^[1-9].*/403/')" 403
check "X-Admin-Key giả của client bị Nginx ghi đè bằng khóa thật (vẫn 200, không thể tự chọn khóa)" "$(code "${AUTH[@]}" -H 'X-Admin-Key: sai' $H/quan-tri/api/tong-quan)" 200
check "X-Remote-User giả của client bị ghi đè (nhật ký ghi đúng người đăng nhập)" "$(curl -s "${AUTH[@]}" -H 'X-Remote-User: ke-gian' $H/quan-tri/api/tong-quan >/dev/null; grep -c ke-gian data/ingest/access.log.jsonl)" 0
check "PUT bị chặn" "$(code "${AUTH[@]}" -X PUT $H/quan-tri/api/ma/tao)" 405
check "DELETE bị chặn" "$(code "${AUTH[@]}" -X DELETE $H/quan-tri/api/tong-quan)" 405

echo "== Bảo vệ thao tác ghi (chống gửi chéo trang)"
check "POST thiếu X-Quan-Tri bị từ chối" "$(code "${AUTH[@]}" -X POST -H 'Content-Type: application/json' -d '{"nguon":"demo","don_vi":"x"}' $H/quan-tri/api/ma/tao)" 403
check "POST sai Content-Type bị từ chối" "$(code "${AUTH[@]}" -X POST -H 'X-Quan-Tri: 1' -H 'Content-Type: text/plain' -d '{}' $H/quan-tri/api/ma/tao)" 403
check "nguồn không có hợp đồng bị từ chối" "$(code "${AUTH[@]}" "${POST[@]}" -d '{"nguon":"khong_co","don_vi":"x"}' $H/quan-tri/api/ma/tao)" 400
check "nguồn viết hoa / ký tự lạ bị từ chối" "$(code "${AUTH[@]}" "${POST[@]}" -d '{"nguon":"../demo","don_vi":"x"}' $H/quan-tri/api/ma/tao)" 400
check "tên đơn vị rỗng bị từ chối" "$(code "${AUTH[@]}" "${POST[@]}" -d '{"nguon":"demo","don_vi":"  "}' $H/quan-tri/api/ma/tao)" 400
check "JSON hỏng bị từ chối" "$(code "${AUTH[@]}" "${POST[@]}" -d 'khong-phai-json' $H/quan-tri/api/ma/tao)" 400
check "thu hồi mã không tồn tại" "$(code "${AUTH[@]}" "${POST[@]}" -d '{"id":"00000000"}' $H/quan-tri/api/ma/thu-hoi)" 404

echo "== Cấp và thu hồi mã thật"
before=$(curl -s "${AUTH[@]}" $H/quan-tri/api/tong-quan | jget "sum(1 for u in d['don_vi'] if not u['thu_hoi'])")
resp=$(curl -s "${AUTH[@]}" "${POST[@]}" -d '{"nguon":"demo","don_vi":"KIEM THU QUAN TRI"}' $H/quan-tri/api/ma/tao)
id=$(jget "d['id']" <<<"$resp"); tok=$(jget "d['ma_kich_hoat']" <<<"$resp")
check "cấp mã trả id và mã" "$([ -n "$id" ] && [ "${tok:0:4}" = ioc_ ] && echo co)" co
check "mã mới dùng được ở /ingest/v1/me" "$(code -H "Authorization: Bearer $tok" $H/ingest/v1/me)" 200
check "mã mới hiện trong danh sách" "$(curl -s "${AUTH[@]}" $H/quan-tri/api/tong-quan | jget "sum(1 for u in d['don_vi'] if u['id']=='$id' and not u['thu_hoi'])")" 1
check "số mã hiệu lực tăng 1" "$(curl -s "${AUTH[@]}" $H/quan-tri/api/tong-quan | jget "sum(1 for u in d['don_vi'] if not u['thu_hoi']) - $before")" 1
check "thu hồi thành công" "$(code "${AUTH[@]}" "${POST[@]}" -d "{\"id\":\"$id\"}" $H/quan-tri/api/ma/thu-hoi)" 200
check "mã đã thu hồi bị từ chối ngay (403)" "$(code -H "Authorization: Bearer $tok" $H/ingest/v1/me)" 403
check "nhật ký ghi người thao tác" "$(grep -c "\"token_id\": \"$id\".*\"actor\": \"ioc\"" data/ingest/access.log.jsonl)" 2
check "mã không lưu dạng gốc trong tokens.json" "$(grep -c "$tok" data/ingest/tokens.json)" 0

echo "== Thống kê, hạn mức, tình trạng"
for i in 1 2 3; do curl -s -o /dev/null "${AUTH[@]}" $H/quan-tri/api/tong-quan; done
sleep 1
traffic=$(curl -s "${AUTH[@]}" "$H/quan-tri/api/luu-luong?gio=24")
check "có nhật ký lưu lượng" "$(jget "d['co_nhat_ky']" <<<"$traffic")" True
check "thống kê đếm được route quan-tri" "$(jget "d['theo_route'].get('quan-tri',0) > 0" <<<"$traffic")" True
check "độ trễ p95 là số" "$(jget "isinstance(d['do_tre_p95_ms'], int)" <<<"$traffic")" True
lim=$(curl -s "${AUTH[@]}" $H/quan-tri/api/han-muc)
check "hạn mức /ingest/ có vùng token_ingest" "$(jget "[r for r in d['route'] if r['duong_dan']=='/ingest/'][0]['han_muc'][1]['vung']" <<<"$lim")" token_ingest
check "/quan-tri/ luôn hỏi mật khẩu" "$(jget "[r for r in d['route'] if r['duong_dan']=='/quan-tri/'][0]['mat_khau']" <<<"$lim")" True
check "đọc được số kết nối tối đa mỗi IP" "$(jget "d['ket_noi_toi_da_moi_ip']" <<<"$lim")" 40
hl=$(curl -s "${AUTH[@]}" $H/quan-tri/api/tinh-trang)
check "tình trạng: ingest-api nối được" "$(jget "[c['ok'] for c in d['thanh_phan'] if 'ingest-api' in c['ten']][0]" <<<"$hl")" True
check "tình trạng: gateway nối được DB nguồn" "$(jget "[c['ok'] for c in d['thanh_phan'] if 'DB nguồn' in c['ten']][0]" <<<"$hl")" True

echo; echo "Kết quả: $pass đạt, $fail lỗi"
[ "$fail" -eq 0 ]
