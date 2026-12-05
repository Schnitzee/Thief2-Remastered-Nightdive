#Requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$GamePath,
    [switch]$Trace
)

$ErrorActionPreference = 'Stop'
$game = [IO.Path]::GetFullPath($GamePath)
$executable = Join-Path $game 'Thief1Remastered.exe'
if (!(Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "Thief Remastered executable missing: $executable"
}
$profileDir = Join-Path (Split-Path -Parent $PSScriptRoot) '.local\playtest\remaster'

if (Get-Process -Name 'Thief1Remastered' -ErrorAction SilentlyContinue) {
    throw 'Close the running remaster before starting the workspace playtest.'
}

[void][IO.Directory]::CreateDirectory($profileDir)
if ($Trace) {
    $darkConfig = Join-Path $profileDir 'cam_user.cfg'
    if (!(Test-Path -LiteralPath $darkConfig -PathType Leaf) -or
        !(Select-String -LiteralPath $darkConfig -Pattern '^t2compat_trace\b' -Quiet)) {
        Add-Content -LiteralPath $darkConfig -Value 't2compat_trace'
    }
}

$previousSteamAppId = $env:SteamAppId
try {
    $env:SteamAppId = '4200960'
    $arguments = @('-userpath', ('"{0}"' -f $profileDir), '-skipmovies', '-window', '-width', '1280', '-height', '720')
    Start-Process -FilePath $executable -WorkingDirectory $game -ArgumentList $arguments -PassThru
} finally {
    $env:SteamAppId = $previousSteamAppId
}
