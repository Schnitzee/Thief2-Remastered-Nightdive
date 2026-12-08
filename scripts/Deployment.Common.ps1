$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Workspace = Split-Path -Parent $PSScriptRoot
$BackupRoot = Join-Path $Workspace 'backups'

function Resolve-ScopedPath {
    param([string]$Root, [string]$RelativePath)

    $parts = $RelativePath -split '[/\\]'
    if ([IO.Path]::IsPathRooted($RelativePath) -or
        ($parts | Where-Object { $_ -in @('', '.', '..') -or $_ -match '[:*?"<>|]|[. ]$' })) {
        throw "Unsafe relative path: $RelativePath"
    }

    $path = $Root
    foreach ($part in @('') + $parts) {
        if ($part) { $path = Join-Path $path $part }
        if (Test-Path -LiteralPath $path) {
            $item = Get-Item -LiteralPath $path -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Reparse points are unsupported in deployment paths: $path"
            }
        }
    }
    return $path
}

function Resolve-GameInstallation {
    param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$GamePath,
        [switch]$AllowMissingCampaign)

    $item = Get-Item -LiteralPath $GamePath -Force
    if ($item.PSProvider.Name -ne 'FileSystem' -or !$item.PSIsContainer) {
        throw 'GamePath must be an existing filesystem directory.'
    }
    # Accept either the installation root or its exact fms/Thief2 directory.
    if ($item.Name -ieq 'Thief2' -and $item.Parent -and $item.Parent.Name -ieq 'fms') {
        $item = $item.Parent.Parent
    }
    $gameRoot = $item.FullName
    $exe = Resolve-ScopedPath $gameRoot 'Thief1Remastered.exe'
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw "Not a Thief Remastered installation (executable missing): $gameRoot"
    }
    $campaignPath = Resolve-ScopedPath $gameRoot 'fms/Thief2'
    if ($AllowMissingCampaign -and !(Test-Path -LiteralPath $campaignPath)) {
        return [pscustomobject]@{ Game = $gameRoot; Campaign = $campaignPath }
    }
    if (!(Test-Path -LiteralPath $campaignPath -PathType Container)) {
        throw "Imported Thief II campaign not found: $campaignPath"
    }
    foreach ($required in @('dark.gam', 'miss1.mis')) {
        $requiredPath = Resolve-ScopedPath $campaignPath $required
        if (!(Test-Path -LiteralPath $requiredPath -PathType Leaf)) {
            throw "Imported Thief II campaign is incomplete (missing $required): $campaignPath"
        }
    }
    return [pscustomobject]@{
        Game = $gameRoot
        Campaign = (Get-Item -LiteralPath $campaignPath -Force).FullName
    }
}

function Get-FileState {
    param([string]$Path)

    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }
    if (Test-Path -LiteralPath $Path) { throw "Expected a file at $Path" }
    return $null
}

function Assert-HdPackArchive {
    param([string]$Path)

    try {
        $archive = [IO.Compression.ZipFile]::OpenRead($Path)
        try {
            if (!$archive.Entries.Count) { throw 'Empty archive.' }
        } finally {
            $archive.Dispose()
        }
    } catch {
        throw "Cannot read HD pack as a KPF archive: $Path. Extract the complete release ZIP or run 'git lfs pull' in a Git checkout. $($_.Exception.Message)"
    }
}

function Resolve-DeploymentTarget {
    param($Installation, [string]$Path, [string]$Scope)

    if (!$Scope -or $Scope -eq 'campaign') {
        return Resolve-ScopedPath $Installation.Campaign $Path
    }
    if ($Scope -eq 'hd-pack' -and $Path -ceq 'thief2_hd.kpf') {
        return Resolve-ScopedPath $Installation.Game 'mods/thief2_hd.kpf'
    }
    throw "Unsupported deployment target: $Scope/$Path"
}

function Resolve-DeploymentBackupFile {
    param([string]$Backup, [string]$Stage, [string]$Path, [string]$Scope)

    if ($Scope -eq 'hd-pack') { $Stage += '-mods' }
    return Resolve-ScopedPath $Backup (Join-Path $Stage $Path)
}

function Copy-FileAtomically {
    param([string]$Source, [string]$Target)

    $directory = Split-Path -Parent $Target
    [void][IO.Directory]::CreateDirectory($directory)
    $temporary = Join-Path $directory ('.t2compat-' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        [IO.File]::Copy($Source, $temporary)
        [IO.File]::Move($temporary, $Target, $true)
    } finally {
        [IO.File]::Delete($temporary)
    }
}

function Enter-DeploymentLock {
    if (!(Test-Path -LiteralPath $Campaign -PathType Container)) {
        throw "Campaign directory missing: $Campaign"
    }
    $lockPath = Resolve-ScopedPath $Workspace 'backups\.lock'
    [void][IO.Directory]::CreateDirectory($BackupRoot)
    return [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
}
