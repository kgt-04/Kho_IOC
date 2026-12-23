<#
  Đặt lịch Windows chạy đồng bộ NHẸ trạng thái vào OpenMetadata (scripts/tools/om-sync-live.sh) mỗi 15 phút, trong WSL Ubuntu.
  Cập nhật: trạng thái run của DAG Airflow, gateway, CDC (khoảng 10 giây). Kết quả dbt test KHÔNG nằm ở đây, chỉ cập nhật khi chạy om-sync-all.sh.

    powershell -ExecutionPolicy Bypass -File scripts\setup\om-live-task.ps1            # đặt lịch
    powershell -ExecutionPolicy Bypass -File scripts\setup\om-live-task.ps1 -Remove    # gỡ lịch

  Cần: stack đang chạy, WSL có ~/crawlvenv (python3 + pyyaml), .env có OM_ADMIN_PASSWORD và AIRFLOW_ADMIN_PASSWORD.
  Task chạy dưới tài khoản hiện tại, chỉ khi bạn đã đăng nhập; không cần quyền Administrator.
#>
param([int]$EveryMinutes = 15, [switch]$Remove, [string]$Distro = "Ubuntu")
$ErrorActionPreference = "Stop"
$name = "IOC-OpenMetadata-Live-Sync"
if ($Remove) { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue; "Đã gỡ $name"; return }

$repo = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$wslRepo = (wsl -d $Distro -e wslpath -a ($repo -replace '\\','/')).Trim()
$cmd = "export PATH=`$HOME/bin:`$HOME/crawlvenv/bin:`$PATH; cd '$wslRepo' && bash scripts/tools/om-sync-live.sh >> data/om-sync-live.log 2>&1"
$action = New-ScheduledTaskAction -Execute "wsl.exe" -Argument "-d $Distro -e bash -lc `"$cmd`""
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes $EveryMinutes)
$settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -StartWhenAvailable
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
"Đã đặt lịch '$name' mỗi $EveryMinutes phút. Log: data/om-sync-live.log. Gỡ: -Remove"
