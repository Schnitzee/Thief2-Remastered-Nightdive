#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Thief2Path,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$GamePath
)

. (Join-Path $PSScriptRoot 'Deployment.Common.ps1')

# Accept an installation root or its fms directory. An existing campaign is
# deliberately never overwritten, even if it is incomplete.
$gameItem = Get-Item -LiteralPath $GamePath -Force
if ($gameItem.PSProvider.Name -ne 'FileSystem' -or !$gameItem.PSIsContainer) {
    throw 'GamePath must be an existing filesystem directory.'
}
if ($gameItem.Name -ieq 'fms') { $GamePath = $gameItem.Parent.FullName }
$installation = Resolve-GameInstallation -GamePath $GamePath -AllowMissingCampaign
$destination = $installation.Campaign
if (Test-Path -LiteralPath $destination) {
    throw "Campaign already exists: $destination. Use Deploy.ps1 to patch it, or manually move it outside fms before a fresh import. No files were changed."
}

$sourceItem = Get-Item -LiteralPath $Thief2Path -Force
if ($sourceItem.PSProvider.Name -ne 'FileSystem' -or !$sourceItem.PSIsContainer -or
    ($sourceItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'Thief2Path must be an existing, non-reparse-point filesystem directory.'
}
$source = $sourceItem.FullName
$sourcePrefix = $source.TrimEnd([char[]]@('/', '\')) + [IO.Path]::DirectorySeparatorChar
$gamePrefix = $installation.Game.TrimEnd([char[]]@('/', '\')) + [IO.Path]::DirectorySeparatorChar
if ($sourcePrefix.StartsWith($gamePrefix, [StringComparison]::OrdinalIgnoreCase) -or
    $gamePrefix.StartsWith($sourcePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'The original and remastered games must be in separate, non-nested directories.'
}
if (Get-Process -Name 'Thief1Remastered' -ErrorAction SilentlyContinue) {
    throw 'Close Thief Remastered before importing the campaign.'
}

# Preflight the original campaign before creating any destination files.
$missions = @(1, 2) + @(4..16)
$required = @('dark.gam', 'motiondb.bin') + @($missions | ForEach-Object { "miss$_.mis" })
foreach ($name in $required) {
    $path = Resolve-ScopedPath $source $name
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing source file: $path" }
}
$archives = @('bitmap', 'books', 'camera', 'default', 'fam', 'intrface', 'mesh',
              'motions', 'obj', 'pal', 'snd', 'song', 'strings')
$essentialArchives = @('fam', 'intrface', 'mesh', 'motions', 'obj', 'snd', 'strings')
foreach ($name in $essentialArchives) {
    $path = Resolve-ScopedPath $source "RES/$name.crf"
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing source resource archive: $path" }
}
$moviesRoot = Resolve-ScopedPath $source 'movies'
if (!(Test-Path -LiteralPath $moviesRoot -PathType Container)) { throw "Missing original movies folder: $moviesRoot" }
$movies = @(Get-ChildItem -LiteralPath $moviesRoot -Recurse -File -Filter '*.avi' -Force)
if (!$movies.Count) { throw "No original AVI movies found in $moviesRoot" }

$fms = Resolve-ScopedPath $installation.Game 'fms'
[void][IO.Directory]::CreateDirectory($fms)
$stage = Resolve-ScopedPath $fms ('.t2-import-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($stage)
try {
    foreach ($name in $required + @('skeldata.res')) {
        $path = Resolve-ScopedPath $source $name
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            [IO.File]::Copy($path, (Resolve-ScopedPath $stage $name))
        }
    }

    # Only original script module names; no T2Fix, NVScript, third-party
    # script libraries, or original-game executables/configuration.
    foreach ($file in Get-ChildItem -LiteralPath $source -File -Filter '*.osm') {
        if ($file.BaseName -match '^(archer|convict|gen|miss\d+)$') {
            $path = Resolve-ScopedPath $source $file.Name
            [IO.File]::Copy($path, (Resolve-ScopedPath $stage $file.Name))
        }
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    foreach ($name in $archives) {
        $archive = Resolve-ScopedPath $source "RES/$name.crf"
        if (Test-Path -LiteralPath $archive -PathType Leaf) {
            Write-Host "Extracting $name.crf..."
            # CRFs contain paths relative to their resource type; keep types
            # separate to avoid collisions (e.g. CURSOR.PCX and Garrett).
            [IO.Compression.ZipFile]::ExtractToDirectory($archive, (Resolve-ScopedPath $stage $name))
        } else {
            Write-Warning "Optional archive not found: $archive"
        }
    }

    foreach ($movie in $movies) {
        $relative = [IO.Path]::GetRelativePath($moviesRoot, $movie.FullName)
        $from = Resolve-ScopedPath $moviesRoot $relative
        $to = Resolve-ScopedPath $stage (Join-Path 'movies' $relative)
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to))
        Write-Host "Copying original AVI: $relative"
        [IO.File]::Copy($from, $to)
        if ((Get-FileState $from) -ne (Get-FileState $to)) {
            throw "Movie copy verification failed: $relative"
        }
    }

    $metadata = @{
        title = 'Thief II: The Metal Age'
        version = '1.0'
        description = @{ en = 'The original Thief II campaign.' }
        author = 'Looking Glass Studios'
        mod_hd = ''
        requirements = @()
    }
    $metadata | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $stage 'campaigninfo.json') -Encoding utf8NoBOM

    # Move the completed staging directory into place on the same volume.
    # Directory.Move refuses an existing destination (including a concurrent import).
    [IO.Directory]::Move($stage, $destination)
    Write-Host "Imported Thief II to $destination"
    Write-Host "Copied $($movies.Count) original AVI movie(s), unchanged."
    Write-Host 'Run scripts/Deploy.ps1 with the same GamePath to install compatibility fixes.'
} finally {
    if (Test-Path -LiteralPath $stage -PathType Container) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
