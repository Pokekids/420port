[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
    [string]$LauncherDir,

    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$GameExe,

    [ValidateSet('off', '2x', '3x', '4x', '6x')]
    [string]$FrameGen = 'off',

    [string]$ProfilePath = '',

    [string]$DataDir = '',
    [string]$CacheDir = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
if (-not $ProfilePath) {
    foreach ($Candidate in @(
        '..\profiles\rx5700-5600x\native-1080p-profile-b-rc4.env',
        '..\profiles\rx5700-5600x\native-1080p-profile-b-rc3.env',
        '..\profiles\rx5700-5600x\native-1080p-profile-b-rc2.env'
    )) {
        $Full = Join-Path $PSScriptRoot $Candidate
        if (Test-Path -LiteralPath $Full -PathType Leaf) { $ProfilePath = $Full; break }
    }
}
$LauncherDir = (Resolve-Path -LiteralPath $LauncherDir).Path
$GameExe = (Resolve-Path -LiteralPath $GameExe).Path
$ProfilePath = (Resolve-Path -LiteralPath $ProfilePath).Path
$Exe = Join-Path $LauncherDir 'bin\larp.exe'

if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) {
    throw "420port executable not found: $Exe. Build and stage the 420port runtime first. Do not point this script at the old upstream runtime."
}
. (Join-Path $PSScriptRoot 'verify_420port_runtime.ps1')
$VerifiedRuntime = Get-Verified420portRuntime -LauncherDir $LauncherDir
foreach ($Required in @('fsr','xess','shader-replace')) {
    if (-not (Test-Path -LiteralPath (Join-Path $LauncherDir "bin\$Required"))) {
        throw "Runtime dependency missing: bin\$Required"
    }
}
if (-not $DataDir) { $DataDir = Join-Path $LauncherDir 'data' }
if (-not $CacheDir) { $CacheDir = Join-Path $LauncherDir 'cache' }
New-Item -ItemType Directory -Force -Path $DataDir,$CacheDir | Out-Null

Get-ChildItem Env:LARP_* -ErrorAction SilentlyContinue | Remove-Item
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Remove-Item

foreach ($line in Get-Content -LiteralPath $ProfilePath) {
    $value = $line.Trim()
    if (-not $value -or $value -match '^[#;]') { continue }
    if ($value -match '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
        $key = $Matches[1]
        $item = $Matches[2]
        if ($item -match '^"(.*)"$' -or $item -match "^'(.*)'$") { $item = $Matches[1] }
        if ($item) { Set-Item -LiteralPath "env:$key" -Value $item }
    }
}

$env:LARP_CACHE_DIR = $CacheDir
$env:LARP_DATA_DIR = $DataDir
$env:LARP_DLSS_PATH = Join-Path $LauncherDir 'bin\dlss'
$env:LARP_FSR_PATH = Join-Path $LauncherDir 'bin\fsr'
$env:LARP_XESS_PATH = Join-Path $LauncherDir 'bin\xess'
$env:LARP_DS_TRIGGERS = '1'
$env:LARP_PROMPTS = 'auto'
$env:LARP_TRAINER = '1'
$env:LARP_FRAME_RATE = '240'
$env:LARP_OPT_SKIP_UNTOUCHED_LISTS = '1'

if ($FrameGen -eq 'off') {
    Remove-Item Env:LARP_FRAME_GENERATOR -ErrorAction SilentlyContinue
    $env:LARP_FRAME_GENERATION = 'off'
} else {
    $env:LARP_FRAME_GENERATOR = 'mvfg'
    $env:LARP_FRAME_GENERATION = $FrameGen
}

Write-Output "420port executable: $Exe"
Write-Output "SHA256: $($VerifiedRuntime.SHA256)"
Write-Output "Source commit: $($VerifiedRuntime.SourceCommit)"
Write-Output "Build profile: $($VerifiedRuntime.BuildProfile), target CPU: $($VerifiedRuntime.TargetCpu)"
Write-Output "Game executable: $GameExe"
Write-Output "Profile: $ProfilePath"
Write-Output "Frame generation: $env:LARP_FRAME_GENERATION"
Write-Output "Crowd density: $env:LARP_CROWD_DENSITY"
Write-Output "Traffic density: $env:LARP_TRAFFIC_DENSITY"
Write-Output "Resolution: $env:LARP_RESOLUTION"
Write-Output "Upscaler: $env:LARP_UPSCALER / $env:LARP_UPSCALER_SCALE"

if ($DryRun) {
    Write-Output 'DRY_RUN_OK, game was not started.'
    exit 0
}

Set-Location -LiteralPath $LauncherDir
& $Exe run $GameExe --console series-s --execute -- -skipToIIS
exit $LASTEXITCODE
