<#
  Mở cổng 8491 (API dữ liệu /data/v1, chỉ đọc, cần mã Bearer) cho máy khác trong mạng LAN công ty. CẦN QUYỀN ADMIN, chạy MỘT LẦN trên máy chạy hệ thống.

    # Mở PowerShell bằng "Run as administrator" rồi:
    powershell -ExecutionPolicy Bypass -File scripts\setup\mo-cong-lan-8491.ps1
    # Hoặc chỉ định dải IP được phép (mặc định: dải mạng LAN của chính máy này, tự tính từ IP và độ dài mạng):
    powershell -ExecutionPolicy Bypass -File scripts\setup\mo-cong-lan-8491.ps1 -RemoteAddress <dải CIDR, ví dụ 192.168.1.0/24>
    # Gỡ lại:
    powershell -ExecutionPolicy Bypass -File scripts\setup\mo-cong-lan-8491.ps1 -Remove

  Chỉ cổng 8491 (chỉ phục vụ /data/v1/, không có quản trị) và chỉ cho dải IP khai báo, chỉ trên profile mạng Domain/Private. Không đụng cổng nào khác.
#>
param([string]$RemoteAddress = "", [switch]$Remove)
$ErrorActionPreference = "Stop"
$name = "IOC data API 8491 (LAN)"
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Write-Error "Cần chạy PowerShell bằng quyền Administrator (Run as administrator)."; exit 1 }
if (-not $RemoteAddress -and -not $Remove) { $a = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch '^(127|169\.254)' -and $_.InterfaceAlias -notmatch 'vEthernet|WSL|Loopback|Docker' } | Select-Object -First 1; $b = [BitConverter]::GetBytes([uint32](([math]::Pow(2,32)-1) -bxor ([math]::Pow(2,32-$a.PrefixLength)-1))); [Array]::Reverse($b); $ip = [Net.IPAddress]::Parse($a.IPAddress).GetAddressBytes(); $RemoteAddress = (0..3 | ForEach-Object { $ip[$_] -band $b[$_] }) -join '.'; $RemoteAddress += "/$($a.PrefixLength)" }
Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
if ($Remove) { Write-Host "Đã gỡ rule '$name'."; exit 0 }
New-NetFirewallRule -DisplayName $name -Direction Inbound -Protocol TCP -LocalPort 8491 -Action Allow -RemoteAddress $RemoteAddress -Profile Domain,Private | Out-Null
Write-Host "Đã mở TCP 8491 cho $RemoteAddress (profile Domain, Private)."
Write-Host "Kiểm tra từ máy khác: curl.exe -k https://<IP máy này>:8491/health   (trả 'ok')"
