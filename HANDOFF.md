# Development handoff

## Current state

Running Interference uses a campaign-local Squirrel port for the whistle and Basso rescue scripts. Remaster playtests confirmed the original whistle schema, the signal objective, Basso's inbound route, picking Jenivere's door, their conversation, and the start of the escort. The scout-free Normal run failed after both characters started out. A cleared-route extraction and campaign transition are still open.

The campaign database and original modules are still the imported files. The rescue payload is `miss1.mis.dml` and `sq_scripts/t2_running_interference.nut`. The temporary diagnostic script and aliased OSM were rolled back. The workspace also stages a campaign gamesys DML to free an `NDPlayer` slot on Garrett.

## Deploy and roll back

From the workspace in PowerShell 7, with the remaster closed:

```powershell
./scripts/Deploy.ps1
./scripts/Rollback.ps1 -BackupId <printed-backup-id>
```

Each deployment snapshots the previous and incoming versions of changed files under `backups/<id>/` before applying the payload. Roll back successive deployments in reverse order. Deployment and rollback stop on unexpected file changes.

## Reproduce the playtest

1. Run `./scripts/Start-Playtest.ps1 -Trace` on the Windows desktop. The launcher uses a workspace profile for game settings, saves, and the Dark script log. KEX itself still opens its standard engine log.
2. In the remaster, open **Campaign**, double-click **Thief II: The Metal Age**, and start a fresh **Running Interference** on Normal. Skip the briefing with Escape and select **Play Mission**.
3. Let Basso finish the briefing at the gatehouse. Select **Birdcall** with the inventory wheel and press Enter to use it. Check the whistle and the signal objective.
4. Scout and clear the original route. Verify that Basso advances through the mission's route markers, picks Jenivere's door, has the original conversation, and escorts her back outside. Return Garrett to the original extraction area with both characters alive.
5. Check the mission results and `.local/playtest/remaster/darkscript.log` for `[T2Compat miss1]` messages. Retest on Hard and Expert, including their additional objectives, after the Normal route completes.

The standard launcher can be used for ordinary play. Start on a fresh mission when testing newly deployed DML or script attachment changes.

## Remaining work

- Finish the full rescue and difficulty checks in Running Interference. Validate tutorial cues, guard interactions, save and restore, and the transition to Shipping… and Receiving.
- Verify the Garrett script-slot adjustment and the scope of the base achievement patch.
- Use the campaign audit to find the next missing or different scripts in each original mission. See [COMPATIBILITY.md](COMPATIBILITY.md).
