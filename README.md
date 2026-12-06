# Thief2-Remastered-Nightdive
Github project to be able to import Thief 2 into Nightdive's 2026 remaster of Thief 1.

# Installation
1. Download the repository and extract it somewhere.
2. You'll need Powershell 7 for this, so open Powershell and run "winget install --id Microsoft.PowerShell -e"
3. Open Powershell and change directory to the location you extracted the repository to.
4. Now run "pwsh -ExecutionPolicy Bypass -File '.\scripts\Import-Thief2.ps1'" then "pwsh -ExecutionPolicy Bypass -File '.\scripts\Deploy.ps1'" This will import Thief 2 into Thief 1 Remastered and apply the scripting fixes currently available.
