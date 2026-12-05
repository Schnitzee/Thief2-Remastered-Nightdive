$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$Workspace = Split-Path -Parent $PSScriptRoot
$Game = [IO.Path]::GetFullPath($GamePath)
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

function Get-FileState {
    param([string]$Path)

    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }
    if (Test-Path -LiteralPath $Path) { throw "Expected a file at $Path" }
    return $null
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

$Campaign = Resolve-ScopedPath $Game 'fms\Thief2'
if (!(Test-Path -LiteralPath (Join-Path $Game 'Thief1Remastered.exe') -PathType Leaf) -or
    !(Test-Path -LiteralPath (Join-Path $Campaign 'dark.gam') -PathType Leaf) -or
    !(Test-Path -LiteralPath (Join-Path $Campaign 'miss1.mis') -PathType Leaf)) {
    throw "Supply the remaster installation with an imported Thief2 campaign: $Game"
}
