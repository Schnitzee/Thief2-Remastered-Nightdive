#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$GamePath,
    [string]$Payload = (Join-Path (Split-Path -Parent $PSScriptRoot) 'campaign')
)

. (Join-Path $PSScriptRoot 'Deployment.Common.ps1')

if (!$PSBoundParameters.ContainsKey('GamePath')) {
    $GamePath = (Read-Host 'Thief Remastered installation folder').Trim().Trim('"')
    if (!$GamePath) { throw 'Enter the Thief Remastered installation folder.' }
}
$Campaign = (Resolve-GameInstallation -GamePath $GamePath).Campaign

$payloadRoot = [IO.Path]::GetFullPath($Payload)
$relativePayload = [IO.Path]::GetRelativePath($Workspace, $payloadRoot)
$payloadRoot = Resolve-ScopedPath $Workspace $relativePayload
if ($relativePayload -match '^(backups|\.git)([/\\]|$)') {
    throw 'Choose a payload directory outside backups and .git.'
}
if (!(Test-Path -LiteralPath $payloadRoot -PathType Container)) {
    throw "Payload directory missing: $payloadRoot"
}

$files = @(Get-ChildItem -LiteralPath $payloadRoot -Recurse -File -Force |
    Sort-Object { $_.Extension -eq '.dml' }, FullName)
if (!$files.Count) { throw "Payload is empty: $payloadRoot" }

Write-Output "Deployment destination: $Campaign"
$lock = Enter-DeploymentLock
try {
    $id = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $backup = Resolve-ScopedPath $BackupRoot $id
    $entries = foreach ($file in $files) {
        $relative = [IO.Path]::GetRelativePath($payloadRoot, $file.FullName)
        $source = Resolve-ScopedPath $payloadRoot $relative
        $target = Resolve-ScopedPath $Campaign $relative
        $before = Get-FileState $target
        $after = Get-FileState $source
        if ($before -ne $after) {
            if ($before) {
                $original = Resolve-ScopedPath $backup (Join-Path 'original' $relative)
                Copy-FileAtomically $target $original
                if ((Get-FileState $original) -ne $before) { throw "File changed during backup: $target" }
            }
            $staged = Resolve-ScopedPath $backup (Join-Path 'deployed' $relative)
            Copy-FileAtomically $source $staged
            if ((Get-FileState $staged) -ne $after) { throw "Payload changed during backup: $source" }

            [pscustomobject]@{ path = $relative; before = $before; after = $after }
        }
    }

    if (!$entries) {
        Write-Output 'Campaign already matches the payload.'
        return
    }

    $manifest = Join-Path $backup 'manifest.json'
    $receipt = @{ campaign = $Campaign; files = @($entries) } | ConvertTo-Json -Depth 4
    [IO.File]::WriteAllText($manifest, $receipt)
    Write-Output "Backup ID $id"

    foreach ($entry in $entries) {
        $target = Resolve-ScopedPath $Campaign $entry.path
        if ((Get-FileState $target) -ne $entry.before) { throw "Campaign changed during deployment: $target" }
        $staged = Resolve-ScopedPath $backup (Join-Path 'deployed' $entry.path)
        Copy-FileAtomically $staged $target
        if ((Get-FileState $target) -ne $entry.after) { throw "Could not verify deployment: $target" }
        Write-Output "Deployed $($entry.path)"
    }
} finally {
    $lock.Dispose()
}
