#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$GamePath,
    [string]$Payload = (Join-Path (Split-Path -Parent $PSScriptRoot) 'campaign'),
    [ValidateNotNullOrEmpty()][string]$HdPack = (Join-Path (Split-Path -Parent $PSScriptRoot) 'thief2_hd.kpf')
)

. (Join-Path $PSScriptRoot 'Deployment.Common.ps1')

if (!$PSBoundParameters.ContainsKey('GamePath')) {
    $GamePath = (Read-Host 'Thief Remastered installation folder').Trim().Trim('"')
    if (!$GamePath) { throw 'Enter the Thief Remastered installation folder.' }
}
$installation = Resolve-GameInstallation -GamePath $GamePath
$Campaign = $installation.Campaign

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

$packPath = $null
if (!$PSBoundParameters.ContainsKey('Payload') -or $PSBoundParameters.ContainsKey('HdPack')) {
    $packPath = Resolve-ScopedPath $Workspace ([IO.Path]::GetRelativePath($Workspace, [IO.Path]::GetFullPath($HdPack)))
    if (!(Test-Path -LiteralPath $packPath)) {
        if ($PSBoundParameters.ContainsKey('HdPack')) { throw "HD pack file missing: $packPath" }
        $packPath = $null
    }
}
if ($packPath) {
    Assert-HdPackArchive $packPath
}

Write-Output "Deployment destination: $Campaign"
$lock = Enter-DeploymentLock
$metadataStage = $null
try {
    $id = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $backup = Resolve-ScopedPath $BackupRoot $id
    $plan = foreach ($file in $files) {
        $relative = [IO.Path]::GetRelativePath($payloadRoot, $file.FullName)
        $source = Resolve-ScopedPath $payloadRoot $relative
        [pscustomobject]@{ path = $relative; source = $source; scope = 'campaign' }
    }
    $shippingPatch = Resolve-ScopedPath $payloadRoot 'miss2.mis.dml'
    $gamesysPatch = Resolve-ScopedPath $payloadRoot 'gamesys.dml'
    # Keep these imported meshes on paths the HD archive does not override.
    $aliases = @()
    if (Test-Path -LiteralPath $shippingPatch -PathType Leaf) {
        if (Select-String -LiteralPath $shippingPatch -Pattern '^\+ObjProp 257 "ModelName" = "t2paint6"$' -Quiet) {
            $aliases += 'paint6'
        }
        if (Select-String -LiteralPath $shippingPatch -Pattern '^\+ObjProp 1798 "ModelName" = "t2swchup"$' -Quiet) {
            $aliases += 'swchup'
        }
    }
    if ((Test-Path -LiteralPath $gamesysPatch -PathType Leaf) -and
        (Select-String -LiteralPath $gamesysPatch -Pattern '^ObjProp "Sliding On/Off" "ModelName" = "t2swchup"$' -Quiet)) {
        $aliases += 'swchup'
    }
    foreach ($model in ($aliases | Select-Object -Unique)) {
        $source = Resolve-ScopedPath $Campaign "obj/$model.bin"
        $plan += [pscustomobject]@{ path = "obj/t2$model.bin"; source = $source; scope = 'campaign' }
    }
    if ($relativePayload -ieq 'campaign') {
        # The remaster also has a language-neutral Thief I goals table at mission 13.
        $masksGoals = Resolve-ScopedPath $Campaign 'intrface/miss13/english/goals.str'
        if (Test-Path -LiteralPath $masksGoals -PathType Leaf) {
            $plan += [pscustomobject]@{
                path = 'intrface/miss13/goals.str'; source = $masksGoals; scope = 'campaign'
            }
        }
    }
    if ($packPath) {
        $metadataPath = 'campaigninfo.json'
        $metadataSource = Resolve-ScopedPath $Campaign $metadataPath
        $plan = @($plan | Where-Object { $_.path -ine $metadataPath })
        $payloadMetadata = Resolve-ScopedPath $payloadRoot $metadataPath
        if (Test-Path -LiteralPath $payloadMetadata -PathType Leaf) { $metadataSource = $payloadMetadata }
        $metadata = Get-Content -LiteralPath $metadataSource -Raw | ConvertFrom-Json -AsHashtable
        if ($metadata -isnot [System.Collections.IDictionary]) {
            throw "Campaign metadata must be a JSON object: $metadataSource"
        }
        if ($metadata['mod_hd'] -cne 'thief2_hd') {
            $metadata['mod_hd'] = 'thief2_hd'
            $null = [IO.Directory]::CreateDirectory($backup)
            $metadataStage = Resolve-ScopedPath $backup 'campaigninfo.stage.json'
            [IO.File]::WriteAllText($metadataStage, ($metadata | ConvertTo-Json -Depth 100))
            $metadataSource = $metadataStage
        }
        $plan += [pscustomobject]@{ path = 'thief2_hd.kpf'; source = $packPath; scope = 'hd-pack' }
        $plan += [pscustomobject]@{ path = $metadataPath; source = $metadataSource; scope = 'campaign' }
    }

    $entries = foreach ($file in $plan) {
        $target = Resolve-DeploymentTarget $installation $file.path $file.scope
        $before = Get-FileState $target
        $after = Get-FileState $file.source
        if (!$after) { throw "Payload file missing: $($file.source)" }
        if ($before -ne $after) {
            if ($before) {
                $original = Resolve-DeploymentBackupFile $backup 'original' $file.path $file.scope
                Copy-FileAtomically $target $original
                if ((Get-FileState $original) -ne $before) { throw "File changed during backup: $target" }
            }
            $staged = Resolve-DeploymentBackupFile $backup 'deployed' $file.path $file.scope
            Copy-FileAtomically $file.source $staged
            if ((Get-FileState $staged) -ne $after) { throw "Payload changed during backup: $($file.source)" }

            [pscustomobject]@{ path = $file.path; scope = $file.scope; before = $before; after = $after }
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
        $target = Resolve-DeploymentTarget $installation $entry.path $entry.scope
        if ((Get-FileState $target) -ne $entry.before) { throw "Campaign changed during deployment: $target" }
        $staged = Resolve-DeploymentBackupFile $backup 'deployed' $entry.path $entry.scope
        Copy-FileAtomically $staged $target
        if ((Get-FileState $target) -ne $entry.after) { throw "Could not verify deployment: $target" }
        Write-Output "Deployed $target"
    }
} finally {
    try {
        if ($metadataStage) { [IO.File]::Delete($metadataStage) }
    } finally {
        $lock.Dispose()
    }
}
