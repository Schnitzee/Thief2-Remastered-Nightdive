# Thief2-Remastered-Nightdive
Github project to be able to import Thief 2 into Nightdive's 2026 remaster of Thief 1.

# Installation

1. Install the original Thief II, Thief Remastered, and PowerShell 7. You can install PowerShell 7 with `winget install --id Microsoft.PowerShell -e`.
2. Extract the release ZIP and close Thief Remastered.
3. Double-click `Install-Thief2.cmd` and enter the installation paths when prompted. The installer copies Thief II from your own installation, applies all included campaign fixes, and installs the compatible HD pack. If the campaign is already imported, it updates the fixes and HD pack.
4. Start Thief Remastered and select **Thief II: The Metal Age** under **Campaigns**.

To pass the installation paths directly, run this from the extracted folder in PowerShell 7:

```powershell
./Install-Thief2.ps1 -GamePath $game -Thief2Path $original
```

The release ZIP contains the full HD pack and requires no Git or Git LFS on the player's machine. It uses the original mission and media files already on that machine. See [COMPATIBILITY.md](COMPATIBILITY.md) for gameplay verification.

## Compatible HD pack

The repository's `thief2_hd.kpf` is stored with Git LFS. In a Git checkout, run `git lfs install` and `git lfs pull` before deploying. By default, `Deploy.ps1` installs that pack at `mods/thief2_hd.kpf` and sets `mod_hd` to `thief2_hd` in `fms/Thief2/campaigninfo.json`. For deployments with a custom `-Payload`, pass `-HdPack` to include a KPF from the workspace. A source tree without the archive applies the campaign payload only.

Deployment records the previous pack and campaign metadata in its backup receipt. To restore both, run `./scripts/Rollback.ps1 -GamePath $game -BackupId $backupId` with your installation folder and the ID printed during deployment.

## Build a release ZIP

From a Git checkout with the full HD pack, run `./tools/Build-Release.ps1 -Version preview-1`. It packages the current commit's installer, compatibility fixes, and HD pack and writes a ZIP and its SHA-256 file under `.local/releases/`. Upload both files as assets on a GitHub release.
