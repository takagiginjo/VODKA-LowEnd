[CmdletBinding()]
param([string]$SourceDir = '', [ValidateSet('skylake','x86-64-v3')][string]$TargetCpu = 'skylake')
$ErrorActionPreference = 'Stop'
if (-not $SourceDir) { $SourceDir = Join-Path $PSScriptRoot 'vodka-0.7.5-cpu' }
$SourceDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SourceDir)
if (Test-Path -LiteralPath $SourceDir) { throw 'Use a new SourceDir; existing source directories are not overwritten.' }
foreach ($tool in 'git','python','cargo','node','pnpm') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "Missing $tool" }
}
git clone --depth 1 --branch v0.7.5 https://github.com/skuza-oss/vodka.git $SourceDir
if ($LASTEXITCODE) { throw 'Clone failed.' }
python (Join-Path $PSScriptRoot 'apply_cpu_patch.py') $SourceDir
if ($LASTEXITCODE) { throw 'Patch failed.' }
Push-Location $SourceDir
try {
    cargo test --locked -p larp-gpu --lib cpu_beta_requested_reserve
    if ($LASTEXITCODE) { throw 'Reserve test failed.' }
    cargo test --locked -p larp-gpu --lib runtime_knobs
    if ($LASTEXITCODE) { throw 'Manifest tests failed.' }
    & .\scripts\build-release.ps1 -SkipInstaller -AllowDirty -TargetCpu $TargetCpu
    if ($LASTEXITCODE) { throw 'Release build failed.' }
    if (-not (Test-Path .\dist\vodka-win64.zip)) { throw 'Portable release missing.' }
    Write-Host "Portable build: $SourceDir\dist\vodka-win64.zip"
} finally { Pop-Location }
