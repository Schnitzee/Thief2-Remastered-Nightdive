#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$GamePath,
    [ValidateNotNullOrEmpty()][string]$Thief2Path
)

. (Join-Path $PSScriptRoot 'scripts/Deployment.Common.ps1')

if (Get-Process -Name 'Thief1Remastered' -ErrorAction SilentlyContinue) {
    throw 'Close Thief Remastered before running the installer.'
}

$pack = Resolve-ScopedPath $PSScriptRoot 'thief2_hd.kpf'
Assert-HdPackArchive $pack

if (!$GamePath) { $GamePath = (Read-Host 'Thief Remastered installation folder').Trim().Trim('"') }
if (!$GamePath) { throw 'Enter the Thief Remastered installation folder.' }
$installation = Resolve-GameInstallation -GamePath $GamePath -AllowMissingCampaign

if (!(Test-Path -LiteralPath $installation.Campaign)) {
    if (!$Thief2Path) { $Thief2Path = (Read-Host 'Original Thief II installation folder').Trim().Trim('"') }
    if (!$Thief2Path) { throw 'Enter the original Thief II installation folder.' }
    & (Join-Path $PSScriptRoot 'scripts/Import-Thief2.ps1') -GamePath $installation.Game -Thief2Path $Thief2Path
} else {
    Write-Output 'Found an existing Thief II campaign. Updating the compatibility files and HD pack.'
}

& (Join-Path $PSScriptRoot 'scripts/Deploy.ps1') -GamePath $installation.Game -HdPack $pack
Write-Output 'Setup complete. Open Thief Remastered and select Thief II: The Metal Age from Campaigns.'
