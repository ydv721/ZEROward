$ErrorActionPreference = 'Stop'
$stateFile = Join-Path $env:LOCALAPPDATA 'ZEROwardLocal\server-process.json'
$nodeExe = Join-Path $PSScriptRoot 'runtime\node.exe'
$serverPath = Join-Path $PSScriptRoot 'app\src\server.mjs'
if (!(Test-Path -LiteralPath $stateFile)) { return }
try {
    $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    if ($state.pid -is [int] -or $state.pid -is [long]) {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId = $($state.pid)" -ErrorAction Stop
        if ($p -and $p.ExecutablePath -ieq $nodeExe -and $p.CommandLine -and
            $p.CommandLine.IndexOf($serverPath, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            Stop-Process -Id $state.pid -ErrorAction Stop
            Wait-Process -Id $state.pid -Timeout 10 -ErrorAction SilentlyContinue
        }
    }
    Remove-Item -LiteralPath $stateFile -Force
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
