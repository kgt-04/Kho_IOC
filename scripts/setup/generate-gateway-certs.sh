#!/usr/bin/env bash
# Sinh chứng chỉ HTTPS và mật khẩu cho gateway vào infra/gateway/secrets/ (không commit).
#   bash scripts/setup/generate-gateway-certs.sh                       # cho localhost, 127.0.0.1
#   bash scripts/setup/generate-gateway-certs.sh ioc.laocai.local 10.1.2.3   # thêm tên/IP máy chủ
# CA riêng chỉ tạo lần đầu (giữ lại để máy đơn vị không phải cài lại); chứng chỉ máy chủ cấp lại mỗi lần chạy (825 ngày).
# Máy đơn vị tin cổng bằng file ca.crt (tool thu thập: --ca ca.crt). Môi trường thật nên thay bằng chứng chỉ do CA công cấp.
set -euo pipefail
cd "$(dirname "$0")/../.."
D=infra/gateway/secrets
mkdir -p "$D"

if [ ! -f "$D/ca.key" ]; then
  openssl req -x509 -newkey rsa:3072 -nodes -days 3650 -subj "/CN=IOC Lao Cai Gateway CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -keyout "$D/ca.key" -out "$D/ca.crt" 2>/dev/null
  chmod 600 "$D/ca.key"; echo "tạo CA mới: $D/ca.crt"
fi

san="DNS:localhost,IP:127.0.0.1"
for h in "$@"; do
  if [[ $h =~ ^[0-9.]+$ ]]; then san+=",IP:$h"; else san+=",DNS:$h"; fi
done
tmp=$(mktemp)
openssl req -newkey rsa:2048 -nodes -subj "/CN=ioc-gateway" -keyout "$D/server.key" -out "$tmp" 2>/dev/null
openssl x509 -req -in "$tmp" -CA "$D/ca.crt" -CAkey "$D/ca.key" -CAcreateserial -days 825 -out "$D/server.crt" \
  -extfile <(printf 'subjectAltName=%s\nextendedKeyUsage=serverAuth\nbasicConstraints=CA:FALSE\n' "$san") 2>/dev/null
rm -f "$tmp"; chmod 600 "$D/server.key"; chmod 644 "$D/server.crt" "$D/ca.crt"
echo "chứng chỉ máy chủ cho: $san"

# Mật khẩu xem trang tình trạng / video qua HTTPS (user: ioc). Lấy từ .env, chưa có thì sinh và ghi vào .env.
pw=$(grep -E '^GATEWAY_UI_PASSWORD=' .env 2>/dev/null | cut -d= -f2- || true)
if [ -z "$pw" ]; then
  pw=$(openssl rand -hex 12)
  printf '\n# Mật khẩu user "ioc" của gateway (trang tình trạng, video qua HTTPS)\nGATEWAY_UI_PASSWORD=%s\n' "$pw" >> .env
  echo "đã sinh GATEWAY_UI_PASSWORD vào .env"
fi
printf 'ioc:%s\n' "$(printf '%s' "$pw" | openssl passwd -apr1 -stdin)" > "$D/htpasswd"
chmod 644 "$D/htpasswd"
echo 'include /etc/nginx/https-server.conf;' > "$D/enable-https.conf"
# Cổng HTTPS thứ hai CHỈ có /data/v1/ (host :8491): cổng nên mở ra ngoài, không kèm trang quản trị/tình trạng/upload như :8490.
echo 'include /etc/nginx/https-data-server.conf;' > "$D/enable-https-data.conf"

# Khóa nội bộ giữa Nginx và ingest-api cho cổng quản trị /quan-tri/ (giữ nguyên nếu đã có). Nginx gắn header X-Admin-Key,
# ingest-api so với ADMIN_PROXY_KEY trong .env: container khác trong mạng docker không có khóa thì không gọi thẳng được.
key=$(grep -E '^ADMIN_PROXY_KEY=' .env 2>/dev/null | cut -d= -f2- || true)
if [ -z "$key" ]; then
  key=$(openssl rand -hex 24)
  printf '\n# Khóa nội bộ Nginx -> ingest-api cho cổng quản trị gateway (/quan-tri/)\nADMIN_PROXY_KEY=%s\n' "$key" >> .env
  echo "đã sinh ADMIN_PROXY_KEY vào .env"
fi
printf 'proxy_set_header X-Admin-Key "%s";\n' "$key" > "$D/admin-proxy.conf"
chmod 644 "$D/admin-proxy.conf"
mkdir -p data/gateway-log && chmod 777 data/gateway-log
echo "xong. Áp dụng: docker compose --profile lakehouse up -d --no-deps gateway ingest-api   (cổng quản trị: https://127.0.0.1:${GATEWAY_HTTPS_PORT:-8490}/quan-tri/)"
