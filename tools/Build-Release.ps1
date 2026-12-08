#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9._-]*$')][string]$Version
)

. (Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts/Deployment.Common.ps1')

function Add-ReleaseEntry {
    param(
        [IO.Compression.ZipArchive]$Archive,
        [string]$Name,
        [IO.Stream]$Source,
        [DateTimeOffset]$Timestamp,
        [IO.Compression.CompressionLevel]$Compression = 'Optimal'
    )

    try {
        $entry = $Archive.CreateEntry($Name, $Compression)
        $entry.LastWriteTime = $Timestamp
        $writer = $entry.Open()
        try { $Source.CopyTo($writer) } finally { $writer.Dispose() }
    } finally {
        $Source.Dispose()
    }
}

Push-Location $Workspace
try {
    $commit = git rev-parse HEAD
    if ($LASTEXITCODE) { throw 'Run the release builder from a Git checkout.' }
    $pointer = git show "${commit}:thief2_hd.kpf"
    if ($LASTEXITCODE) { throw 'The selected commit does not contain the HD pack.' }

    $pack = Resolve-ScopedPath $Workspace 'thief2_hd.kpf'
    $hash = Get-FileState $pack
    if (!$hash) { throw "Check out the HD pack with 'git lfs pull' before building a release." }
    $hash = $hash.ToLowerInvariant()
    if ("oid sha256:$hash" -cnotin $pointer) {
        throw "The working HD pack does not match commit $commit. Run 'git lfs pull' and try again."
    }

    $name = "Thief2-Remastered-$Version"
    $destination = Resolve-ScopedPath $Workspace ".local/releases/$name.zip"
    $checksum = "$destination.sha256"
    if ((Test-Path -LiteralPath $destination) -or (Test-Path -LiteralPath $checksum)) {
        throw "Release $Version already exists in .local/releases."
    }
    $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
    $stagingId = [guid]::NewGuid().ToString('N')
    $sourceZip = "$destination.$stagingId.source"
    $releaseZip = "$destination.$stagingId.part"
    try {
        $paths = @(
            'Install-Thief2.cmd', 'Install-Thief2.ps1', 'README.md', 'COMPATIBILITY.md',
            'campaign', 'scripts/Import-Thief2.ps1', 'scripts/Deployment.Common.ps1',
            'scripts/Deploy.ps1', 'scripts/Rollback.ps1'
        )
        git archive --format=zip "--output=$sourceZip" $commit -- @paths
        if ($LASTEXITCODE) { throw "Could not archive release files at $commit." }

        $source = [IO.Compression.ZipFile]::OpenRead($sourceZip)
        try {
            $release = [IO.Compression.ZipFile]::Open($releaseZip, [IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($item in $source.Entries) {
                    if (!$item.Name) { continue }
                    Add-ReleaseEntry $release $item.FullName ($item.Open()) $item.LastWriteTime
                }
                Add-ReleaseEntry $release 'thief2_hd.kpf' ([IO.File]::OpenRead($pack)) $source.Entries[0].LastWriteTime 'Fastest'
            } finally {
                $release.Dispose()
            }
        } finally {
            $source.Dispose()
        }

        [IO.File]::Move($releaseZip, $destination)
        $releaseHash = (Get-FileState $destination).ToLowerInvariant()
        Set-Content -LiteralPath $checksum -Value "$releaseHash  $name.zip" -Encoding ascii
        Write-Output "Packaged $commit as $destination"
        Write-Output "SHA-256 file $checksum"
    } finally {
        [IO.File]::Delete($sourceZip)
        [IO.File]::Delete($releaseZip)
    }
} finally {
    Pop-Location
}
