#!/usr/bin/env bash
# Kiểm thử gateway đang chạy (HTTP 127.0.0.1:8090, HTTPS :8490). Tạo 1 mã đơn vị thử rồi thu hồi.
#   bash scripts/tests/test-gateway.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
set -a; . ./.env; set +a
H=http://127.0.0.1:${GATEWAY_PORT:-8090}
S=https://127.0.0.1:${GATEWAY_HTTPS_PORT:-8490}
CA=infra/gateway/secrets/ca.crt
pass=0; fail=0
check() { if [ "$2" = "$3" ]; then echo "  ĐẠT  $1"; pass=$((pass+1)); else echo "  LỖI  $1 (mong $3, được $2)"; fail=$((fail+1)); fi; }
code() { curl -s -o /dev/null -w '%{http_code}' -m 15 "$@"; }

echo "== Cơ bản"
check "health qua HTTP" "$(code $H/health)" 200
check "health qua HTTPS, tin đúng CA" "$(code --cacert $CA $S/health)" 200
check "HTTPS không tin CA thì bị từ chối" "$(curl -s -o /dev/null -m 10 $S/health; echo $?)" 60
check "TLS 1.1 bị từ chối" "$(curl -s -o /dev/null -m 10 --cacert $CA --tlsv1.1 --tls-max 1.1 $S/health && echo nhan || echo tu-choi)" tu-choi
check "đường dẫn lạ trả 404" "$(code $H/khong-co)" 404
check "lỗi trả JSON có lý do" "$(curl -s -m 10 $H/khong-co | grep -c '"reason"')" 1
check "API đối tác KHÔNG mở ra ngoài" "$(code $H/iot-partner/x)" 404
check "số liệu nội bộ KHÔNG mở ra ngoài" "$(code $H/nginx-status)" 404

echo "== Header"
hdr=$(curl -s -D - -o /dev/null -m 10 --cacert $CA $S/health)
check "có X-Content-Type-Options" "$(grep -ci 'x-content-type-options: nosniff' <<<"$hdr")" 1
check "có X-Request-ID" "$(grep -ci '^x-request-id:' <<<"$hdr")" 1
check "không lộ phiên bản Nginx" "$(grep -ciE '^server: nginx/[0-9]' <<<"$hdr")" 0

echo "== Xác thực"
check "ingest không có mã: 401" "$(code $H/ingest/v1/me)" 401
check "ingest mã sai: 401" "$(code -H 'Authorization: Bearer ioc_sai' $H/ingest/v1/me)" 401
out=$(python3 scripts/tools/ingest-token.py create --source demo --unit "KIEM THU GATEWAY")
tid=$(awk '/^id:/{print $2}' <<<"$out"); tok=$(grep -o 'ioc_[A-Za-z0-9_-]*' <<<"$out")
check "ingest mã đúng qua HTTPS: 200" "$(code --cacert $CA -H "Authorization: Bearer $tok" $S/ingest/v1/me)" 200
check "tool thu thập kết nối HTTPS bằng --ca" "$(IOC_TOKEN=$tok python3 tools/collector/ioc_collector.py --check --url $S --ca $CA --config /tmp/gw-test/config.json >/dev/null 2>&1; echo $?)" 0
check "trang tình trạng HTTPS không mật khẩu: 401" "$(code --cacert $CA $S/trang-thai/)" 401
check "trang tình trạng HTTPS sai mật khẩu: 401" "$(code --cacert $CA -u ioc:sai $S/trang-thai/)" 401
check "trang tình trạng HTTPS đúng mật khẩu: 200" "$(code --cacert $CA -u "ioc:$GATEWAY_UI_PASSWORD" $S/trang-thai/)" 200
check "trang tình trạng HTTP trên máy: 200" "$(code $H/trang-thai/)" 200
check "video HTTPS không mật khẩu: 401" "$(code --cacert $CA $S/video/kt1/index.m3u8)" 401

echo "== Chặn lạm dụng"
check "phương thức DELETE: 405" "$(code -X DELETE $H/ingest/v1/files)" 405
check "ghi vào trang tình trạng: 405" "$(code -X POST $H/trang-thai/)" 405
big=$(mktemp); truncate -s 27M "$big"
check "file 27 MB bị chặn: 413" "$(code -H "Authorization: Bearer $tok" --data-binary @"$big" $H/ingest/v1/files)" 413
rm -f "$big"
n429=$( (for i in $(seq 1 80); do curl -s -o /dev/null -w '%{http_code}\n' -m 15 -H "Authorization: Bearer $tok" $H/ingest/v1/me & done; wait) | grep -c 429)
check "gửi dồn dập thì có yêu cầu bị 429" "$([ "$n429" -gt 0 ] && echo co || echo khong)" co

python3 scripts/tools/ingest-token.py revoke "$tid" >/dev/null
sleep 3
check "mã đã thu hồi: 403" "$(code -H "Authorization: Bearer $tok" $H/ingest/v1/me)" 403

echo "== Nhật ký"
logs=$(docker logs --since 3m ioc-gateway 2>/dev/null)
check "nhật ký là JSON có request_id" "$([ "$(grep -c '"request_id":"' <<<"$logs")" -gt 5 ] && echo co || echo khong)" co
check "nhật ký KHÔNG chứa mã đơn vị" "$(grep -c "$tok" <<<"$logs")" 0
check "nhật ký KHÔNG chứa mật khẩu" "$(grep -c "$GATEWAY_UI_PASSWORD" <<<"$logs")" 0

echo; echo "Kết quả: $pass đạt, $fail lỗi"
[ "$fail" = 0 ]
