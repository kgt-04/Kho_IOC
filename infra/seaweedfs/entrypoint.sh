#!/bin/sh
# Khởi động SeaweedFS (master + volume + filer + S3) cho dev.
# Khóa S3 lấy từ biến môi trường, ghi ra file tạm trong container (không lưu bí mật vào git).
set -eu

cat > /tmp/s3.json <<EOF
{
  "identities": [
    {
      "name": "lakehouse",
      "credentials": [{ "accessKey": "${S3_ACCESS_KEY}", "secretKey": "${S3_SECRET_KEY}" }],
      "actions": ["Admin", "Read", "List", "Tagging", "Write"]
    }
  ]
}
EOF

# volumeSizeLimitMB nhỏ để hợp máy dev; volume.max=0 = tự tính theo dung lượng đĩa trống.
exec weed server \
  -dir=/data \
  -ip=seaweedfs -ip.bind=0.0.0.0 \
  -master.volumeSizeLimitMB=1024 \
  -volume.max=0 \
  -filer \
  -s3 -s3.port=8333 -s3.config=/tmp/s3.json
