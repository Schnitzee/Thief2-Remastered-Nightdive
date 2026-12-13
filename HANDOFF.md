# Development handoff

## Current state

Campaign-only receipt `20261213-155850-f6b35d08` deployed development through `0e81a20`. Receipt `20261213-160352-202e75a2` deployed the stakeout fix from `8bb748b`. The grouped Normal test confirmed Mosley's authored drop and stakeout dispatch, Trail's second-eye effect release, and Soulforge's complete physical manufacturing sequence and extraction through staged inputs (V2). [Courier evidence](EXPERIMENTS.md#trace-the-courier-cemetery-exit) · [Trail evidence](EXPERIMENTS.md#trail-of-blood-phantoms-and-skull-portal) · [Soulforge evidence](EXPERIMENTS.md#soulforge-guiding-beacon-installation)

Trace the Courier's letter now requests its original focus and reading voice-overs (V1). Check both during a natural handoff run.

Odometer displays ignore joint frame events and can resume after a load with stale busy state (V1). Test the Shipping, Framed and Kidnap keypads with accepted and rejected codes and a save during wheel movement.

The common patrol trap now handles Running Interference 454 → 223 using the same scoped logic already used in Trace the Courier and Kidnap. The authored Once and NoOff flags passed headless checks (V1). [Patrol evidence](EXPERIMENTS.md#linked-street-and-excavation-patrols)

Headless model comparison found joint mismatches on control panels, footlockers and Framed's big clock. Their campaign aliases and the missing clock script passed attachment, compilation and rollback checks (V1). For future runs, write the output of `audit-campaign.mjs --json` to a file and pass it to `audit-switches.mjs --interactions --compatibility <inventory> --json`. The interaction output is the final argument to `check-interactive-models.py <original> <pack> <interactions>`. [Model evidence and runtime queue](EXPERIMENTS.md#shared-switch-controls)

The five original NoOff release traps in Trail of Blood, Casing and Masks use their original input flags and existing contents (V1). Check the original portal release and both mansions' letter/note circuits in the grouped runtime pass. [Release evidence](EXPERIMENTS.md#shared-switch-controls)

Headless switch checks now reject interrupted primary joint strokes and duplicate rotate callbacks (V1). The runtime queue begins with the Framed switch and fireplace, then the same rotate donor in Blackmail and Life of the Party. [Switch evidence](EXPERIMENTS.md#shared-switch-controls)

Vine arrows reuse native rope deployment and recover the Thief II vine model, clump, and attachment mask rules. Directed wood and grate impacts and vine-clump cleanup passed. A Frogbeast egg hatched and its Frog AI dealt ten damage to an opposing guard through the original engine path. Clean vine deployment `20261213-025013-2e0eed44`. Inventory inputs, climbing, retrieval and saved deployed vines remain open. [Tool evidence](EXPERIMENTS.md#vine-arrows-and-frogbeast-eggs)

The First City Bank vault door now opens when frobbed after the original puzzle releases the lock. An actual click opened it on a copy of the reported Expert save (V3). Clean deployment `20261213-024933-6ec256d2` applies to the existing save. [Vault evidence](EXPERIMENTS.md#bank-vault-and-blackmail-discovery)

The player verified Framed's fireplace statue in their copied Expert quicksave (V3). A separate replay measured both grates opening and closing. Clean receipt `20261212-213809-2722ed34`. [Fireplace evidence](EXPERIMENTS.md#framed-evidence-and-vault)

The shared gas-lamp fix and textured flame are deployed under receipt `20261212-214433-8be5ecf9`. Directed tests put out Framed's gas lamp and torch and Eavesdropping's Mechanist gas lamp at their original fixtures. The Mechanist flame displayed a textured turquoise plume and went out with the light (V2). Check real arrows and near misses, guard relights, other models and classic rendering. Body hover is open at the Eavesdropping lookout roof and other locations. [Lighting and body evidence](EXPERIMENTS.md#gas-lamps-torches-and-body-height)

Framed's Watch notice and Masks' letter from Duma now use the corrected page boundaries from the original installation's higher-priority archive. Production receipt `20261212-215550-b8c34e47` matches both files byte for byte, with deployment and rollback checked on a fixture (V1). In-game text layout and page turns remain open. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

Eight original streamed environmental music schemas now use buffered playback with their original markers and timing. Directed playback established the village cue was starting about 16 seconds late in the remaster and played in full when buffered (V2). Clean campaign receipt `20261212-175836-931c57a2`. Check the other seven schema variants and the two adaptive scores during normal gameplay. [Ambient cue evidence](EXPERIMENTS.md#environmental-music-and-streamed-cues)

Trail of Blood's village map now updates optional goal 1. After a staged placement beside the map on Normal, actual pickup changed the journal's optional objective to a green checkmark (V2). Reconciliation of a previously held map was tested headlessly. Campaign-only receipt `20261212-174323-3632b385` deployed the fix. Check automap page 3, save/load and the remaining difficulties. [Village map evidence](EXPERIMENTS.md#trail-of-blood-village-map)

Eavesdropping's original key selection and Garrett's Normal and Hard exit cue now match the original script (V1). Clean receipt `20261212-173018-facacb8c`. Verify the cue alongside the conversation, physical wax tools, key return and extraction. [Eavesdropping evidence](EXPERIMENTS.md#eavesdropping-victory-handler)

Kidnap's Cavador now uses the original AI-mode notification for escort-watch cleanup (V1). Verify a natural knockout, guard behavior, carrying through the Lost City entrance and extraction in the grouped Kidnap test. [Kidnap evidence](EXPERIMENTS.md#kidnap-patrol-and-excavation-sensors)

Soulforge banks loose ingredients by type at the original physical inputs. Normal staged drops and directed controls produced two regulating rounds, a flux spheroid and a mine bulb (V2). The bellows conveyor again made the first beacon stage. Group the remaining physical slots, optional outputs, manual controls, installation, extraction and save/load. [Manufacturing evidence](EXPERIMENTS.md#soulforge-ingredient-stock-and-physical-contacts)

Clean campaign-only receipt `20261212-172748-882ed49a` applies these two scripts. The installed mission list matches the original archive.

The blood trail and six general stain donors use the original geometry and palette-keyed textures through campaign-local aliases (V1). Deployment `20261212-172346-661c98aa` applies the fix. Check the reported Trail of Blood location and actor stains with HD graphics enabled. [Blood decal evidence](EXPERIMENTS.md#blood-decals-and-original-geometry)

Continue on `codex/development` with progression-critical fixes and atomic pushes. V1 covers static checks, V2 directed engine checks, V3 natural player or AI interactions, and V4 a complete playthrough. Keep diagnostic payloads, logs, and results under `.local/`. Batch runtime checks by shared dependencies.

Blackmail and Soulforge's four healing fonts and Precious Cargo and Masks' 18 rain emitters now have their original script handlers (V1). Group gameplay checks for healing, the three-minute cooldown, save and load, and weather option changes. [Font and rain evidence](EXPERIMENTS.md#healing-fonts-and-weather-audio)

Noisemaker arrows identify themselves through the original AI sound schema. A staged Soulforge drop confirmed the actual collision signal (V2 sender). Check a normal bow shot, selective audibility, return to patrol, and overlapping arrows (V1 receiver). [Noisemaker evidence](EXPERIMENTS.md#noisemaker-signals-and-ai-investigation)

Soulforge's eight antenna handles use the shared reversible lever. In a directed Normal run, the fifth physical swing completed the goal and reversing it cleared the goal (V2). Hard and Expert have headless threshold checks. Verify physical player input, quickload and extraction. [Antenna evidence](EXPERIMENTS.md#soulforge-antenna-switch-stops)

The Bank lobby conversation hands guard 326 back to patrol. The directed replay added its four watch links and measured six seconds between the voice relay inputs (V2). The loot cue remains V1. Verify the audible lines, natural guard patrol and loot pickup. [Bank lobby evidence](EXPERIMENTS.md#bank-lobby-dialogue-and-patrol-handoff)

The Bank vault's six knobs report their original settled positions. A Normal replay rejected a mixed pattern, opened and unlocked the vault from all-off, then reached all six direct inputs at all-on (V2). Manual frobs and save/load remain open. [Vault evidence](EXPERIMENTS.md#bank-vault-and-blackmail-discovery)

Casing's original sixteen confrontation guards now respond to native high alert and positive-HP dead mode (V1). Test real detection and a knockout with the original reversed goal before progressing to Masks. [Confrontation evidence](EXPERIMENTS.md#casing-the-joint-to-masks)

Casing's library clue bits now use the original campaign quest scope. The migration runs when leaving a Casing save that used mission scope (V1). Verify a partial set of clues carries over and the remaining books still advance the original reward and ghost audio. [Library carryover evidence](EXPERIMENTS.md#casing-the-joint-to-masks)

Combat bots restore their original alert-dependent steam pulses through the inherited `RoboSteam` slot (V1). Include their idle, alert and return states when checking a real security circuit. [Steam evidence](EXPERIMENTS.md#combat-bot-steam-pulses)

Running Interference and Framed now use a campaign-local name for the original silence sample in their adaptive scores (V1). The standard deployment applies it and `Deploy.ps1 -GamePath <path> -MusicOnly` applies it independently. Compare natural theme triggers and transitions in those missions, then trace any ambient music reports through the schema and sample layers. [Adaptive music evidence](EXPERIMENTS.md#adaptive-mission-music)

The scouting orb now preserves the remaster's native crouch model selection with the original `garcrh` in campaign-local `fm.cfg` (V1). Test standing and crouched throws, both returns, and saved remote view before updating the verification grade. [Scouting orb evidence](EXPERIMENTS.md#shipping-player-and-prop-reports)

The shared fixture controller covers the 65 original dual-joint switches and seven camouflaged books. It reads the original joint endpoints between strokes because the remaster rewrites its direction flags at the halt. The player's copied Expert Framed save passed repeated lamp and secret-book use (V3) after the correction. Use `node tools/audit-switches.mjs <Thief II path> --json` to inspect donors, states and targets. Batch a Shipping book, a Running Interference electric switch and a Precious Cargo hatch with a save during movement. Existing verified native and scoped switch paths remain in use. [Switch evidence](EXPERIMENTS.md#shared-switch-controls)

The paired-button visual correction is deployed under receipt `20261212-042218-346add89`. It is shared by the native bedroom adapter and the other dual-joint fixtures. `node tools/audit-switches.mjs <Thief II path> --verify-paired` checks the original model, paired coordinates, and primary joint of all 65 instances. Confirm the visible top and bottom positions with the lamp on and off (V1 until visually checked).

Both original `TrapRelay` donors now use the flag-aware receiver (V1). The fixture audit lists structural reachability through each circuit. Include several relay-backed controls in the next grouped run, such as Framed's book and camera, the bank vault, and Soulforge's manufacturing selector. The verified Running Interference torch override stays in place. [Circuit evidence](EXPERIMENTS.md#shared-switch-controls)

The shared sconce donor adds all four previously unported rotate-only controls. Bank and Soulforge capacitors retain their authored timing. Kidnap's flagged requirement gate retains the original latches. These attachments and circuit checks are V1. [Circuit evidence](EXPERIMENTS.md#shared-switch-controls)

The Sliding On/Off donor restores the original handle axis for 37 levers, and Blackmail's ambush button honors its authored one-shot flag (V1). The native lift and call-point routes were checked against the original databases. Group runtime coverage for the original switch, gate, and lift circuits before promoting their status. [Switch evidence](EXPERIMENTS.md#shared-switch-controls)

The shared quest receiver now handles every operator authored for `QuestVarTrap` (81 inherited assignments). Include the map-page latches, Casing and Masks library bits, and the Courier counter correction in grouped runtime verification (V1). The switch inventory includes 23 native pressure plates and their circuits. [Switch evidence](EXPERIMENTS.md#shared-switch-controls)

The deployed shared switch batches passed a five-path replay on a copy of the player's Expert Framed save (V2). Lamp, inverted secret-book circuit, ordinary lever, sconce and both elevator stops cycled. Only the two earlier physically exercised paths retain V3. Clean switch deployment receipts are `20261212-043923-ba4733af`, `20261212-044325-dadbf05e` and `20261212-044700-4765c58a`. The test window was closed and the diagnostic patch was rolled back.

Kidnap's route note selects the original text for Cavador's chosen route, and Precious Cargo's `M14B14` scroll now starts at the first page the native reader expects (V1). Verify both in an active mission and after reload. General readable layout and cutoffs remain open. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

Shipping now counts each of seven authored spice bags once from the player pickup, with the original threshold on Expert (V1). Test a fresh Expert run and the guard's carried bag. Existing inflated checkpoints remain open. See the [spice evidence](EXPERIMENTS.md#shipping-spice-pickup-accounting).

Shipping directed checks verified invisibility and slowfall expiry, the standing Garrett model while the orb is active, and camera power signal behavior. Scoped geometry aliases cover the secret lift painting and the Sliding On/Off lever. Check physical input, the orb's crouching stance, and the affected readable and sound reports. See the [player and prop evidence](EXPERIMENTS.md#shipping-player-and-prop-reports).

Track campaign parity cases in [THIEF2-PARITY-BACKLOG.md](THIEF2-PARITY-BACKLOG.md). Trail of Blood's six original ruby placements preserve `StdKey` and now consume only the held stone used to unlock an empty eye. The first Normal socket and its save/reload passed a staged check (V2). Clean deployment `20261211-090912-cf04489a` contains the two production files. Verify the second insertion and transit, then test Hard and Expert and old checkpoints. See the [ruby evidence](EXPERIMENTS.md#trail-of-blood-phantoms-and-skull-portal).

Ten street patrol traps in Trace the Courier and three escort and excavation patrol traps in Kidnap reuse the tested linked receiver (V1 for these attachments). Group checks with the complete Courier handoff and Cavador's three routes. See the [patrol evidence](EXPERIMENTS.md#linked-street-and-excavation-patrols).

Shipping's nine original warehouse doors inherit the closed-panel renderer from their gamesys archetype. Vulkan tests recovered bay 0457's upscaled panels in both the checkpoint that reproduced the black door and a copy of an earlier player save (V2, clean deployment `20261212-013251-eed4c4c9`). The prior keypad cycle passed in both graphics modes. Group remaining visual and keypad checks across the other bays. See the [door and toggle evidence](EXPERIMENTS.md#shipping-bay-0457-and-the-graphics-option).

Masks now has its original goal text at the remaster's language-neutral path and a startup fallback that fills the missing Cultivator discovery state. The text-only deployment `20261211-080644-b6eddfd1` restored the first briefing objective (V2). Campaign deployment `20261211-081233-50bce861` adds the headlessly tested state and reveal changes (V1). Retest the full briefing and in-game list, including the letter read and unread paths and an existing Masks save. [Masks objective evidence](EXPERIMENTS.md#masks-objective-display-and-initialization)

Eavesdropping deployment `20261211-081626-e542badb` adds the native `VictoryCheck` handler alongside `ListenClosely` on the original `PlayerFactory` start (V1). Batch a runtime check of its authored loot, wax, key, and exit objectives. [Eavesdropping victory handler](EXPERIMENTS.md#eavesdropping-victory-handler)

The Bank's optional Hall of Records clue uses the shared quest setters through its original book and recording links (V1, deployment `20261211-081928-fcf9d090`). Verify both pickup orders when checking the Bank's objective progression. [Bank Hall of Records objective](EXPERIMENTS.md#bank-hall-of-records-objective)

Framed's start marker retains native victory handling and now has a scoped casualty tracker (V1). Verify real knockouts, attributed kills, a kill after a knockout, and save/load on the authored difficulty variants.

The same batch restores the authored alarm failure on Hard and Expert in Framed and the Hard innocent casualty rules in Trace the Courier and Masks (V1). Include inactive difficulty controls in the grouped runtime check.

Ambush!, Trail of Blood, and Kidnap have the shared `LastMissionLoot` implementation (V1). Check the three original purses after real transitions, including an empty carryover and Trail of Blood's separate bonus goal adjustment.

Soulforge's three original blueprint readers retain their inputs and difficulty assignments. Clean deployment `20261211-081839-c2a4f201` restricts the reveal and switch tracking to the authored antenna goal for the selected difficulty (V1). The mocks exercise Normal, Hard and Expert through the original five-, six- and seven-switch thresholds. Group physical reading, the original voice reply, the opening manufacturing chain, and save/load while switches are active in the runtime check.

Campaign-only deployment `20261210-052743-e3f8e5ba` applies the seven files through `6d5f94f` from `.local/objective-circuits-6d5f94f`. All installed hashes match the checked sources. The deployment retained the active HD pack selection and used no diagnostic payload. Runtime verification of this batch remains pending.

The compatible pack used as the expansion's baseline retains 843 custom terrain textures and the stable sky resources. Running Interference → title → Ambush! → title → quit passed on Vulkan (V3) with that pack. The [custom HD pack experiment](EXPERIMENTS.md#custom-hd-pack-mission-reload) records the original access violation, the baseline build and rollback.

`tools/Build-Release.ps1` packages the current Git commit's campaign payload and installer with the full HD pack. Players extract the ZIP and run `Install-Thief2.cmd`. Setup uses the existing original-game importer and deployment receipt scripts, and repeat installations retain the existing campaign.

Casing and Masks completed two directed Normal transitions (V2). Casing's original clock, staircase and exit advanced the campaign. Masks inherited both tested letter states and adjusted the secret total after a directed native discovery call. The original mask and Cultivator objectives advanced through engine events. The trace runner and evidence are described in [EXPERIMENTS.md](EXPERIMENTS.md#casing-the-joint-to-masks). Scoped clean deployment `20261206-204736-30ed8d6c` includes the tested clock and library changes. The V1 confrontation handler remains in source for a separate test.

Running Interference is complete on Normal in the remaster. The cleared-route playtest recorded all three objectives, zero kills, and five knockouts. The remaster unlocked Shipping… and Receiving as the next mission. The trace captured the whistle range, the original route, the door picking and conversation, and all three actors reaching extraction. The player also verified the restored basement guard conversation in a fresh run.

Running Interference's authored knockout objective stayed open at seven and completed at eight during a directed Expert run (V2). The player's Expert mission record now reports six completed objectives, 13 knockouts and zero kills. Check whether a save created before the patch picks up the new attachments.

The V1 difficulty batch also restores Shipping's fifth-spice objective and Casing's Hard and Expert secret totals and Expert automap objective. Group those checks with the existing mission routes before raising their verification status.

Precious Cargo and Kidnap now use the shared quest setter on their original reading and progression circuits (V1). Test both missions in order on Expert. Include the captain's log objective change, Cavador's room entry and exit, and the original Lost City escape.

The V1 dual-joint switch follow-up waits for the authored halt and sends the pending state on the original link. In Running Interference, switch 440 controls electric light 236. Include it, the elevator switch pair, the locker lever and the display-case lever in the next physical input check.

The bedroom switch uses native `StdLever` with a scoped adapter for its opposed joint. Directed toggles verified native movement and a linked light state change in both directions (V2). Running Interference's hidden speed potion also has native secret credit through the new `FrobFind` port (V1). Campaign-only receipt `20261210-042300-2198881f` deploys both changes. Check both manually. The shared HD model candidate list is recorded in [EXPERIMENTS.md](EXPERIMENTS.md#shared-hd-model-candidates).

The previous local pack, `.local/hd-models/thief2_hd_expanded_fitted.kpf`, contains the expanded model set and the Running Interference folding table fit confirmed in-engine (V2). It remains available through the campaign-local deployment `20261210-045704-e2d51fcd`. The manifest and rebuild command are in [the expanded pack notes](EXPERIMENTS.md#expanded-pack).

Thief II selects the campaign-local `hd-models/thief2_hd_expanded_objects_mesh_4x_png.kpf` under clean deployment `20261210-215001-9513a66b`. The same verified archive is published as `thief2_hd.kpf` for the GitHub installer. The 648 object and 81 mesh upscales preserve original texture proportions (V1). Running Interference reached Game Mode on Vulkan, the wall ivy stayed solid near and far, and Basso used the supplied PNG during a marked fallback comparison (V2). See [the build notes](EXPERIMENTS.md#upscaled-object-textures) for the CSV, rebuild recipe and DDS crash evidence.

Campaign-only deployment `20261210-033411-4cf1adea` contains the eight checked files from the Expert objective and switch batch through `8c3fc7c`. The first grouped gameplay check should cover Running Interference's existing Expert quicksave and a fresh start, then Shipping's spice and Casing's secret and mapping goals. The JSON campaign audit lists original goal fields, difficulty ranges, quest directives and their linked objects.

The campaign uses the verified Running Interference DML and Squirrel port, the shared object scripts, and `gamesys.dml`. The gamesys DML moves Garrett's fourth script to a donor so the remaster can attach `NDPlayer`.

The first library batch adds the reusable camera and turret scripts and three general AI handlers. First City Bank and Trust uses its original guard summoners, lobby camera response, door messages, and difficulty selection. Soulforge uses its original bot stations and room speakers. Its one-shot intro relay has a fingerprinted slot replacement generated from `tools/attachments/miss16-camera-relay.json`.

Trail of Blood now uses the shared `Phantom` and `TrigOBBPlayer` ports. The player verified phantom appearances and transit through the skull on Normal. The bounds trigger respects the teleporter's original two-socket lock. Both rubies still stay in inventory after use. The failed consumption experiment and temporary test positioning were removed from the deployed campaign.

Trail of Blood's V1 `FixLootGoal` port reads the three original difficulty traps targeting bonus goals 3, 4 and 5. Test a real transition with loot from Trace the Courier to confirm the new goals count only loot earned in Trail of Blood. [Original loot adjustment](https://thiefmissions.com/telliamed/scripts2.html#FixLootGoal)

Dewdrop's original doll and ghost scripts now activate and fade in a staged Normal run. The probe exercised two attackers, three distant attackers, and three attackers with one nearby. The last case summoned the ghost once and issued the world flash. The ghost's voice call reported failure, and combat blinding still needs a natural test. The clean deployment receipt is `20261206-150432-c227668f`.

Eavesdropping restores the bell, the Karras and Truart conversation, and linked random key selection. The player verified the bell and dialogue. A Normal diagnostic verified variant 1, wrong and right wax impressions, inventory and goal changes, and returning the key to its original room. Physical tool use, full dialogue timing, other variants, and save/load remain open.

The shared scouting orb port restores camera attachment after the existing engine throw. Shipping… and Receiving verified the inventory throw, a settled orb becoming the camera, and native Attack returning the view. The player accepted the orb for now and verified native mechanical eye zoom. Prioritize mission-specific events in campaign order on `codex/development`.

In Shipping… and Receiving, a Normal key-service test verified that the original metal gear changes the gearbox model and unlocks its linked gate. The player verified the shipping label swap on Expert.

Framed's Normal diagnostics verified both evidence deposits and that retrieving the evidence clears their objectives. The original keypad circuit now accepts the correct suffix, animates its four display wheels, opens the vault door, and disables the vault camera while the code matches. A different suffix closes the door and restores the camera. Mosley's key unlocked the original records-room door. The test returned the key to its original desk position through the engine's containment and position services.

Framed's cave sconce now operates its original secret door. A Normal playtest used the sconce three times and verified open, closed, and open door states. A second sconce opened its door when activated by a script message in the same run. The clean campaign deployment is `20261206-091034-86006863`. The other sconces and secret discovery credit still need checks.

Shipping… and Receiving reused the same decimal trigger and odometer. A Normal check in the same game launch as Framed verified that a code with a leading zero reaches the original switch and opens its linked bay door. Keep the physical controls, additional codes, reset timing, sound, and save and load checks open.

An Ambush! Normal diagnostic verified objective reveals and completion through the original apartment, coat-hook lever, Shalebridge key, gate and exit room. The remaster recorded three objectives, zero kills and zero knockouts. Manual play and another difficulty remain open.

The Bank retains native knob animation and requirement traps. The missing lever poll and stable relay were ported, and seven scoped inverters reuse `T2TrapRelay`. Normal diagnostics exercised both authored knob combinations and observed the vault and lock response, then completed the collection objective with the original wax cylinder. The shared recording played through its schema callback. The original 60-frob and eight-hour fallback is implemented and still needs a directed test.

Blackmail passed `BL-01` on Normal (V2). Directed entry into its authored discovery room triggered the original conversation, retired the confrontation goal and revealed the evidence goal. Engine containment completed evidence collection after a directed bedroom entry. The loot and extraction objectives remain separate. A manual route, pickup and loadout recording still need checks.

Soulforge's Karras opening passed `SF-AUDIO-INTRO` with 77.348 seconds of playback in a fresh Normal game. The game recording matched the opening, middle, and tail of all four original clips. The clean campaign deployment receipt is `20261206-211221-f8f65cbf`. The clip buffers and original speaker routing are documented in [EXPERIMENTS.md](EXPERIMENTS.md#soulforge-opening-speech-audio).

The Soulforge voice-delay receivers and sermon hall metaproperty trigger are V1 ports on the development branch. Test the five- and twenty-second delays, opposite inputs sent in quick succession, and the two sermon hall recipients in a later batch.

Soulforge passed five directed Normal scenarios (V2). The HIPStage0 fixture respected its cap and issued a replacement. Both voice relays preserved their independent five- and twenty-second delays. The sermon trap applied the original donor to both actors. All five flames changed visibility and heat in both directions. The original belt 1389 carried a real HIPStage0 into bellows slot 907 and the original machine produced HIPStage1. The player also moved on the belt. Check manual drops into the other machine slots, natural pickup and refills, and downstream audio and AI behavior.

The V1 `PlayerTally` and `Loadup` pair covers both original inventory handoffs. Verify that Trace the Courier → Trail of Blood and Precious Cargo → Kidnap transfer supplies once, including after save/load. Check the separate loot tally during those same transitions.

Trace the Courier has an **unverified draft** for letter tracking and release, Mosley's original stakeout dispatch, the four linked patrol traps, the Pagan's pickup and ambush, and portal cleanup at the existing `MawBounds` trigger. Two staged Normal runs ended when Mosley spotted Garrett before dropping the letter. The draft was archived for Git review and the diagnostic payloads were rolled back from the installed campaign. Resume with a full handoff and ambush check in a fresh mission. The workspace probes and traces are under `.local/courier-handoff-probe/` and `.local/validation/`.

The Expert pickpocket objective passed `TC-04` (V2). The live objective stayed open at five staged successes, completed at six, and failed after the probe reset the statistic and made too few valid pockets available. Test six real thefts during the same natural handoff, ambush, and portal run.

The original cemetery relay can now remove and restore the Pagan's pause-marker watch link. The remaining Pagan ambush handlers and the in-game sequence still need verification.

Soulforge candidate `e54564a` adds the shared machine contacts, original manufacturing recipes and difficulty-specific antenna goals. Normal directed checks `SF-01`, `SF-02`, and `SF-03` passed through all five recipe stages and the authored socket. The original antenna manager advanced and cleared the goals as four active switches changed to five and back to four. With the bellows conveyor now checked, verify the gauge and node on the linking inputs, the rolling and sealing pairs, the fusing input and controls, manual socket use, and Hard and Expert antenna thresholds. The scoped diagnostics were rolled back.

The Courier and Soulforge clean deployment receipt is `20261207-022233-85fb2163` from `.local/dec7-verified-release`. The five-file payload uses the source at `5f52bbb`. The shared quest device file excludes Framed's unrelated V1 exit voice handler for this deployment. The Courier and Soulforge diagnostic payloads were rolled back and the game was closed.

Masks uses the original Cultivator discovery cue and separate collection objective. Directed engine messages verified both state changes. The original audio cue and manual interaction still need checks.

## Import, deploy and roll back

For an existing Thief II import, open PowerShell 7 in this repository with the remaster closed and run:

```powershell
./scripts/Deploy.ps1
```

Enter the Thief Remastered installation folder at the prompt. For a fresh import or deployment with explicit paths, use:

```powershell
$original = Read-Host 'Original Thief II installation root'
$game = Read-Host 'Thief Remastered installation root'
./scripts/Import-Thief2.ps1 -Thief2Path $original -GamePath $game
./scripts/Deploy.ps1 -GamePath $game
```

The importer creates a fresh campaign and refuses an existing `fms/Thief2` directory. Supply the same remaster path and the printed receipt ID to roll back:

```powershell
./scripts/Rollback.ps1 -GamePath $game -BackupId '<printed-backup-id>'
```

Each deployment snapshots the previous and incoming versions of changed files under `backups/<id>/` before applying the payload. Roll back successive deployments in reverse order. Deployment and rollback stop on unexpected file changes.

The library batch deployment receipts, from newest to oldest, are `20261205-184649-a81b6945`, `20261205-184217-23c36b05`, `20261205-183505-3c1cbd2e`, and `20261205-183020-1d7f8994`. Earlier Running Interference receipts are `20261205-133500-36a0bade`, `20261205-131251-27fad8a8`, `20261205-130350-baae1a0d`, and `20261205-125737-d09ace22`.

The Trail of Blood production deployment receipt is `20261205-235204-4de2e85a`. The two test deployments were rolled back before applying it.

The Eavesdropping production deployment receipt is `20261206-002454-a85e416f`. The temporary listening-room and recording probes were removed before deployment.

The scouting orb production deployment receipt is `20261206-004028-293869a7`.

The Shipping and Framed keypad deployment receipt is `20261206-012520-9d32ca44`. The audited patch files match the working tree and the original mission databases match the source hashes.

The Eavesdropping wax and key-return deployment receipt is `20261206-013417-40d9c92f`. The temporary placement and inventory probe was rolled back first.

The Bank and Blackmail deployment receipt is `20261206-014821-ef72fd41`. The mission diagnostic attachments and helper messages were rolled back before the campaign scripts were applied.

The Trace the Courier portal deployment receipt is `20261206-015322-15da845e`. The installed mission database still matches the original.

The Trace the Courier letter deployment receipt is `20261206-015839-779e8e17`. The generated patch changes the letter's first script slot and leaves the original mission database intact.

The cemetery pause trigger deployment receipt is `20261206-020513-88860bba`.

The Soulforge Guiding Beacon deployment receipt is `20261206-020222-e30fb4e0`. The installed mission database still matches the original.

The Masks Cultivator discovery deployment receipt is `20261206-020400-acbd4d9f`.

The Framed secret credit and Precious Cargo hatch animation deployment receipt is `20261206-151754-69c791d2`. The combined diagnostics were rolled back before deploying the two verified script files. The Normal evidence is in `.local/validation/mission-audit-batch-darkscript.log`.

The Kidnap patrol, sensor, and Cavador deployment receipt is `20261206-152249-2cb17d92`. The diagnostic DML and shortened sensor timer were removed before the clean script deployment. The Normal observations and remaining natural-play checks are in [EXPERIMENTS.md](EXPERIMENTS.md#kidnap-patrol-and-excavation-sensors).

## Reproduce the playtest

The workspace profile isolates saves and settings. It still reads the installed campaign. Select the test mission from the normal campaign menu. Keep diagnostic changes to the mission list out of the installed campaign. Deployment rejects payloads containing `MISSFLAG.STR`.

Run the syntax and headless behavior checks with a standalone Squirrel 3.2 compiler. The behavior checks exercise the actual campaign classes with mocked engine services. Use them before a grouped remaster playtest.

```powershell
./tools/Test-SquirrelCompat.ps1 -Compiler ./.local/squirrel/build/sq.exe
```

The workspace compiler was built from the upstream `v3.2` tag. The compiler and generated bytecode stay under `.local`. The checks cover suspicious doors, dual-joint switch input and completion, and terrain swap directions. [Squirrel 3.2 source](https://github.com/albertodemichelis/squirrel/tree/v3.2)

1. Run `./scripts/Start-Playtest.ps1 -GamePath $game -Trace` on the Windows desktop. The launcher uses a workspace profile for game settings, saves, and the Dark script log. KEX itself still opens its standard engine log.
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
$game = Read-Host 'Thief Remastered installation root'
$original = Read-Host 'Original Thief II installation root'
$fm = Join-Path $game 'fms\Thief2'
New-Item -ItemType Directory -Path .local/validation -Force | Out-Null
node tools/audit-campaign.mjs $fm $game --original $original |
    Set-Content -LiteralPath .local/validation/campaign-audit.txt
node tools/audit-campaign.mjs $fm $game --original $original --json |
    Set-Content -LiteralPath .local/validation/campaign-inventory.json
node tools/test-script-attachments.mjs $fm
node tools/test-security-traces.mjs .local/validation/security-framed-darkscript.log .local/validation/security-bank-soulforge-darkscript.log
```

The inventory follows the original mission order and records concrete object IDs, script slots, donor chains, link directions, and difficulty properties. It lists class descriptors and hashes from installed original and native modules, local Squirrel declarations, and DML slot assignments. Use `tools/script-dispositions.json` for evidence-backed status and service dependencies. A native name match is a lead for the runtime check. The torch and Soulforge intro relays are matched names with different behavior.

For the recorded security experiment, the workspace-only stimulus raised camera 1586 in Framed, camera 935 in the bank, and camera 64 in Soulforge using `AI.SetMinimumAlert`. The Soulforge stimulus waited 95 simulation seconds. The opening camera 828 used its own engine detection. The test used a copy of the mission selection record for access to later missions, and the standard profile was read for that copy and the engine log. In gameplay, start a fresh mission and approach the cameras normally to test native detection, turret firing, bank guard movement, and the Soulforge bot routes. The trace checker uses the directed experiment's recorded logs.

Use `tools/dark-db.mjs` to locate the assigned script, object, and links. Use the original module and mission data to establish messages, state, timing, and services. Translate shared classes first and retain already equivalent native implementations. Use `tools/render-script-patch.mjs $fm <manifest.json>` for a narrowly scoped DML replacement. The manifest checks the fingerprint, original slot, inherited scripts, and any relevant properties and links before generating the patch. Review a generated block alongside existing DML before applying it to a live campaign. Verify actual gameplay in a fresh mission and record the result in [COMPATIBILITY.md](COMPATIBILITY.md).

### Comparing original objectives

Run these commands after setting `$game`, `$original`, and `$fm` above. Extract only the campaign order and original English goal tables. Keep the extracted resources and JSON under `.local/`.

```powershell
$reference = '.local/references/original-objectives'
New-Item -ItemType Directory -Path "$reference/intrface", "$reference/strings" -Force | Out-Null
$interfaceArchive = Join-Path $original 'RES/intrface.crf'
$tables = @(tar -tf $interfaceArchive | Where-Object { $_ -match '^miss[0-9]+/english/goals\.str$' })
if ($tables.Count -ne 15) { throw 'Expected fifteen original English goal tables.' }
tar -xf (Join-Path $original 'RES/strings.crf') -C "$reference/strings" MISSFLAG.STR
tar -xf $interfaceArchive -C "$reference/intrface" @tables
$auditJson = node tools/audit-campaign.mjs $fm $game --original $original --original-resources $reference --json
if ($LASTEXITCODE) { throw 'Campaign objective audit failed.' }
$auditJson | Set-Content -LiteralPath .local/validation/parity-campaign-audit.json
($auditJson | ConvertFrom-Json).objectiveMatrix | ConvertTo-Json -Depth 30 |
    Set-Content -LiteralPath .local/validation/parity-objective-matrix.json
```

The [objective baseline](PARITY-MATRIX.md) records all 45 initial lists. The JSON also records original text, objective flags and thresholds, and recognized quest-device links. Compare runtime objective reveals, retirement, failure, and extraction separately.

## Remaining work

- Prioritize progression-critical interactions in [COMPATIBILITY.md](COMPATIBILITY.md), including the unfinished Soulforge chain and courier handoff. Then verify scouting orb recovery and a second throw, positive damage return, the activation flash, and save and restore of the camera state.
- Verify the full Eavesdropping audio sequence, alternate listening room, other location variants, manual wax tools, and save/load. In Life of the Party, confirm the remaining five recordings and the final objective transition.
- Finish the ruby checks on Normal, Hard and Expert, including both insertion orders and checkpoints made before the new attachment. Leave the original socket locks and native reusable keys in place.
- Verify Running Interference on Hard and Expert. Check tutorial cues and save and restore during the escort.
- Check the scope of the base achievement patch. The Garrett script-slot adjustment was verified in the completed Normal run.
- Verify manual keypad and gear use in Shipping… and Receiving and manual keypad and key use in Framed. Check natural Framed and bank security response on fresh runs. Preserve campaign order for mission completion and difficulty checks.
- Verify the Bank knobs by hand, the Hall of Records and deposit box, and normal cylinder playback from inventory. Check Blackmail's manual discovery, evidence pickup and extraction.
- Assess high-reuse class families from the inventory, especially body carrying, noisemaker and suspicious behavior, timed potions, and the remaining robot lifecycle. Check native equivalents and the source service dependencies before translating them.
- Verify camera power switches, turret firing and shutdown, bank guard arrival and difficulty variants, and saving and loading during an active alarm or announcement.
