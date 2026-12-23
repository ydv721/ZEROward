# Install, start, check endpoints, stop, and uninstall on a disposable Windows runner.
$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'output\local\ZEROward-Local-Setup.exe'
$testRoot = Join-Path $env:TEMP ("ZEROward-Install-Test-" + [Guid]::NewGuid().ToString('N'))
$port = 5190
$url = "http://127.0.0.1:$port"
if (!(Test-Path -LiteralPath $exe)) { throw 'Installer has not been built.' }
if (@(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue).Count -gt 0) {
    throw 'Test port occupied, not stopping existing process.'
}
try {
    $args = @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/NOICONS',('/DIR="' + $testRoot + '"'))
    $install = Start-Process -FilePath $exe -ArgumentList $args -Wait -PassThru
    if ($install.ExitCode -ne 0) { throw "Installation failed: $($install.ExitCode)" }
    $node = Join-Path $testRoot 'runtime\node.exe'
    if (!(Test-Path -LiteralPath $node)) { throw 'Bundled Node.js missing.' }
    $launch = Join-Path $testRoot 'Launch-LocalEdition.ps1'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $launch -NoBrowser
    if ($LASTEXITCODE -ne 0) { throw 'Installed launcher failed.' }
    $health = Invoke-RestMethod -Uri "$url/api/health" -TimeoutSec 15
    if ($health.edition -ne 'ZEROward Local') { throw 'Wrong server edition.' }
    $page = Invoke-WebRequest -Uri "$url/" -UseBasicParsing -TimeoutSec 15
    if ($page.StatusCode -ne 200 -or $page.Content -notmatch 'ZEROward Local') { throw 'Installed UI unavailable.' }
    $pc = Invoke-RestMethod -Uri "$url/api/pc/status" -TimeoutSec 20
    if (!$pc.ok -or $pc.data.mode -ne 'local' -or $pc.data.metrics.memory.status -ne 'ok') { throw 'PC diagnostics contract failed.' }
    $security = Invoke-RestMethod -Uri "$url/api/pc/security-status" -TimeoutSec 20
    if (!$security.ok -or $security.data.mode -ne 'local' -or !$security.data.defender) { throw 'Windows diagnostics contract failed.' }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $testRoot 'Stop-LocalEdition.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'Installed stop script failed.' }
    $stopped=$false
    for ($i=0; $i -lt 20; $i++) {
        if (@(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue).Count -eq 0) { $stopped=$true; break }
        Start-Sleep -Milliseconds 300
    }
    if (!$stopped) { throw 'Server still listening after stop.' }
    $uninstaller = Get-ChildItem -LiteralPath $testRoot -Filter 'unins*.exe' | Select-Object -First 1
    if (!$uninstaller) { throw 'Uninstaller missing.' }
    $uninstall = Start-Process -FilePath $uninstaller.FullName -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -Wait -PassThru
    if ($uninstall.ExitCode -ne 0) { throw "Uninstall failed: $($uninstall.ExitCode)" }
    if (Test-Path -LiteralPath $node) { throw 'Bundled Node still present after uninstall.' }
    Write-Host 'Windows installer: installation, local API launch, stop and removal passed.'
} finally {
    if (Test-Path -LiteralPath (Join-Path $testRoot 'Stop-LocalEdition.ps1')) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $testRoot 'Stop-LocalEdition.ps1') | Out-Null
    }
}
