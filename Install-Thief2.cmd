@echo off
where pwsh.exe >nul 2>nul
if errorlevel 1 (
    echo PowerShell 7 is required. Install it with:
    echo winget install --id Microsoft.PowerShell -e
    pause
    exit /b 1
)
pwsh.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-Thief2.ps1"
set "installerExitCode=%ERRORLEVEL%"
pause
exit /b %installerExitCode%
