# Thief2-Remastered-Nightdive
Github project to be able to import Thief 2 into Nightdive's 2026 remaster of Thief 1.

# Installation
1. Download the repository and extract it somewhere.
2. You'll need Powershell 7 for this, so open Powershell and run "winget install --id Microsoft.PowerShell -e"
3. Open Powershell and change directory to the location you extracted the repository to.
4. Now run "pwsh -ExecutionPolicy Bypass -File '.\scripts\Import-Thief2.ps1'" then "pwsh -ExecutionPolicy Bypass -File '.\scripts\Deploy.ps1'" This will import Thief 2 into Thief 1 Remastered and apply the scripting fixes currently available.

## Compatible HD pack

The repository's `thief2_hd.kpf` is stored with Git LFS. In a Git checkout, run `git lfs install` and `git lfs pull` before deploying. By default, `Deploy.ps1` installs that pack at `mods/thief2_hd.kpf` and sets `mod_hd` to `thief2_hd` in `fms/Thief2/campaigninfo.json`. For deployments with a custom `-Payload`, pass `-HdPack` to include a KPF from the workspace. A source tree without the archive applies the campaign payload only.

Deployment records the previous pack and campaign metadata in its backup receipt. To restore both, run `./scripts/Rollback.ps1 -GamePath $game -BackupId $backupId` with your installation folder and the ID printed during deployment.
