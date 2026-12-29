function Get-Verified420portRuntime {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$LauncherDir
    )

    $LauncherDir = (Resolve-Path -LiteralPath $LauncherDir).Path
    $ExePath = Join-Path $LauncherDir 'bin\larp.exe'
    $ManifestPath = Join-Path $LauncherDir '420PORT_BUILD.txt'

    if (-not (Test-Path -LiteralPath $ExePath -PathType Leaf)) {
        throw "420port executable missing: $ExePath"
    }
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw "Verified 420port build manifest missing: $ManifestPath. Stage the executable with stage_420port_runtime.ps1 first."
    }

    $Fields = @{}
    foreach ($Line in Get-Content -LiteralPath $ManifestPath) {
        if ($Line -match '^([^=]+)=(.*)$') {
            $Fields[$Matches[1].Trim()] = $Matches[2].Trim()
        }
    }

    foreach ($Required in @('SourceCommit', 'BuildProfile', 'TargetCpu', 'SHA256')) {
        if (-not $Fields.ContainsKey($Required) -or -not $Fields[$Required]) {
            throw "Build manifest is incomplete: missing $Required"
        }
    }
    if ($Fields['SourceCommit'] -notmatch '^[0-9a-fA-F]{40}$') {
        throw 'Build manifest SourceCommit is not a full 40-character Git commit.'
    }
    if ($Fields['BuildProfile'] -ne 'release') {
        throw "Refusing non-release runtime: BuildProfile=$($Fields['BuildProfile'])"
    }
    foreach ($DirtyField in @('TrackedWorkingTreeDirty', 'StagedWorkingTreeDirty')) {
        if ($Fields.ContainsKey($DirtyField) -and $Fields[$DirtyField] -ne '0') {
            throw "Refusing runtime built from a dirty tracked source tree: $DirtyField=$($Fields[$DirtyField])"
        }
    }

    $ActualHash = (Get-FileHash -LiteralPath $ExePath -Algorithm SHA256).Hash
    if ($ActualHash -ne $Fields['SHA256']) {
        throw "Runtime executable hash does not match 420PORT_BUILD.txt. Expected $($Fields['SHA256']), got $ActualHash"
    }

    [pscustomobject]@{
        LauncherDir = $LauncherDir
        ExePath = $ExePath
        ManifestPath = $ManifestPath
        SourceCommit = $Fields['SourceCommit']
        SourceBranch = $Fields['SourceBranch']
        BuildProfile = $Fields['BuildProfile']
        TargetCpu = $Fields['TargetCpu']
        SHA256 = $ActualHash
    }
}
