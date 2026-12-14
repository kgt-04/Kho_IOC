& {
# Chay boi mo-cac-trang-edge.sh qua stdin (ASCII). Mo Edge (ho so rieng ioc-edge) va dang nhap cac trang trong $env:IOC_LOGINS.
$ErrorActionPreference = 'Stop'
$port = 9333
$base = "http://127.0.0.1:$port"
$sites = $env:IOC_LOGINS | ConvertFrom-Json

function Test-Port { try { Invoke-RestMethod "$base/json/version" -TimeoutSec 3 | Out-Null; $true } catch { $false } }
if (-not (Test-Port)) {
  $edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
  $profileDir = Join-Path $env:LOCALAPPDATA 'ioc-edge'
  Start-Process $edge -ArgumentList @("--remote-debugging-port=$port", "--user-data-dir=`"$profileDir`"", '--no-first-run', '--no-default-browser-check', "--ignore-certificate-errors-spki-list=$($env:IOC_SPKI)", 'about:blank')
  foreach ($i in 1..40) { if (Test-Port) { break }; Start-Sleep -Milliseconds 500 }
  if (-not (Test-Port)) { Write-Output 'LOI: khong mo duoc cong dieu khien cua Edge'; return }
}

function Invoke-Js($tab, $expr) {
  $ws = New-Object Net.WebSockets.ClientWebSocket
  try {
    $ws.ConnectAsync([Uri]$tab.webSocketDebuggerUrl, [Threading.CancellationToken]::None).Wait()
    $json = @{ id = 1; method = 'Runtime.evaluate'; params = @{ expression = $expr; returnByValue = $true } } | ConvertTo-Json -Depth 5 -Compress
    $b = [Text.Encoding]::UTF8.GetBytes($json)
    $ws.SendAsync([ArraySegment[byte]]::new($b), 'Text', $true, [Threading.CancellationToken]::None).Wait()
    $ms = New-Object IO.MemoryStream
    do {
      $buf = New-Object byte[] 65536
      $t = $ws.ReceiveAsync([ArraySegment[byte]]::new($buf), [Threading.CancellationToken]::None)
      if (-not $t.Wait(10000)) { return $null }
      $ms.Write($buf, 0, $t.Result.Count)
    } while (-not $t.Result.EndOfMessage)
    return ([Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json).result.result.value
  } catch { return $null } finally { $ws.Dispose() }
}

$hasBox = "!!document.querySelector('input[type=password]')"
$fill = @'
((user, pass) => {
  const box = document.querySelector('input[type=password]');
  const name = document.querySelector('input#username, input[name=username], input#email, input[name=email], input[type=email], input[type=text]');
  if (!box || !name) return 'khong-du-o-nhap';
  const set = (el, v) => { Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(el, v); el.dispatchEvent(new Event('input', {bubbles: true})); el.dispatchEvent(new Event('change', {bubbles: true})); };
  set(name, user); set(box, pass);
  const form = box.closest('form');
  const btn = (form || document).querySelector('button[type=submit], input[type=submit]') || [...document.querySelectorAll('button')].find(b => /log ?in|sign ?in/i.test(b.textContent));
  setTimeout(() => btn ? btn.click() : form.requestSubmit(), 300);
  return 'da-gui';
})
'@

foreach ($s in $sites) {
  try {
    $authority = ([Uri]$s.url).Authority
    $tab = (Invoke-RestMethod "$base/json/list") | ForEach-Object { $_ } | Where-Object { $_.type -eq 'page' -and $_.url -like "*$authority*" } | Select-Object -First 1
    if (-not $tab) { $tab = Invoke-RestMethod -Method Put "$base/json/new?$($s.url)" }
    if (-not $s.user) { Write-Output "$($s.name): da mo"; continue }
    Invoke-RestMethod "$base/json/activate/$($tab.id)" | Out-Null   # tab nen bi Edge lam cham: dua len truoc roi moi doi
    $form = $false
    foreach ($i in 1..16) { Start-Sleep -Milliseconds 700; if (Invoke-Js $tab $hasBox) { $form = $true; break } }
    if (-not $form) { Write-Output "$($s.name): da dang nhap san (khong thay o mat khau)"; continue }
    Start-Sleep -Milliseconds 800
    $r = Invoke-Js $tab "$fill($(ConvertTo-Json ([string]$s.user)), $(ConvertTo-Json ([string]$s.pass)))"
    if ($r -ne 'da-gui') { Write-Output "$($s.name): CHUA dang nhap ($r)"; continue }
    $ok = $false
    foreach ($i in 1..20) { Start-Sleep -Milliseconds 700; if ((Invoke-Js $tab $hasBox) -eq $false) { $ok = $true; break } }
    if (-not $ok) { Write-Output "$($s.name): CHUA dang nhap (van con o mat khau)"; continue }
    if ($s.after) { Start-Sleep -Seconds 2; Invoke-Js $tab "location.href = $(ConvertTo-Json ([string]$s.after))" | Out-Null }
    Write-Output "$($s.name): da dang nhap"
  } catch { Write-Output "$($s.name): LOI $($_.Exception.Message)" }
}
}

