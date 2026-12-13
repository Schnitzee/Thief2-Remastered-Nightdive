#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$GamePath,
    [string]$Payload = (Join-Path (Split-Path -Parent $PSScriptRoot) 'campaign'),
    [ValidateNotNullOrEmpty()][string]$HdPack = (Join-Path (Split-Path -Parent $PSScriptRoot) 'thief2_hd.kpf'),
    [switch]$MusicOnly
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
if ($MusicOnly) {
    if ($PSBoundParameters.ContainsKey('HdPack')) { throw 'MusicOnly does not install an HD pack.' }
    $files = @()
} elseif (!$files.Count) { throw "Payload is empty: $payloadRoot" }

if ($files | Where-Object Name -IEQ 'MISSFLAG.STR' | Select-Object -First 1) {
    throw 'The payload contains MISSFLAG.STR. Keep the imported mission list intact and select the test mission in the game menu.'
}

$packPath = $null
if (!$MusicOnly -and (!$PSBoundParameters.ContainsKey('Payload') -or $PSBoundParameters.ContainsKey('HdPack'))) {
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
$songStages = @()
$readableStages = @()
$bloodDecalStage = $null
try {
    $id = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $backup = Resolve-ScopedPath $BackupRoot $id
    $plan = @(foreach ($file in $files) {
        $relative = [IO.Path]::GetRelativePath($payloadRoot, $file.FullName)
        $source = Resolve-ScopedPath $payloadRoot $relative
        [pscustomobject]@{ path = $relative; source = $source; scope = 'campaign' }
    })
    $shippingPatch = Resolve-ScopedPath $payloadRoot 'miss2.mis.dml'
    $gamesysPatch = Resolve-ScopedPath $payloadRoot 'gamesys.dml'
    # Keep these imported meshes on paths the HD archive does not override.
    $aliases = @()
    if (!$MusicOnly -and (Test-Path -LiteralPath $shippingPatch -PathType Leaf)) {
        if (Select-String -LiteralPath $shippingPatch -Pattern '^\+ObjProp 257 "ModelName" = "t2paint6"$' -Quiet) {
            $aliases += 'paint6'
        }
        if (Select-String -LiteralPath $shippingPatch -Pattern '^\+ObjProp 1798 "ModelName" = "t2swchup"$' -Quiet) {
            $aliases += 'swchup'
        }
    }
    if (!$MusicOnly -and (Test-Path -LiteralPath $gamesysPatch -PathType Leaf)) {
        $authoredModels = @{
            'Sliding On/Off' = 'swchup'; 'ControlPanel' = 'control'
            'FootLocker' = 'footlock'; 'ClockFace' = 'watchfac'
        }
        foreach ($donor in $authoredModels.Keys) {
            $model = $authoredModels[$donor]
            if (Select-String -LiteralPath $gamesysPatch -Pattern ('^ObjProp "' + $donor + '" "ModelName" = "t2' + $model + '"$') -Quiet) {
                $aliases += $model
            }
        }
    }
    foreach ($model in ($aliases | Select-Object -Unique)) {
        $source = Resolve-ScopedPath $Campaign "obj/$model.bin"
        $plan += [pscustomobject]@{ path = "obj/t2$model.bin"; source = $source; scope = 'campaign' }
    }
    if (!$MusicOnly -and (Test-Path -LiteralPath $gamesysPatch -PathType Leaf) -and
        (Select-String -LiteralPath $gamesysPatch -Pattern '^ObjProp "bloodtrail1" "ModelName" = "t2splat2"$' -Quiet)) {
        $bloodDecalStage = Resolve-ScopedPath $backup 'blood-decals.stage'
        $plan += @(New-BloodDecalAssets -Campaign $Campaign -Stage $bloodDecalStage)
    }
    if ($MusicOnly -or $relativePayload -ieq 'campaign') {
        $silence = Resolve-ScopedPath $Campaign 'snd/sfx/empty.wav'
        $songs = @(
            @{ Path = 'song/m01song.snc'; Hash = 'CC7C2314EEA8739189E5E5A1A7057BDA4F7535498F9FEADFDE33EC8825970740'; Offsets = @(88, 968) },
            @{ Path = 'song/m04song.snc'; Hash = 'C73E977F1CB90F467895F526B83A3285DBA7B2D3B2F79DC58032399FD2B98A8D'; Offsets = @(88, 440) }
        )
        if ((Get-FileState $silence) -ne '51D63EDDB00598B0F181A02266500F0C6CF828B22833D7FD7F427865868AA784') {
            if ($MusicOnly) { throw 'The original Thief II song silence sample was not found.' }
            Write-Warning 'Skipped song repair because the original Thief II silence sample was unavailable.'
        } else {
            $oldSample = [Text.Encoding]::ASCII.GetBytes('empty.wav')
            $newSample = [Text.Encoding]::ASCII.GetBytes('t2sil.wav')
            $plan += [pscustomobject]@{ path = 'snd/sfx/t2sil.wav'; source = $silence; scope = 'campaign' }
            foreach ($song in $songs) {
                $source = Resolve-ScopedPath $Campaign $song.Path
                if (!(Test-Path -LiteralPath $source -PathType Leaf)) {
                    if ($MusicOnly) { throw "Original song missing: $($song.Path)" }
                    continue
                }
                $data = [IO.File]::ReadAllBytes($source)
                $original = [byte[]]$data.Clone()
                foreach ($offset in $song.Offsets) {
                    if ($offset + $oldSample.Length -ge $data.Length) { break }
                    if ([Text.Encoding]::ASCII.GetString($original, $offset, $newSample.Length) -ceq 't2sil.wav') {
                        $oldSample.CopyTo($original, $offset)
                    }
                }
                if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($original)) -ne $song.Hash) {
                    if ($MusicOnly) { throw "Unrecognized song format: $($song.Path)" }
                    Write-Warning "Skipped an unrecognized song: $($song.Path)"
                    continue
                }
                foreach ($offset in $song.Offsets) { $newSample.CopyTo($data, $offset) }
                if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($data)) -eq (Get-FileState $source)) { continue }
                $null = [IO.Directory]::CreateDirectory($backup)
                $stage = Resolve-ScopedPath $backup ((Split-Path -Leaf $song.Path) + '.stage')
                $songStages += $stage
                [IO.File]::WriteAllBytes($stage, $data)
                $plan += [pscustomobject]@{ path = $song.Path; source = $stage; scope = 'campaign' }
            }
        }
    }
    if (!$MusicOnly -and $relativePayload -ieq 'campaign') {
        # The remaster also has a language-neutral Thief I goals table at mission 13.
        $masksGoals = Resolve-ScopedPath $Campaign 'intrface/miss13/english/goals.str'
        if (Test-Path -LiteralPath $masksGoals -PathType Leaf) {
            $plan += [pscustomobject]@{
                path = 'intrface/miss13/goals.str'; source = $masksGoals; scope = 'campaign'
            }
        }
    }
    if (!$MusicOnly) {
        $readables = @(
            # Framed and Masks use these quote boundaries in the installed original's RESPATCH.
            @{
                Name = 'M04B02.STR'; Mission = 4
                Hash = '132D4A7985B1C0E21C6B9ACB839DF79919C2DBA2F04EA354D7878D4E765B785F'
                Edits = @(@{ Offset = 411; Remove = 1; Insert = '' })
            },
            @{
                Name = 'M13B12.STR'; Mission = 13
                Hash = '799BBE0E296E6BAD6A4C792F7678E65AC34347363B98AE2793A079AE9C46FD2A'
                Edits = @(
                    @{ Offset = 697; Remove = 0; Insert = '"' }
                    @{ Offset = 685; Remove = 1; Insert = '"' }
                )
            },
            # The sole English page of the Precious Cargo letter starts at page_1.
            @{
                Name = 'M14B14.STR'; Mission = 14
                Hash = 'E6CF823315DDDFE6D6E3E6ACCAEFF36014248D45205BED0A412287BA81C580A6'
                Edits = @(@{ Offset = 5; Remove = 1; Insert = '0' })
            }
        )
        foreach ($readable in $readables) {
            $missionPatch = Resolve-ScopedPath $payloadRoot "miss$($readable.Mission).mis.dml"
            if ($relativePayload -ine 'campaign' -and !(Test-Path -LiteralPath $missionPatch -PathType Leaf)) { continue }
            $path = "books/english/$($readable.Name)"
            $source = Resolve-ScopedPath $Campaign $path
            if (!(Test-Path -LiteralPath $source -PathType Leaf)) { continue }
            $data = [IO.File]::ReadAllBytes($source)
            if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($data)) -ne $readable.Hash) { continue }
            # Latin-1 round trips every byte, so the quote edits preserve the original encoding.
            $text = [Text.Encoding]::Latin1.GetString($data)
            foreach ($edit in $readable.Edits) {
                $text = $text.Remove($edit.Offset, $edit.Remove).Insert($edit.Offset, $edit.Insert)
            }
            $null = [IO.Directory]::CreateDirectory($backup)
            $stage = Resolve-ScopedPath $backup "$($readable.Name).stage"
            $readableStages += $stage
            [IO.File]::WriteAllBytes($stage, [Text.Encoding]::Latin1.GetBytes($text))
            $plan += [pscustomobject]@{ path = $path; source = $stage; scope = 'campaign' }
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
        foreach ($stage in $readableStages) { [IO.File]::Delete($stage) }
        foreach ($stage in $songStages) { [IO.File]::Delete($stage) }
        if ($bloodDecalStage -and [IO.Directory]::Exists($bloodDecalStage)) {
            foreach ($file in [IO.Directory]::EnumerateFiles($bloodDecalStage)) { [IO.File]::Delete($file) }
            [IO.Directory]::Delete($bloodDecalStage)
        }
    } finally {
        $lock.Dispose()
    }
}
