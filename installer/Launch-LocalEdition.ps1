param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
$port = 5190
$nodeExe = Join-Path $PSScriptRoot 'runtime\node.exe'
$serverPath = Join-Path $PSScriptRoot 'app\src\server.mjs'
$url = "http://127.0.0.1:$port/"
$stateDir = Join-Path $env:LOCALAPPDATA 'ZEROwardLocal'
$stateFile = Join-Path $stateDir 'server-process.json'
New-Item -ItemType Directory -Force -Path $stateDir | Out-Null
function Is-Owned($ownerPid) {
    $p = Get-CimInstance Win32_Process -Filter "ProcessId = $ownerPid" -ErrorAction SilentlyContinue
    return ($null -ne $p -and $p.ExecutablePath -ieq $nodeExe -and
        $p.CommandLine -and $p.CommandLine.IndexOf($serverPath, [StringComparison]::OrdinalIgnoreCase) -ge 0)
}
try {
    if (!(Test-Path -LiteralPath $nodeExe) -or !(Test-Path -LiteralPath $serverPath)) {
        throw 'Installed ZEROward Local files are missing. Reinstall the package.'
    }
    $listeners = @(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
    if ($listeners.Count -gt 0) {
        if (@($listeners | Where-Object { !(Is-Owned $_.OwningProcess) }).Count -gt 0) {
            throw "Port $port is used by another app. ZEROward Local will not stop that process."
        }
        @{pid=[int]$listeners[0].OwningProcess; serverPath=$serverPath; nodeExe=$nodeExe} | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
    } else {
        $env:ZERO_PORT = [string]$port
        $proc = Start-Process -FilePath $nodeExe -ArgumentList ('"' + $serverPath + '"') -WorkingDirectory (Join-Path $PSScriptRoot 'app') -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $stateDir 'server-out.log') -RedirectStandardError (Join-Path $stateDir 'server-error.log')
        @{pid=$proc.Id; serverPath=$serverPath; nodeExe=$nodeExe} | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
    }
    $ready = $false
    for ($i=0; $i -lt 30; $i++) {
        try {
            $health = Invoke-RestMethod -Uri ($url + 'api/health') -TimeoutSec 2 -ErrorAction Stop
            if ($health.ok -eq $true -and $health.edition -eq 'ZEROward Local') {$ready = $true; break}
        } catch {}
        Start-Sleep -Milliseconds 300
    }
    if (!$ready) { throw "ZEROward Local did not respond. Check $stateDir\server-error.log." }
    if (!$NoBrowser) { Start-Process $url }
} catch {
    if ($NoBrowser) { throw }
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'ZEROward Local', 'OK', 'Warning') | Out-Null
    exit 1
}
