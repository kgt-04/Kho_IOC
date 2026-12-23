<#
  Nạp token analytics từ .env (biến CRAWL_TOKEN) vào kho token của đồng bộ định kỳ (data/sync/token.json), tương đương dán ở
  cổng quản trị gateway > tab Đồng bộ dữ liệu. KHÔNG in giá trị token, chỉ in hạn dùng.

    powershell -ExecutionPolicy Bypass -File scripts\tools\sync-dat-token.ps1

  Token sống khoảng 24 giờ: nạp trong khoảng 17:05 đến 17:30 thì phủ được cả lần 08:00 và 17:00 hôm sau.
  Cần container ioc-airflow đang chạy.
#>
$ErrorActionPreference = "Stop"
$repo = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$m = Select-String -Path (Join-Path $repo ".env") -Pattern '^CRAWL_TOKEN=(.+)$' | Select-Object -First 1
if (-not $m) { Write-Error "Chưa có CRAWL_TOKEN trong .env"; exit 1 }
$tok = $m.Matches[0].Groups[1].Value.Trim().Trim('"').Trim("'")
$py = 'import sys, json; from analytics_sync import api; api.save_token(token=sys.stdin.read().strip()); print(json.dumps(api.token_status(), ensure_ascii=False))'
$tok | docker exec -i -e PYTHONPATH=/opt/loader -w /opt/loader ioc-airflow /opt/venv/bin/python -c $py
if ($LASTEXITCODE -ne 0) { Write-Error "Không nạp được token (container ioc-airflow có chạy không?)"; exit 1 }
