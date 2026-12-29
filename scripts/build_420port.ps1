[CmdletBinding()]
param(
    [switch]$DryRun,
    [string]$TargetCpu = 'znver3',
    [string]$BuildLabel = ''
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$LogDir = Join-Path $Root 'benchmarks\build-logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Log = Join-Path $LogDir "build-$Stamp.log"
function Require-Command([string]$Name) {
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if (-not $cmd) { throw "Required build tool '$Name' is missing. Open an x64 Developer PowerShell for Visual Studio 2022 Build Tools and retry." }
    return $cmd.Source
}
Push-Location $Root
try {
    $Dxc = Get-Command dxc.exe -ErrorAction SilentlyContinue
    if (-not $Dxc) {
        $Candidates = @(
            'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\dxc.exe',
            'C:\Program Files (x86)\Windows Kits\10\bin\x64\dxc.exe'
        )
        $DxcPath = $Candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if (-not $DxcPath) { throw 'DXC x64 was not found. Install the Windows SDK DirectX Shader Compiler.' }
    } else { $DxcPath = $Dxc.Source }
    $DxcDir = Split-Path -Parent $DxcPath
    $Dxil = Join-Path $DxcDir 'dxil.dll'
    if (-not (Test-Path -LiteralPath $Dxil -PathType Leaf)) {
        $SdkRedist = Join-Path (Split-Path -Parent $DxcDir) '..\Redist\D3D\x64\dxil.dll'
        if (Test-Path -LiteralPath $SdkRedist -PathType Leaf) { $Dxil = (Resolve-Path $SdkRedist).Path }
        else { throw "dxil.dll was not found beside DXC or in the Windows SDK x64 redist: $DxcDir" }
    }
    $Cl = Require-Command 'cl.exe'
    $Link = Require-Command 'link.exe'
    $null = Require-Command 'cargo.exe'
    $null = Require-Command 'rustc.exe'
    if (-not (Test-Path -LiteralPath (Join-Path $Root 'Cargo.lock'))) { throw 'Cargo.lock is missing, refusing an unlocked build.' }
    $env:DXC = $DxcPath
    $env:PATH = "$DxcDir;$env:PATH"
    $env:RUSTFLAGS = "-C target-cpu=$TargetCpu"
    $env:CARGO_TERM_COLOR = 'always'
    $BuildCommit = (git rev-parse HEAD).Trim()
    $BuildBranch = (git branch --show-current).Trim()
    if (-not $BuildLabel.Trim()) {
        $SafeBranch = if ($BuildBranch) { $BuildBranch -replace '[^A-Za-z0-9._-]', '-' } else { 'detached' }
        $BuildLabel = "420port-release-$SafeBranch"
    }
    $BuildLabel = $BuildLabel.Trim()
    $env:LARP_BUILD = $BuildLabel
    $RustcVersion = (& rustc --version | Out-String).Trim()
    $CargoVersion = (& cargo --version | Out-String).Trim()
    $Preflight = @(
        "Root=$Root",
        "TargetCpu=$TargetCpu",
        "LARP_BUILD=$env:LARP_BUILD",
        "DXC=$DxcPath",
        "DXIL=$Dxil",
        "CL=$Cl",
        "LINK=$Link",
        "RUSTFLAGS=$env:RUSTFLAGS",
        "Rustc=$RustcVersion",
        "Cargo=$CargoVersion",
        "Commit=$BuildCommit",
        "Branch=$BuildBranch"
    )
    $Preflight | Tee-Object -FilePath $Log
    if ($DryRun) {
        Write-Output 'DRY_RUN_OK, no compilation started.'
        exit 0
    }
    & cmd.exe /d /s /c "cargo build --locked --release -p larp >> `"$Log`" 2>&1"
    $BuildExit = $LASTEXITCODE
    if ($BuildExit -ne 0) {
        Get-Content -LiteralPath $Log -Tail 80
        throw "Cargo build failed with exit code $BuildExit. See $Log"
    }
    $Exe = Join-Path $Root 'target\release\larp.exe'
    if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) { throw "Build returned success but executable is missing: $Exe" }
    $CurrentCommit = (git rev-parse HEAD).Trim()
    if ($CurrentCommit -ne $BuildCommit) {
        throw "Source HEAD changed during the build ($BuildCommit -> $CurrentCommit). Refusing to write a misleading build manifest."
    }
    git diff --quiet
    $TrackedDirty = $LASTEXITCODE -ne 0
    git diff --cached --quiet
    $StagedDirty = $LASTEXITCODE -ne 0
    $Hash = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
    $Info = Get-Item -LiteralPath $Exe
    $ManifestPath = Join-Path (Split-Path -Parent $Exe) '420PORT_BUILD.txt'
    $Manifest = @(
        '420port build manifest',
        "BuiltAt=$(Get-Date -Format o)",
        "SourceCommit=$BuildCommit",
        "SourceBranch=$BuildBranch",
        "BuildProfile=release",
        "LARP_BUILD=$env:LARP_BUILD",
        "TargetCpu=$TargetCpu",
        "RUSTFLAGS=$env:RUSTFLAGS",
        "TrackedWorkingTreeDirty=$([int]$TrackedDirty)",
        "StagedWorkingTreeDirty=$([int]$StagedDirty)",
        "Executable=larp.exe",
        "ExecutableSize=$($Info.Length)",
        "SHA256=$Hash",
        "Rustc=$RustcVersion",
        "Cargo=$CargoVersion",
        "DXC=$DxcPath"
    )
    Set-Content -LiteralPath $ManifestPath -Value $Manifest -Encoding UTF8
    "BUILD_OK=$Exe; SIZE=$($Info.Length); SHA256=$Hash; MANIFEST=$ManifestPath" | Tee-Object -FilePath $Log -Append
    Write-Output "BUILD_OK: $Exe"
    Write-Output "SHA256: $Hash"
    Write-Output "MANIFEST: $ManifestPath"
    Write-Output "LOG: $Log"
}
finally { Pop-Location }
