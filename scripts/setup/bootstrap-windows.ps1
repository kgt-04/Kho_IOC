# Bootstrap UAT Lakehouse tren Windows (Docker Desktop + WSL2). Chay: powershell -ExecutionPolicy Bypass -File scripts\setup\bootstrap-windows.ps1
# Idempotent: chay lai nhieu lan an toan. Khong in mat khau.
param([int]$WslMemoryGB = 11, [switch]$SkipUp)
$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path "$PSScriptRoot\..\..")

function Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }

Step 'Kiem tra Docker'
docker info --format '{{.MemTotal}}' | ForEach-Object { Write-Host ("Docker thay RAM: {0:N1} GB" -f ([double]$_/1GB)) }

Step 'Chong CRLF (script .sh hong khi clone tren Windows)'
git config core.autocrlf false
$bad = Get-ChildItem -Recurse -Include *.sh,*.py,*.sql,*.conf,*.properties -File -Exclude .venv |
  Where-Object { $_.FullName -notmatch '\\(\.venv|\.git|node_modules)\\' } |
  Where-Object { (Get-Content $_.FullName -Raw) -match "`r`n" }
if ($bad) { Write-Host "Phat hien $($bad.Count) file CRLF -> chuyen sang LF"
  foreach ($f in $bad) { $t = (Get-Content $f.FullName -Raw) -replace "`r`n","`n"; [IO.File]::WriteAllText($f.FullName, $t, (New-Object Text.UTF8Encoding $false)) } }

Step '.wslconfig (RAM cho WSL2/Docker)'
$cfg = "$env:USERPROFILE\.wslconfig"
if (-not (Test-Path $cfg)) {
  "[wsl2]`nmemory=${WslMemoryGB}GB`nswap=4GB`nprocessors=12`n[experimental]`nautoMemoryReclaim=gradual`n" | Set-Content $cfg -Encoding ascii
  Write-Host "Da tao $cfg. Can 'wsl --shutdown' roi mo lai Docker Desktop de ap dung." -ForegroundColor Yellow
} else { Write-Host '.wslconfig da co, giu nguyen' }

Step '.env'
if (-not (Test-Path .env)) {
  Copy-Item .env.example .env
  $rnd = { -join ((48..57 + 97..122) | Get-Random -Count 24 | ForEach-Object { [char]$_ }) }
  $lines = Get-Content .env | ForEach-Object {
    if ($_ -match '^(\w+)=(change_me\w*|your_\w+)') { "$($Matches[1])=$(& $rnd)" } else { $_ -replace '\s+#.*$','' } }
  # Fernet key: base64 32 byte
  $b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
  $lines = $lines | ForEach-Object { if ($_ -match '^AIRFLOW_FERNET_KEY=') { 'AIRFLOW_FERNET_KEY=' + [Convert]::ToBase64String($b).Replace('+','-').Replace('/','_') } else { $_ } }
  $lines | Set-Content .env -Encoding ascii
  Write-Host 'Da sinh .env voi mat khau ngau nhien. Dien IOT_PARTNER_KEY / CAM_* thu cong neu can.' -ForegroundColor Yellow
} else { Write-Host '.env da co, giu nguyen' }

Step 'Secrets Trino + gateway (chay trong container, khong can Python tren Windows)'
$root = (Get-Location).Path
docker run --rm -v "${root}:/w" -w /w --env-file .env python:3.12-alpine sh -c "pip install -q bcrypt && python scripts/setup/generate-trino-secrets.py && chown -R 1000:1000 infra/trino/secrets"
if (Test-Path scripts\setup\generate-gateway-certs.sh) {
  docker run --rm -v "${root}:/w" -w /w --env-file .env alpine sh -c "apk add -q openssl apache2-utils && sh scripts/setup/generate-gateway-certs.sh"
}

if ($SkipUp) { Step 'Bo qua khoi dong (-SkipUp)'; return }

Step 'Khoi dong stack'
docker compose --env-file .env --profile lakehouse --profile orchestration --profile bi --profile cdc up -d --build
docker compose ps --format 'table {{.Name}}\t{{.Status}}'
Write-Host "Xong. Nap dump va chay DAG: xem docs/guides/runbook_uat_restore.md" -ForegroundColor Green
