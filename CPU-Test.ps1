[CmdletBinding()]
param(
    [ValidateSet('8-4-3','5-3-3','5-3-2','5-2-2')][string]$Profile='5-3-2',
    [string]$LauncherPath='',
    [ValidateSet(0,1,2,3)][int]$StorageWorkers=0,
    [switch]$RequestedReserve,
    [ValidateRange(0,10000)][int]$HitchMs=65
)
$ErrorActionPreference='Stop'
if (-not $LauncherPath) { $LauncherPath=Join-Path $PSScriptRoot 'vodka-launcher.exe' }
$launcher=Get-Item -LiteralPath $LauncherPath
if ($launcher.PSIsContainer) { throw 'LauncherPath must be an executable.' }
if (Get-Process -Name 'vodka-launcher','larp-launcher','vodka' -ErrorAction SilentlyContinue) { throw 'Close VODKA completely.' }
$counts=$Profile.Split('-')
$names=@('LARP_THIN_THREADS','LARP_PIPELINE_WORKERS','LARP_PRELOAD_THREADS','LARP_PRELOAD_CPU','LARP_IN_WORLD_PIPELINE_WORKERS','LARP_REQUESTED_RESERVE','LARP_DSTORAGE_WORKERS','LARP_HITCH_MS')
$old=@{}
foreach ($name in $names) { $old[$name]=[Environment]::GetEnvironmentVariable($name,'Process') }
try {
    $env:LARP_THIN_THREADS=$counts[1]
    Remove-Item Env:LARP_PIPELINE_WORKERS -ErrorAction SilentlyContinue
    Remove-Item Env:LARP_PRELOAD_CPU -ErrorAction SilentlyContinue
    $env:LARP_PRELOAD_THREADS=$counts[2]
    $env:LARP_IN_WORLD_PIPELINE_WORKERS='1'
    $env:LARP_REQUESTED_RESERVE=if ($RequestedReserve) {'1'} else {'0'}
    if ($StorageWorkers -gt 0) { $env:LARP_DSTORAGE_WORKERS=[string]$StorageWorkers }
    $env:LARP_HITCH_MS=[string]$HitchMs
    Write-Host "Select Rendering threads=$($counts[0]) in the launcher. Translation=$($counts[1]); startup=$($counts[2]); background=1."
    Write-Host 'RequestedReserve requires patched runtime. Verify effective counts in runtime logs.'
    Start-Process -FilePath $launcher.FullName -WorkingDirectory $launcher.DirectoryName
} finally {
    foreach ($name in $names) {
        if ($null -eq $old[$name]) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue }
        else { [Environment]::SetEnvironmentVariable($name,$old[$name],'Process') }
    }
}
