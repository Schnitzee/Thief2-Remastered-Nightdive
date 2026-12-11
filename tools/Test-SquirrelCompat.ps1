#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Compiler)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$compilerPath = (Get-Command $Compiler -CommandType Application).Source
$workspace = Split-Path -Parent $PSScriptRoot
$validation = Join-Path $workspace '.local/validation'
$bytecode = Join-Path $validation ("syntax-$PID.cnut")
[void][IO.Directory]::CreateDirectory($validation)

Push-Location $workspace
try {
    $scripts = @(Get-ChildItem -LiteralPath 'campaign/sq_scripts' -Filter '*.nut' -File)
    foreach ($script in $scripts) {
        & $compilerPath -c -o $bytecode $script.FullName
    }
    Write-Output "Compiled $($scripts.Count) campaign scripts."
    $results = & $compilerPath 'tools/tests/shared-scripts.nut'
    Write-Output $results
    if (-not ($results -match '^Passed headless ')) {
        throw 'The Squirrel assertions did not reach the completion marker.'
    }
} finally {
    if (Test-Path -LiteralPath $bytecode) {
        Remove-Item -LiteralPath $bytecode
    }
    Pop-Location
}
