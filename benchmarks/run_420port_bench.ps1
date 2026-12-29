[CmdletBinding(DefaultParameterSetName = 'Run')]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Run')]
    [Parameter(Mandatory = $true, ParameterSetName = 'Analyze')]
    [string]$Tag,
    [Parameter(Mandatory = $true, ParameterSetName = 'Run')]
    [string]$LauncherDir,
    [Parameter(Mandatory = $true, ParameterSetName = 'Run')]
    [string]$GameExe,
    [Parameter(ParameterSetName = 'Run')]
    [string]$ProfilePath = '',
    [Parameter(ParameterSetName = 'Run')]
    [Parameter(ParameterSetName = 'Analyze')]
    [string]$LogDir = (Join-Path $env:LOCALAPPDATA '420port\benchmarks'),
    [Parameter(ParameterSetName = 'Run')]
    [string]$DataDir = (Join-Path $env:LOCALAPPDATA '420port\userdata'),
    [Parameter(ParameterSetName = 'Run')]
    [string]$CacheDir = (Join-Path $env:LOCALAPPDATA '420port\userdata\cache'),
    [Parameter(ParameterSetName = 'Run')]
    [hashtable]$Overrides = @{},
    [Parameter(ParameterSetName = 'Run')]
    [Parameter(ParameterSetName = 'Analyze')]
    [int]$PlaySec = 1800,
    [Parameter(ParameterSetName = 'Run')]
    [ValidateSet('off','2x','3x','4x','6x')][string]$FrameGen = 'off',
    [Parameter(ParameterSetName = 'Run')]
    [switch]$AutoPlay,
    [Parameter(ParameterSetName = 'Run')]
    [switch]$CloseOnFinish,
    [Parameter(ParameterSetName = 'Run')]
    [switch]$DryRun,
    [Parameter(Mandatory = $true, ParameterSetName = 'Analyze')]
    [switch]$AnalyzeOnly
)

$ErrorActionPreference = 'Stop'

function New-420portInputScript {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [int]$Cycles = 22
    )

    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $fmtT = { param([double]$s) $s.ToString('0.0', $inv) + 's' }
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# 420port deterministic LARP_INPUT_SCRIPT (Xbox Gamepad Slot 0)')
    $lines.Add('# Cycles: IIS advance, sprint + 360 camera sweep, weapon wheel + ADS/burst + jump, vehicle/high-speed traversal, smartphone UI, character switch + return sprint.')
    $lines.Add('# Never presses MENU so pause screen is never opened.')

    # Fast warm-boot IIS advance taps before main cycles begin
    foreach ($t0 in @(15.0, 25.0, 35.0)) {
        $lines.Add("$(& $fmtT $t0) press A 220")
    }

    $charDirs = @(
        @('-1.0', '0.0'),
        @('1.0', '0.0'),
        @('0.0', '1.0'),
        @('0.0', '-1.0')
    )

    for ($c = 0; $c -lt $Cycles; $c++) {
        $b = 45.0 + ($c * 150.0)
        $dir = $charDirs[$c % 4]
        $cx = $dir[0]
        $cy = $dir[1]
        $lines.Add("# --- Cycle $c (t=$(& $fmtT $b), char_dir=$cx,$cy) ---")

        # 1) +0..+25s: IIS Advance + On-Foot Sprint & 360 Horizon/Water Camera Sweep
        $lines.Add("$(& $fmtT ($b + 0.0)) press A 220")
        $lines.Add("$(& $fmtT ($b + 1.0)) stick l 0.0 1.0")
        $lines.Add("$(& $fmtT ($b + 1.0)) down A")
        $lines.Add("$(& $fmtT ($b + 1.0)) stick r 0.45 0.0")
        $lines.Add("$(& $fmtT ($b + 8.0)) stick r -0.45 0.06")
        $lines.Add("$(& $fmtT ($b + 15.0)) up A")
        $lines.Add("$(& $fmtT ($b + 15.2)) press A 220")
        $lines.Add("$(& $fmtT ($b + 15.6)) down A")
        $lines.Add("$(& $fmtT ($b + 15.6)) stick l -0.35 0.9")
        $lines.Add("$(& $fmtT ($b + 15.6)) stick r 0.32 -0.05")
        $lines.Add("$(& $fmtT ($b + 24.0)) up A")
        $lines.Add("$(& $fmtT ($b + 24.2)) stick l 0 0")
        $lines.Add("$(& $fmtT ($b + 24.2)) stick r 0 0")

        # 2) +25..+50s: Weapon Wheel, Over-the-Shoulder ADS Aiming, Burst & Jump/Climb
        $lines.Add("$(& $fmtT ($b + 25.5)) down LEFT_SHOULDER")
        $lines.Add("$(& $fmtT ($b + 26.0)) stick r 0.0 0.9")
        $lines.Add("$(& $fmtT ($b + 26.8)) up LEFT_SHOULDER")
        $lines.Add("$(& $fmtT ($b + 26.9)) stick r 0 0")
        $lines.Add("$(& $fmtT ($b + 28.0)) trigger l 1.0")
        $lines.Add("$(& $fmtT ($b + 28.5)) stick l -0.6 0.3")
        $lines.Add("$(& $fmtT ($b + 28.5)) stick r 0.35 0.04")
        $lines.Add("$(& $fmtT ($b + 32.5)) trigger r 1.0")
        $lines.Add("$(& $fmtT ($b + 33.0)) trigger r 0.0")
        $lines.Add("$(& $fmtT ($b + 34.0)) press B 160")
        $lines.Add("$(& $fmtT ($b + 35.0)) stick l 0.6 0.3")
        $lines.Add("$(& $fmtT ($b + 35.0)) stick r -0.35 -0.04")
        $lines.Add("$(& $fmtT ($b + 39.5)) trigger l 0.0")
        $lines.Add("$(& $fmtT ($b + 39.7)) stick l 0 0")
        $lines.Add("$(& $fmtT ($b + 39.7)) stick r 0 0")
        $lines.Add("$(& $fmtT ($b + 41.0)) stick l 0.0 1.0")
        $lines.Add("$(& $fmtT ($b + 41.5)) press X 200")
        $lines.Add("$(& $fmtT ($b + 44.5)) press X 200")
        $lines.Add("$(& $fmtT ($b + 47.0)) press A 220")
        $lines.Add("$(& $fmtT ($b + 49.0)) stick l 0 0")

        # 3) +50..+95s: Vehicle Enter / Drive / Steer / Brake / Exit (or High-Speed Run)
        $lines.Add("$(& $fmtT ($b + 50.5)) press Y 260")
        $lines.Add("$(& $fmtT ($b + 54.0)) trigger r 0.85")
        $lines.Add("$(& $fmtT ($b + 54.0)) stick l 0.0 0.9")
        $lines.Add("$(& $fmtT ($b + 59.0)) stick l 0.28 0.9")
        $lines.Add("$(& $fmtT ($b + 59.0)) stick r 0.20 0.0")
        $lines.Add("$(& $fmtT ($b + 65.0)) press A 220")
        $lines.Add("$(& $fmtT ($b + 66.0)) stick l -0.28 0.9")
        $lines.Add("$(& $fmtT ($b + 66.0)) stick r -0.20 0.0")
        $lines.Add("$(& $fmtT ($b + 74.0)) stick l 0.15 1.0")
        $lines.Add("$(& $fmtT ($b + 74.0)) stick r 0.15 0.0")
        $lines.Add("$(& $fmtT ($b + 81.0)) trigger r 0.0")
        $lines.Add("$(& $fmtT ($b + 81.3)) trigger l 0.85")
        $lines.Add("$(& $fmtT ($b + 84.0)) trigger l 0.0")
        $lines.Add("$(& $fmtT ($b + 84.2)) stick l 0 0")
        $lines.Add("$(& $fmtT ($b + 84.2)) stick r 0 0")
        $lines.Add("$(& $fmtT ($b + 86.0)) press Y 260")
        $lines.Add("$(& $fmtT ($b + 91.0)) press A 220")

        # 4) +95..+110s: Radar Expand & In-Game Smartphone Open / Navigate / Double-Close
        $lines.Add("$(& $fmtT ($b + 95.5)) press DOWN 160")
        $lines.Add("$(& $fmtT ($b + 98.0)) press UP 180")
        $lines.Add("$(& $fmtT ($b + 100.5)) press RIGHT 140")
        $lines.Add("$(& $fmtT ($b + 102.0)) press DOWN 140")
        $lines.Add("$(& $fmtT ($b + 103.5)) press B 200")
        $lines.Add("$(& $fmtT ($b + 104.5)) press B 200")
        $lines.Add("$(& $fmtT ($b + 106.5)) press A 220")

        # 5) +110..+150s: Character Switch + Cross-Map Streaming Settle & Return Sprint
        $lines.Add("$(& $fmtT ($b + 110.5)) down DOWN")
        $lines.Add("$(& $fmtT ($b + 111.2)) stick r $cx $cy")
        $lines.Add("$(& $fmtT ($b + 112.3)) up DOWN")
        $lines.Add("$(& $fmtT ($b + 112.5)) stick r 0 0")
        $lines.Add("$(& $fmtT ($b + 121.0)) press A 220")
        $lines.Add("$(& $fmtT ($b + 126.5)) stick l 0.0 -0.9")
        $lines.Add("$(& $fmtT ($b + 126.5)) down A")
        $lines.Add("$(& $fmtT ($b + 126.5)) stick r -0.50 0.0")
        $lines.Add("$(& $fmtT ($b + 135.0)) stick l 0.25 1.0")
        $lines.Add("$(& $fmtT ($b + 135.0)) stick r 0.25 0.0")
        $lines.Add("$(& $fmtT ($b + 144.0)) up A")
        $lines.Add("$(& $fmtT ($b + 144.2)) stick l 0 0")
        $lines.Add("$(& $fmtT ($b + 144.2)) stick r 0 0")
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllLines($Path, $lines, $utf8NoBom)
    return $lines.Count
}

function Write-420portBenchReport {
    param(
        [Parameter(Mandatory = $true)][string]$Tag,
        [Parameter(Mandatory = $true)][string]$PhaseCsv,
        [Parameter(Mandatory = $true)][string]$TelemetryCsv,
        [Parameter(Mandatory = $true)][string]$LogPath,
        [int]$WindowSec = 1800,
        [int]$StartLineHint = 0
    )

    $all = @()
    $startIdx = 0
    if (Test-Path -LiteralPath $PhaseCsv) {
        $all = Import-Csv -LiteralPath $PhaseCsv
        if ($all.Count -gt 0) {
            # Exact window start: first gameplay frame (draws >= 1000) unless caller passed a later hint
            $startIdx = -1
            if ($StartLineHint -gt 1 -and ($StartLineHint - 1) -lt $all.Count) {
                $startIdx = $StartLineHint - 1
            } else {
                for ($i = 0; $i -lt $all.Count; $i++) {
                    if ([int]$all[$i].draws -ge 1000) { $startIdx = $i; break }
                }
            }
            if ($startIdx -lt 0) { $startIdx = 0 }

            # Exact window end: cut precisely at WindowSec cumulative frame time (0 = full file from start)
            $endIdx = $all.Count - 1
            $cumSec = 0.0
            $startFrame = $all[$startIdx].frame
            if ($WindowSec -gt 0) {
                for ($i = $startIdx; $i -lt $all.Count; $i++) {
                    $cumSec += [double]$all[$i].gap_ms / 1000.0
                    if ($cumSec -ge $WindowSec) { $endIdx = $i; break }
                }
            } else {
                for ($i = $startIdx; $i -lt $all.Count; $i++) { $cumSec += [double]$all[$i].gap_ms / 1000.0 }
            }
            $endFrame = $all[$endIdx].frame
            $win = $all[$startIdx..$endIdx]
            Write-Output ("WINDOW: frames {0}..{1} | rows={2}/{3} | dur={4:N1}s (target {5}s)" -f $startFrame, $endFrame, $win.Count, $all.Count, $cumSec, $WindowSec)

            foreach ($minD in @(1000, 2000)) {
                $g = $win | Where-Object { [int]$_.draws -ge $minD }
                if ($g.Count -gt 10) {
                    $gaps = $g | ForEach-Object { [double]$_.gap_ms } | Sort-Object
                    $n = $gaps.Count
                    $avgG = ($gaps | Measure-Object -Average).Average
                    $medG = $gaps[[int][math]::Floor($n * 0.50)]
                    $p95G = $gaps[[int][math]::Floor($n * 0.95)]
                    $p99G = $gaps[[int][math]::Floor($n * 0.99)]
                    $p999G = $gaps[[int][math]::Floor($n * 0.999)]
                    $minG = $gaps[0]; $maxG = $gaps[$n - 1]
                    $k1 = [math]::Max(1, [int][math]::Ceiling($n * 0.01))
                    $worst1Avg = ($gaps[($n - $k1)..($n - 1)] | Measure-Object -Average).Average
                    $k01 = [math]::Max(1, [int][math]::Ceiling($n * 0.001))
                    $worst01Avg = ($gaps[($n - $k01)..($n - 1)] | Measure-Object -Average).Average
                    $gt33 = ($gaps | Where-Object { $_ -gt 33.333 }).Count
                    $gt50 = ($gaps | Where-Object { $_ -gt 50.0 }).Count
                    $gt100 = ($gaps | Where-Object { $_ -gt 100.0 }).Count
                    $lbl = if ($minD -eq 1000) { 'PRIMARY' } else { 'LEGACY' }
                    Write-Output ("=== RESULT [{0}] {1} draws>={2} n={3} ===" -f $Tag, $lbl, $minD, $n)
                    Write-Output ("  REAL FPS: avg={0:N2} | med={1:N2} | p99={2:N2} | 1%low(worst1%)={3:N2} | 0.1%low(p99.9/worst)={4:N2}/{5:N2} | min={6:N2} | max={7:N2}" -f (1000/$avgG), (1000/$medG), (1000/$p99G), (1000/$worst1Avg), (1000/$p999G), (1000/$worst01Avg), (1000/$maxG), (1000/$minG))
                    Write-Output ("  gap_ms:   avg={0:N2} | med={1:N2} | p95={2:N2} | p99={3:N2} | p99.9={4:N2} | max={5:N2}" -f $avgG, $medG, $p95G, $p99G, $p999G, $maxG)
                    Write-Output ("  spikes:   >33.3ms={0} ({1:N1}%) | >50ms={2} ({3:N1}%) | >100ms={4} ({5:N2}%)" -f $gt33, (100*$gt33/$n), $gt50, (100*$gt50/$n), $gt100, (100*$gt100/$n))
                    foreach ($col in @('update_ms','render_ms','sub_busy_ms','sub_busiest_ms','sub_longest_ms','preparing_ms','card_wait_ms','present_ms','draws','cpu_ms')) {
                        $avg = ($g | ForEach-Object { [double]$_.$col } | Measure-Object -Average).Average
                        Write-Output ("  {0,-16}: {1:N2}" -f $col, $avg)
                    }
                    $topP = ($g | Group-Object sub_longest_phase | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name):$($_.Count)" }) -join ', '
                    Write-Output "  top_phases: $topP"
                } else {
                    Write-Output "NOT_ENOUGH_CSV_ROWS draws>=$minD n=$($g.Count) total=$($all.Count)"
                }
            }
            $dm = $win | Where-Object { [int]$_.draws -ge 2400 -and [int]$_.draws -le 3000 }
            if ($dm.Count -gt 20) {
                $avgG = ($dm | ForEach-Object { [double]$_.gap_ms } | Measure-Object -Average).Average
                $avgB = ($dm | ForEach-Object { [double]$_.sub_busiest_ms } | Measure-Object -Average).Average
                $avgD = ($dm | ForEach-Object { [double]$_.draws } | Measure-Object -Average).Average
                $avgP = ($dm | ForEach-Object { [double]$_.preparing_ms } | Measure-Object -Average).Average
                Write-Output ("DRAW_MATCHED(2400-3000) n={0} FPS={1:N2} gap={2:N2} busiest={3:N2} ({4:N2} us/draw) prep={5:N2} draws={6:N0}" -f $dm.Count, (1000/$avgG), $avgG, $avgB, ($avgB*1000/$avgD), $avgP, $avgD)
            }
        }
    } else {
        Write-Output "PHASE_CSV_MISSING: $PhaseCsv"
    }

    if (Test-Path -LiteralPath $TelemetryCsv) {
        $telAll = Import-Csv -LiteralPath $TelemetryCsv
        $telValid = $telAll | Where-Object { $_.local_used_bytes -match '^\d+$' -and $_.local_budget_bytes -match '^\d+$' }
        $telWin = $telValid
        if ($WindowSec -gt 0 -and $all.Count -gt 0) {
            $startOffsetSec = 0.0
            for ($i = 0; $i -lt $startIdx; $i++) { $startOffsetSec += [double]$all[$i].gap_ms / 1000.0 }
            $cutUs = ($startOffsetSec + $WindowSec) * 1000000.0
            $scoped = $telValid | Where-Object { [double]$_.elapsed_us -le $cutUs }
            if ($scoped.Count -gt 0) { $telWin = $scoped }
        }
        if ($telWin.Count -gt 0) {
            $peakUsed = ($telWin | ForEach-Object { [double]$_.local_used_bytes } | Measure-Object -Maximum).Maximum / 1MB
            $budgetStats = $telWin | ForEach-Object { [double]$_.local_budget_bytes / 1MB } | Measure-Object -Minimum -Maximum
            $peakShared = ($telWin | ForEach-Object { [double]$_.shared_used_bytes } | Measure-Object -Maximum).Maximum / 1MB
            $overCount = ($telWin | Where-Object { [double]$_.local_used_bytes -gt [double]$_.local_budget_bytes }).Count
            Write-Output ("VRAM_WINDOW: local_used_peak={0:N1} MiB | local_budget={1:N1}..{2:N1} MiB | shared_used_peak={3:N1} MiB | over_budget={4} | samples={5}" -f $peakUsed, $budgetStats.Minimum, $budgetStats.Maximum, $peakShared, $overCount, $telWin.Count)
        } else {
            Write-Output 'VRAM_TELEMETRY: no valid DXGI memory samples captured'
        }
    }

    $errLog = if (Test-Path -LiteralPath "$LogPath.err") { "$LogPath.err" } else { $LogPath }
    $logTargets = @($LogPath, $errLog) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Unique
    if ($logTargets.Count -gt 0) {
        $scriptLine = Select-String -LiteralPath $logTargets -Pattern 'input script:' -ErrorAction SilentlyContinue | Select-Object -First 2
        if ($scriptLine) { $scriptLine | ForEach-Object { Write-Output "INPUT_SCRIPT: $($_.Line -replace '\x1b\[[0-9;]*m','')" } }
        $vram = Select-String -LiteralPath $logTargets -Pattern "card memory, the system's count" -ErrorAction SilentlyContinue | Select-Object -Last 1
        if ($vram) { Write-Output "VRAM_LAST_LOG: $($vram.Line -replace '\x1b\[[0-9;]*m','')" }
        $fgLines = Select-String -LiteralPath $logTargets -Pattern 'frame generation shown:' -ErrorAction SilentlyContinue | Select-Object -Last 3
        if ($fgLines) { $fgLines | ForEach-Object { Write-Output "FG: $($_.Line -replace '\x1b\[[0-9;]*m','')" } }
        $cntErr   = (Select-String -LiteralPath $logTargets -Pattern '(?:\x1b\[[0-9;]*m|\s)ERROR(?:\x1b\[[0-9;]*m|\s)' -CaseSensitive -ErrorAction SilentlyContinue).Count
        $cnt4005  = (Select-String -LiteralPath $logTargets -Pattern '0x80004005' -SimpleMatch -ErrorAction SilentlyContinue).Count
        $cnt0006  = (Select-String -LiteralPath $logTargets -Pattern '0x887A0006' -SimpleMatch -ErrorAction SilentlyContinue).Count
        $cnt0003  = (Select-String -LiteralPath $logTargets -Pattern '0x887E0003' -SimpleMatch -ErrorAction SilentlyContinue).Count
        $cntDevRm = (Select-String -LiteralPath $logTargets -Pattern 'device removed' -SimpleMatch -ErrorAction SilentlyContinue).Count
        $cntPanic = (Select-String -LiteralPath $logTargets -Pattern 'panic' -SimpleMatch -ErrorAction SilentlyContinue).Count
        Write-Output ("ERR_COUNTS: ERROR={0} | 0x80004005={1} | 0x887A0006={2} | 0x887E0003={3} | device_removed={4} | panic={5}" -f $cntErr, $cnt4005, $cnt0006, $cnt0003, $cntDevRm, $cntPanic)
    }
}

if ($Tag -notmatch '^[A-Za-z0-9_-]{1,40}$') { throw 'Tag must contain only letters, digits, underscore or hyphen (max 40 chars).' }
$log = Join-Path $LogDir "420port_$($Tag).log"
$csv = Join-Path $LogDir "420port_$($Tag)_phase.csv"
$benchCsv = Join-Path $LogDir "420port_$($Tag)_telemetry.csv"
$benchPhases = [System.IO.Path]::ChangeExtension($benchCsv, '.phases.csv')
$runManifest = Join-Path $LogDir "420port_$($Tag)_manifest.json"
$inputScript = Join-Path $LogDir "420port_$($Tag)_input.script"

if ($AnalyzeOnly) {
    Write-Output "ANALYZE_ONLY Tag=$Tag WindowSec=$PlaySec LogDir=$LogDir (read-only, no game started)"
    Write-420portBenchReport -Tag $Tag -PhaseCsv $csv -TelemetryCsv $benchCsv -LogPath $log -WindowSec $PlaySec
    exit 0
}

$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $ProfilePath) { $ProfilePath = Join-Path $PSScriptRoot '..\profiles\rx5700-5600x\native-1080p-profile-b-rc3.env' }
$navi = (Resolve-Path -LiteralPath $LauncherDir).Path
$game = (Resolve-Path -LiteralPath $GameExe).Path
$ProfilePath = (Resolve-Path -LiteralPath $ProfilePath).Path
$ExePath = Join-Path $navi 'bin\larp.exe'
if (-not (Test-Path -LiteralPath $ExePath -PathType Leaf)) { throw ('Executable not found: ' + $ExePath) }
. (Join-Path $PSScriptRoot '..\scripts\verify_420port_runtime.ps1')
$VerifiedRuntime = Get-Verified420portRuntime -LauncherDir $navi
if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }

Get-ChildItem Env:LARP_* -ErrorAction SilentlyContinue | Remove-Item
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Remove-Item

foreach ($line in Get-Content -LiteralPath $ProfilePath) {
    $t = $line.Trim()
    if (-not $t -or $t -match '^[#;]') { continue }
    if ($t -match '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
        $k = $Matches[1]; $v = $Matches[2]
        if ($v -match '^"(.*)"$' -or $v -match "^'(.*)'$") { $v = $Matches[1] }
        if ($v) { Set-Item -LiteralPath "env:$k" -Value $v }
    }
}

$DataDir = [System.IO.Path]::GetFullPath($DataDir)
$CacheDir = [System.IO.Path]::GetFullPath($CacheDir)
if ($DataDir.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase) -or $CacheDir.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'DataDir and CacheDir must remain outside the repository.' }
New-Item -ItemType Directory -Force -Path $DataDir,$CacheDir | Out-Null
$env:LARP_CACHE_DIR = $CacheDir
$env:LARP_DATA_DIR  = $DataDir
$env:LARP_FRAME_RATE = '240'
$env:LARP_DLSS_PATH = Join-Path $navi 'bin\dlss'
$env:LARP_FSR_PATH  = Join-Path $navi 'bin\fsr'
$env:LARP_XESS_PATH = Join-Path $navi 'bin\xess'
$env:LARP_DS_TRIGGERS = '1'
$env:LARP_PROMPTS = 'auto'
$env:LARP_TRAINER = '1'

if ($FrameGen -ne 'off') {
    $env:LARP_FRAME_GENERATOR  = 'mvfg'
    $env:LARP_FRAME_GENERATION = $FrameGen
} else {
    Remove-Item Env:LARP_FRAME_GENERATOR -ErrorAction SilentlyContinue
    $env:LARP_FRAME_GENERATION = 'off'
}
$env:LARP_PHASE_LOG = $csv
$env:LARP_BENCH_CSV = $benchCsv
Write-Output "TELEMETRY_CSV=$benchCsv"

if ($AutoPlay) {
    $cyclesNeeded = [math]::Max(22, [int][math]::Ceiling(($PlaySec + 1500) / 150.0))
    $env:LARP_INPUT_SCRIPT = $inputScript
}

foreach ($k in $Overrides.Keys) {
    $v = [string]$Overrides[$k]
    if ($v -eq '') { Remove-Item -LiteralPath "env:$k" -ErrorAction SilentlyContinue }
    else { Set-Item -LiteralPath "env:$k" -Value $v }
}

if ((Test-Path -LiteralPath $log) -or (Test-Path -LiteralPath $csv) -or (Test-Path -LiteralPath $benchCsv) -or (Test-Path -LiteralPath $benchPhases) -or (Test-Path -LiteralPath "$log.err") -or (Test-Path -LiteralPath $runManifest)) { throw "Benchmark output exists. Choose a new -Tag. Existing files are never overwritten." }

if ($DryRun) {
    Write-Output "DRY_RUN_OK, game was not started."
    Write-Output "Runtime=$navi"
    Write-Output "SourceCommit=$($VerifiedRuntime.SourceCommit)"
    Write-Output "BuildProfile=$($VerifiedRuntime.BuildProfile)"
    Write-Output "TargetCpu=$($VerifiedRuntime.TargetCpu)"
    Write-Output "SHA256=$($VerifiedRuntime.SHA256)"
    Write-Output "Profile=$ProfilePath"
    Write-Output "FrameGen=$FrameGen"
    Write-Output "PlaySec=$PlaySec"
    Write-Output "AutoPlay=$([bool]$AutoPlay)"
    Write-Output "CloseOnFinish=$([bool]$CloseOnFinish)"
    if ($AutoPlay) {
        Write-Output "InputScript=$inputScript (cycles=$cyclesNeeded)"
    }
    exit 0
}

if ($AutoPlay) {
    $scriptLines = New-420portInputScript -Path $inputScript -Cycles $cyclesNeeded
    Write-Output "INPUT_SCRIPT_GENERATED path=$inputScript lines=$scriptLines cycles=$cyclesNeeded"
}

$RunIdentity = [ordered]@{
    CreatedAt = (Get-Date).ToString('o')
    Tag = $Tag
    SourceCommit = $VerifiedRuntime.SourceCommit
    SourceBranch = $VerifiedRuntime.SourceBranch
    BuildProfile = $VerifiedRuntime.BuildProfile
    TargetCpu = $VerifiedRuntime.TargetCpu
    SHA256 = $VerifiedRuntime.SHA256
    Runtime = $navi
    GameExe = $game
    Profile = $ProfilePath
    FrameGeneration = $FrameGen
    PlaySeconds = $PlaySec
    AutoPlay = [bool]$AutoPlay
    CloseOnFinish = [bool]$CloseOnFinish
    InputScript = if ($AutoPlay) { $inputScript } else { '' }
}
$RunIdentity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $runManifest -Encoding UTF8

$argStr = "run `"$game`" --console series-s --execute -- -skipToIIS"
$proc = Start-Process -FilePath $ExePath -ArgumentList $argStr -WorkingDirectory $navi -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru
$tpid = $proc.Id
$modeLabel = if ($AutoPlay) { "AUTOPLAY via LARP_INPUT_SCRIPT (Slot 0, char-switch + gameplay)" } else { "MANUAL (user controls everything)" }
Write-Output "STARTED Tag=$Tag PID=$tpid PlaySec=$PlaySec FG=$FrameGen Mode=$modeLabel"

# Wait up to 20 minutes for initial shader cache build + entry into real gameplay (draws >= 1000)
$t0 = Get-Date
$entered = $false
$csvStartRows = 0
$checkedScript = $false
while (((Get-Date) - $t0).TotalSeconds -lt 1200) {
    Start-Sleep -Seconds 5
    if (-not (Get-Process -Id $tpid -ErrorAction SilentlyContinue)) {
        Write-Output 'EXITED_BEFORE_GAMEPLAY'
        Get-Content "$log.err" -Tail 25 -ErrorAction SilentlyContinue
        exit 1
    }
    if ($AutoPlay -and (-not $checkedScript) -and (Test-Path -LiteralPath "$log.err")) {
        $sHit = Select-String -LiteralPath "$log.err" -Pattern 'input script:' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sHit) {
            $cleanLine = $sHit.Line -replace '\x1b\[[0-9;]*m',''
            Write-Output "SCRIPT_STATUS: $cleanLine"
            $checkedScript = $true
            if ($cleanLine -match 'refused') {
                Write-Output 'INPUT_SCRIPT_REFUSED'
                if ($CloseOnFinish) { Stop-Process -Id $tpid -Force -ErrorAction SilentlyContinue }
                exit 3
            }
        }
    }
    if (Test-Path $csv) {
        $tail = Get-Content $csv -Tail 5 -ErrorAction SilentlyContinue
        if ($tail -and $tail.Count -ge 2) {
            $hdr = Get-Content $csv -TotalCount 1
            $rows = @($hdr) + $tail | ConvertFrom-Csv -ErrorAction SilentlyContinue
            if ($rows -and ($rows | Where-Object { $_.draws -match '^\d+$' -and [int]$_.draws -ge 1000 })) {
                $csvStartRows = (Get-Content $csv | Measure-Object -Line).Lines
                $entered = $true
                Write-Output "GAMEPLAY_DETECTED csvStartRows=$csvStartRows after_s=$([int]((Get-Date)-$t0).TotalSeconds)"
                break
            }
        }
    }
}

if (-not $entered) {
    Write-Output 'GAMEPLAY_WAIT_TIMEOUT'
    if ($CloseOnFinish) { Stop-Process -Id $tpid -Force -ErrorAction SilentlyContinue }
    exit 2
}

# Measure uninterrupted gameplay for $PlaySec (default 1800s = 30 min)
$playStart = Get-Date
while (((Get-Date) - $playStart).TotalSeconds -lt $PlaySec) {
    Start-Sleep -Seconds 10
    if (-not (Get-Process -Id $tpid -ErrorAction SilentlyContinue)) {
        Write-Output ("EXITED_EARLY played_s={0}" -f [int]((Get-Date) - $playStart).TotalSeconds)
        break
    }
}

$pInfo = Get-Process -Id $tpid -ErrorAction SilentlyContinue
if ($pInfo) { Write-Output ("MEM_PROC: WS_GB={0:N2} PRIV_GB={1:N2}" -f ($pInfo.WorkingSet64/1GB), ($pInfo.PrivateMemorySize64/1GB)) }
$os = Get-CimInstance Win32_OperatingSystem
Write-Output ("MEM_SYS: UsedRAM_GB={0:N2}/{1:N2} Commit_GB={2:N2}" -f (($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB), ($os.TotalVisibleMemorySize/1MB), ($os.TotalVirtualMemorySize/1MB))
$playedS = [int]((Get-Date) - $playStart).TotalSeconds
Write-Output ("RECORDING_DONE played_s={0} still_alive={1}" -f $playedS, [bool]$pInfo)

if ($CloseOnFinish -and $pInfo) {
    Stop-Process -Id $tpid -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Write-Output "CLOSED_CLEANLY pid=$tpid"
}

Write-420portBenchReport -Tag $Tag -PhaseCsv $csv -TelemetryCsv $benchCsv -LogPath $log -WindowSec $PlaySec -StartLineHint $csvStartRows
