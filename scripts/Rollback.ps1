#Requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$GamePath,
    [Parameter(Mandatory)][ValidatePattern('^[0-9]{8}-[0-9]{6}-[a-f0-9]{8}$')][string]$BackupId
)

. (Join-Path $PSScriptRoot 'Deployment.Common.ps1')
$installation = Resolve-GameInstallation -GamePath $GamePath
$Campaign = $installation.Campaign

$lock = Enter-DeploymentLock
try {
    $backup = Resolve-ScopedPath $BackupRoot $BackupId
    $manifest = Resolve-ScopedPath $backup 'manifest.json'
    $receipt = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json -AsHashtable
    if ($receipt.campaign -ne $Campaign) { throw 'Backup is for a different campaign.' }

    $pending = foreach ($entry in $receipt.files) {
        $scope = $entry['scope']
        $target = Resolve-DeploymentTarget $installation $entry.path $scope
        $current = Get-FileState $target
        if ($current -eq $entry.before) { continue }
        if ($current -ne $entry.after) { throw "Campaign file has changed since deployment: $target" }
        $source = $null
        if ($entry.before) {
            $source = Resolve-DeploymentBackupFile $backup 'original' $entry.path $scope
            if ((Get-FileState $source) -ne $entry.before) { throw "Backup is missing or invalid: $source" }
        }
        [pscustomobject]@{ path = $entry.path; target = $target; source = $source; after = $entry.after }
    }

    foreach ($entry in $pending) {
        if ((Get-FileState $entry.target) -ne $entry.after) {
            throw "Campaign changed during rollback: $($entry.target)"
        }
        if ($entry.source) {
            Copy-FileAtomically $entry.source $entry.target
        } else {
            [IO.File]::Delete($entry.target)
        }
        Write-Output "Restored $($entry.path)"
    }
} finally {
    $lock.Dispose()
}
