# Build a Windows x64 installer from a strict local-edition allowlist.
# This does not copy ALEPH coursework, vendor modules, credentials or settings.
param([string]$ProjectRoot = (Split-Path -Parent $PSScriptRoot), [string]$IsccExe = '')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$version = '0.1.0'
$nodeVersion = '24.24.0'
$nodeArchive = "node-v$nodeVersion-win-x64.zip"
$expectedHash = '97cde0e6f2bfc44422cdb37ea507ca06f257b8bd70852ee532d44684e46561fc'
$build = Join-Path $PSScriptRoot 'build'
$stage = Join-Path $build 'local-stage'
$download = Join-Path $build 'node-download'
$output = Join-Path $PSScriptRoot 'output\local'
$bundle = Join-Path $build 'local-bundle'
$runtime = Join-Path $stage 'runtime'
$nodeRoot = Join-Path $download "node-v$nodeVersion-win-x64"

if (!$IsccExe) {
    $paths = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if ($base) {
            $paths += Join-Path $base 'Inno Setup 6\ISCC.exe'
            $paths += Join-Path $base 'Inno Setup 7\ISCC.exe'
        }
    }
    $IsccExe = $paths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (!$IsccExe -or !(Test-Path -LiteralPath $IsccExe)) { throw 'Inno Setup 6.5+ is required on the build PC. Install it from jrsoftware.org.' }
foreach ($dir in @($stage,$download,$bundle)) {
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}
New-Item -ItemType Directory -Path $output,$runtime -Force | Out-Null
$archive = Join-Path $download $nodeArchive
Write-Host "Downloading official Node.js $nodeVersion x64 runtime ..."
Invoke-WebRequest -Uri "https://nodejs.org/dist/v$nodeVersion/$nodeArchive" -OutFile $archive -UseBasicParsing
$actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash.ToLowerInvariant()
if ($actualHash -ne $expectedHash) { throw 'Node.js archive SHA-256 mismatch.' }
Expand-Archive -LiteralPath $archive -DestinationPath $download
Copy-Item -LiteralPath (Join-Path $nodeRoot 'node.exe') -Destination $runtime
Copy-Item -LiteralPath (Join-Path $nodeRoot 'LICENSE') -Destination (Join-Path $runtime 'NODE-LICENSE.txt')
$node = Join-Path $runtime 'node.exe'
if ((& $node -p process.platform) -ne 'win32' -or
    (& $node -p process.arch) -ne 'x64' -or
    (& $node --version) -ne "v$nodeVersion") { throw 'Unexpected runtime platform or version.' }

# Explicit file allowlist; no recursive checkout or user directories in the distribution.
$copy = @{
    'distribution\src\server.mjs' = 'app\src\server.mjs'
    'distribution\public\index.html' = 'app\public\index.html'
    'distribution\public\style.css' = 'app\public\style.css'
    'distribution\public\app.js' = 'app\public\app.js'
    'on-client\src\pc\metrics.mjs' = 'app\src\pc\metrics.mjs'
    'on-client\src\pc\security-readonly.mjs' = 'app\src\pc\security-readonly.mjs'
    'installer\Launch-LocalEdition.ps1' = 'Launch-LocalEdition.ps1'
    'installer\Stop-LocalEdition.ps1' = 'Stop-LocalEdition.ps1'
    'distribution\INSTALL.txt' = 'README.txt'
}
foreach ($from in $copy.Keys) {
    $source = Join-Path $ProjectRoot $from
    $destination = Join-Path $stage $copy[$from]
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing allowed source: $from" }
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Copy-Item -LiteralPath $source -Destination $destination
}
foreach ($f in @('app\src\server.mjs','app\public\app.js','app\src\pc\metrics.mjs','app\src\pc\security-readonly.mjs')) {
    & (Join-Path $runtime 'node.exe') --check (Join-Path $stage $f)
    if ($LASTEXITCODE -ne 0) { throw "Syntax check failed: $f" }
}
& $IsccExe (Join-Path $PSScriptRoot 'LocalEdition.iss')
if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed: $LASTEXITCODE" }
$exe = Join-Path $output 'ZEROward-Local-Setup.exe'
if (!(Test-Path -LiteralPath $exe)) { throw 'Installer output is missing.' }
Copy-Item -LiteralPath $exe -Destination $bundle
Copy-Item -LiteralPath (Join-Path $stage 'README.txt') -Destination (Join-Path $bundle 'INSTALL.txt')
Copy-Item -LiteralPath (Join-Path $runtime 'NODE-LICENSE.txt') -Destination $bundle
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $exe).Hash.ToLowerInvariant()
"$hash  ZEROward-Local-Setup.exe" | Set-Content -LiteralPath (Join-Path $bundle 'SHA256SUMS.txt') -Encoding ASCII
$zip = Join-Path $output "ZEROward-Local-$version-Windows-x64.zip"
Compress-Archive -Path (Join-Path $bundle '*') -DestinationPath $zip -Force
$zipHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLowerInvariant()
"$zipHash  $(Split-Path -Leaf $zip)" | Set-Content -LiteralPath "$zip.sha256" -Encoding ASCII
Write-Host "ZIP: $zip"
Write-Host "SHA256: $zipHash"
