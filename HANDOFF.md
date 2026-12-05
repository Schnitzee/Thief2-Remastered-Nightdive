# Development handoff

## Current state

Running Interference is complete on Normal in the remaster. The cleared-route playtest recorded all three objectives, zero kills, and five knockouts. The remaster unlocked Shipping… and Receiving as the next mission. The trace captured the whistle range, the original route, the door picking and conversation, and all three actors reaching extraction. The player also verified the restored basement guard conversation in a fresh run.

The deployed payload includes the Running Interference mission DML and scripts, a shared object script file, and `gamesys.dml`. The gamesys DML moves Garrett's fourth script to a donor so the remaster can attach `NDPlayer`. The torch diagnostic probe was removed after the isolated stimulus run.

## Deploy and roll back

From the workspace in PowerShell 7, with the remaster closed:

```powershell
./scripts/Deploy.ps1
./scripts/Rollback.ps1 -BackupId <printed-backup-id>
```

Each deployment snapshots the previous and incoming versions of changed files under `backups/<id>/` before applying the payload. Roll back successive deployments in reverse order. Deployment and rollback stop on unexpected file changes.

The current deployment receipts, from newest to oldest, are `20261205-133500-36a0bade`, `20261205-131251-27fad8a8`, `20261205-130350-baae1a0d`, and `20261205-125737-d09ace22`.

## Reproduce the playtest

1. Run `./scripts/Start-Playtest.ps1 -Trace` on the Windows desktop. The launcher uses a workspace profile for game settings, saves, and the Dark script log. KEX itself still opens its standard engine log.
2. In the remaster, open **Campaign**, double-click **Thief II: The Metal Age**, and start a fresh **Running Interference** on Normal. Skip the briefing with Escape and select **Play Mission**.
3. Let Basso finish the briefing at the gatehouse. Select **Birdcall** with the inventory wheel and press Enter to use it. Check the whistle and the signal objective.
4. Scout and clear the original route. Verify that Basso advances through the mission's route markers, picks Jenivere's door, has the original conversation, and escorts her back outside. Return Garrett to the original extraction area with both characters alive.
5. Check the mission results and `.local/playtest/remaster/darkscript.log` for `[T2Compat miss1]` messages. Retest on Hard and Expert, including their additional objectives, after the Normal route completes.

The standard launcher can be used for ordinary play. Start on a fresh mission when testing newly deployed DML or script attachment changes.

To inspect a workspace quicksave without changing it:

```powershell
node tools/dark-db.mjs .local/playtest/remaster/saves/Thief2/quick.sav --quest Basso Jenivere Player
```

## Converting the remaining campaign scripts

Run the inventory from the workspace.

```powershell
$game = 'F:\Steam\steamapps\common\Thief The Dark Project Remastered'
New-Item -ItemType Directory -Path .local/validation -Force | Out-Null
node tools/audit-campaign.mjs (Join-Path $game 'fms\Thief2') $game |
    Set-Content -LiteralPath .local/validation/campaign-audit.txt
```

The audit follows the original mission order and reaches script properties through object donors. It lists exact native module filenames and same-name Squirrel ports. A name match is a lead for the runtime check. The torch relay is an example of a native name match with different behavior.

Use `tools/dark-db.mjs` to locate the assigned script, object, and links. Check original script documentation and the installed mission data for message names, timing, and the relevant engine services. Implement a shared class when its behavior applies across missions. Use a fingerprinted mission DML slot replacement when behavior belongs to a particular object or when a named native class conflicts. Verify the original interactions and all objectives in a fresh mission, then record the result in [COMPATIBILITY.md](COMPATIBILITY.md).

## Remaining work

- Verify Running Interference on Hard and Expert. Check tutorial cues and save and restore during the escort.
- Check the scope of the base achievement patch. The Garrett script-slot adjustment was verified in the completed Normal run.
- Restore and verify Shipping… and Receiving next. Continue in campaign order using the script inventory in [COMPATIBILITY.md](COMPATIBILITY.md).
