param(
    [Parameter(Mandatory = $true)]
    [string]$ExecutablePath,
    [string]$LogPath = ".\rx5700_run.log"
)

Stop-Process -Name victory -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Remove-Item

# RDNA1 tuned defaults (3840x2160 UI plane at 1280x720 output)
$env:VICTORY_OUTPUT='1280x720'
$env:VICTORY_UI_PLANE='1'
$env:VICTORY_UPSCALER='6'
$env:VICTORY_SKIP_CLEAR='1'
$env:VICTORY_EARLY_DEPTH='1'
$env:VICTORY_JOIN_COPIES='1'
$env:VICTORY_FILL_AHEAD='1'
$env:VICTORY_WINDOW_REUSE='1'
$env:VICTORY_DXCACHE_CAP_MB='0'
$env:VICTORY_TITLE_HIGHEST='-1'
$env:VICTORY_CPU_PROFILE='1'
$env:VICTORY_MAP_THREADS='1'
$env:VICTORY_TITLE_AFFINITY='0'
$env:VICTORY_PORT_JOURNAL='1'
$env:VICTORY_DENORMALS='1'
$env:VICTORY_MESH_MULTI_EI='1'
$env:VICTORY_LAND_THREADS='6'
$env:VICTORY_THREAD_CPU='1'

$exe = ".\target\release\victory.exe"
& $exe run $ExecutablePath --execute 2>&1 | Tee-Object -FilePath $LogPath
