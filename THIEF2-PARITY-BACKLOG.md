# Thief II Remastered — original-game parity backlog

**Reviewed baseline:** `Schnitzee/Thief2-Remastered-Nightdive`, `main` at `9469e0c` (merge PR #29, December 12, 2026). The development checkout was fast-forwarded to that merge after confirming both tips had identical project files.

**Objective:** every original Thief II mission, difficulty, interaction, conversation, AI behavior, item, objective, and campaign transition should function as in the original game, while retaining compatible remastered rendering. This is a living validation backlog, not a claim that every listed feature is currently broken. The original installed game and original mission/gamesys resources are the behavioral oracle. Items labeled as additional parity audits are proposed coverage, not diagnosed defects.

## 0. Operating instructions for Codex

- Follow `AGENTS.md`. Work under `F:\Thief2-Remastered-Compatibility`; keep diagnostics, extracted proprietary resources, test profiles and evidence under `.local/`. Use the original game and Remastered installs as read-only inputs except for approved, backed-up deployment targets. Do not change the ordinary player profile or unrelated campaigns. Reconcile the existing HD deployment path with the project's documented backup/rollback policy.
- Continue on `codex/development`, sync with current `main` without losing outstanding work, make small coherent commits, and push checked batches. Keep `HANDOFF.md`, `EXPERIMENTS.md`, `COMPATIBILITY.md` and `tools/script-dispositions.json` aligned. Do not publish diagnostic payloads, original mission/media files or other proprietary resources without authorization.
- Preserve original mission databases, AI routes, difficulty and quest semantics; prefer narrowly scoped campaign-local DML and Squirrel ports. A matching native class name is not proof of equivalent behavior. Do not add shortcut completion triggers, force quest flags, remove guards or change routes in production to work around a broken interaction. Do not replace art or gameplay to hide a defect.
- Evidence grades (existing project convention): V1 static/headless; V2 directed engine checks; V3 natural player/AI interactions; V4 complete playthrough. A diagnostic completion is not a natural playthrough. Keep negative/edge cases and save/load results separate. Use the weakest applicable grade until the required evidence exists.
- For each item record ID, original reference (mission, difficulty, object IDs, original class and link data), expected behavior, actual behavior, evidence paths, branch/commit, test environment, status, and remaining variants. Mark `not started`, `blocked`, `failed`, `V1`, `V2`, `V3`, or `V4` as appropriate. Do not declare parity from silence in logs or a successful mission load. If manual input cannot be performed, produce a precise player checklist and leave that item pending.
- Priorities: **P0** progression blockers and crashes; **P1** difficulty, shared systems, fidelity of mission events; **P2** presentation, noncritical interactions, and expanded regression. Test dependencies in batches, but do not combine unrelated fixes without being able to isolate regressions.

## 1. Establish and expand the verification infrastructure

- [ ] **INF-01 (P0)** Capture source commit, installed original and remaster versions, original mission/gamesys hashes, active KPF hash, renderer, settings, save provenance, and actual deployed DML/script hashes. Compare each with the intended build. Start from fresh missions as well as preserved workspace saves.
  - **Recorded for `745170a`.** `.local/validation/parity-deployment-baseline.json` contains the two executable versions and hashes, Vulkan settings and checkpoint hashes, active HD hash and source/deployed file hashes. All 16 databases match byte for byte. The 37 tracked campaign files match after accounting for line endings and trailing whitespace. Repeat capture for subsequent runtime profiles and deployments.
- [ ] **INF-02 (P0)** Re-run the existing static campaign audit against both installed games. Enumerate script modules/classes, effective inherited slots, metaproperties, object IDs, link directions/data, timing, flags and difficulty. Reconcile with `tools/script-dispositions.json`, including classes missing from that registry. Inventory mission-local same-name classes separately (e.g. `SpecialGoals`).
  - **V1 interaction and model coverage.** The expanded audit reports 8,463 candidates. The model comparison confirmed joint mismatches on control panels, footlockers and Framed's big clock. Their aliases and the clock script are implemented. Hatch 1362 and flatcar 126 still need motion and collision checks. [Evidence and runtime queue](EXPERIMENTS.md#shared-switch-controls)
  - **V1 baseline refreshed.** `.local/validation/parity-campaign-audit.json` reports 231 referenced classes, of which 45 are marked uninvestigated. `SpecialGoals` in Framed and Casing represents separate original implementations. `Lugged` merits comparison with the remaster's existing `Corpsed` before adding another carry handler. Per-instance timing and link data coverage is incomplete. [Original carry scripts](https://thiefmissions.com/telliamed/scripts.html#Lugged)
  - **PR #29 refresh.** `.local/validation/parity-resume-inventory.json` covers 322 class names, 231 with concrete or inherited references and 35 still marked uninvestigated at that baseline. All 15 mission databases and the gamesys match the original installation byte for byte. The inventory also surfaces runtime-only archetype assignments such as `ActiveFlashMine` that have no preplaced instances.
- [ ] **INF-03 (P0)** Build a machine-readable original objective matrix for all 15 missions and three difficulties: goal text, visibility, initial/active/reversed/optional/bonus status, prerequisite and retirement links, thresholds, failure rules, victory and extraction. Compare against remaster data and runtime journal; do not infer goals from walkthroughs when original data is available.
  - **V1 baseline implemented.** The original order and flags, 141 objective records, 45 visible-goal lists and 15 English tables match the imported data. The [matrix](PARITY-MATRIX.md) and local JSON distinguish masks' authored missing state from startup behavior. Dynamic prerequisites, victory/failure sequencing and journals need engine checks.
- [ ] **INF-04 (P1)** Inventory every authored conversation, ambient/one-shot schema, Victrola, read-aloud line, room/OBB trigger, key, lock, secret, quest device, and script-controlled interactable. Give each a test ID, difficulty scope and expected result. Inspect runtime-only object creation as well as static placements.
- [ ] **INF-05 (P1)** Run the checked-in Squirrel compiler/headless tests, attachment checks and applicable trace assertions. Expand assertions for inheritance, flag combinations, duplicate messages, timer cancellation, persistence and negative cases. Use real original fixtures for object IDs and values. A mocked service call does not prove the engine service works.
  - **V1 ruby cases passed.** The runner requires its completion marker because the standalone interpreter can return zero after a script assertion error. Attachment checks exercise all six actual ruby IDs and both authored lock links against the original and installed campaign databases.
- [ ] **INF-06 (P1)** Compare original vs remaster using matching difficulty, equivalent inventory, equivalent trigger sequence and deterministic random choice where possible. Record natural random branches too. Capture audio, state before/after, screenshots or video, and engine logs. Keep temporary probes out of clean installs.
- [ ] **INF-07 (P0)** Establish a smoke suite for clean import, updated import, rollback, startup, restart, quit, two or more different missions in one process, campaign switching, save/reload and crash-log timestamps. Run after each substantive batch.

Existing commands (from `HANDOFF.md`; run in PowerShell 7 at the repo root):

```powershell
$game = 'F:\Steam\steamapps\common\Thief The Dark Project Remastered'
$original = 'F:\Steam\steamapps\common\thief_2'
$fm = Join-Path $game 'fms\Thief2'
New-Item -ItemType Directory -Path .local/validation -Force | Out-Null
node tools/audit-campaign.mjs $fm $game --original $original --json |
    Set-Content -LiteralPath .local/validation/campaign-inventory.json
node tools/test-script-attachments.mjs $fm
./tools/Test-SquirrelCompat.ps1 -Compiler ./.local/squirrel/build/sq.exe
./scripts/Start-Playtest.ps1 -GamePath $game -Trace
```

Check script arguments against current source before using. Reuse `tools/render-script-patch.mjs`, `tools/dark-db.mjs`, `tools/scenarios/`, `tools/attachments/`, `tools/test-compat-results.mjs`, and `tools/test-security-traces.mjs` rather than creating parallel test systems. The existing trace checker expects the appropriate recorded log inputs; it is not a universal gameplay checker.

## 2. P0 progression blockers and newest unverified fixes

These are the first engineering batches to execute, then close the detailed mission cases in section 4.

- [ ] **CORE-01 — Trace the Courier → Trail of Blood:** prove Mosley's complete original route, letter release, Pagan pickup, cemetery pause and ambush, retreat/fade and actual portal transition without forcing the success path. The current letter chain is an unverified draft; prior staged attempts failed on detection. Check both failure and success paths.
  - **V2 Normal drop and stakeout.** The original patrol and drop fired while a probe repositioned Garrett. The fix posts five immediate stakeout outputs and schedules the three original 30-second routes. Continue with actual letter use, Pagan pickup, ambush, exit and carryover. [Courier evidence](EXPERIMENTS.md#trace-the-courier-cemetery-exit)
- [ ] **CORE-02 — Trail of Blood ruby consumption:** used rubies remain in inventory despite unlocking sockets. Trace actual native tool frob and key event delivery; compare original consumption semantics. Keep the already-working socket model transitions and two-ruby lock, block duplicate use, and avoid altering every key globally. Test zero/one/two rubies, both insertion orders and save/load.
  - **V2, first Normal socket and reload.** The original difficulty pairs are 487/696, 868/894, and 937/938. The mission patch attaches a consumption observer to those objects and leaves `StdKey`, `TransformLock`, and the original `Lock` links to 103 and 719 in charge. Actual use input after staging consumed 487 and unlocked 364 while 696 stayed held and the portal stayed locked. Resaving after a fresh process loaded the one-ruby checkpoint preserved the inventory and both socket states. All six attachments passed V1 checks. Clean deployment receipt `20261211-090912-cf04489a`. See [Trail of Blood evidence](EXPERIMENTS.md#trail-of-blood-phantoms-and-skull-portal).
- [ ] **CORE-03 — Soulforge complete manufacturing and exit:** prove all five original beacon stages through physical input/conveyor/contact, not just directed messages; include gauge/node, rolling/sealing pairs, fusing and correct socket, original replenish behavior, active antenna threshold for each difficulty, reversal and final extraction.
  - **V2 Normal physical recipe and extraction pass.** Original conveyor and tray contacts produced all five recipe outputs. Directed controls, the native socket, the reversed and restored fifth antenna, and staged entry to the original outside room reached the completed mission screen. Natural inputs, optional recipes and Hard/Expert remain open. [Grouped result](EXPERIMENTS.md#soulforge-guiding-beacon-installation)
  - **V2 Normal antenna repair.** Directed toggles moved the original handles, completed at five, and cleared at four after the fifth moved back. Headless checks cover the 6/7 thresholds and reversal. Manual inputs and save/load are pending. [Antenna evidence](EXPERIMENTS.md#soulforge-antenna-switch-stops)
- [ ] **CORE-04 — Masks startup and progression:** latest V1 initialization and difficulty fixes plus V2 text fix must survive fresh starts and old saves. Verify all briefing and in-game goals, letter read/unread, Cultivator discovery/reveal, authored mask requirements, pickup and extraction. Compare Casing carryover.
- [ ] **CORE-05 — Eavesdropping victory:** latest V1 restoration of native `VictoryCheck` alongside `ListenClosely`; play a full natural mission through loot, genuine wax, key return, and original exit; test reversed objectives and decoy wax.
- [ ] **CORE-06 — Bank Hall of Records:** newest V1 completion/retirement receivers; exercise both book/recording orders and independent vault, cylinder and exit objectives. Do not let an optional clue gate victory incorrectly.
- [ ] **CORE-07 — Precious Cargo → Kidnap:** newly restored V1 reading, boarding, Cavador and extraction receivers; complete actual submarine boarding, transition, carryover, Cavador abduction and Lost City escape.
- [ ] **CORE-08 — Failure and victory circuits:** validate Framed casualties (5/2/0 by difficulty), Hard/Expert alarm failure, Trace the Courier and Masks Hard innocent-casualty failure, Running Interference Expert knockout threshold, Shipping fifth spice, Casing secret/map goals, and Soulforge 5/6/7 antenna selection. Test inactive variants do not fail or prematurely complete missions.
- [ ] **CORE-09 — Render stability:** reproduce the original shutdown/next-mission test and expand to all missions with current combined PNG object/mesh pack. Preserve the stable sky baseline; diagnose crashes before expanding assets. Prior DDS reader crashes and sky-replacement crash experiments are documented, not presumed solved on all machines.

## 3. Shared engine and script-library parity

### Player, inventory, tools, damage and physics

- [ ] **SH-01 (P1)** Audit original carry/throw/drop/frob of bodies and props: conscious vs knocked-out vs dead, pickup limitations, collision, hiding bodies, placement on slopes/stairs, water, save/load while carrying; compare original AI discovery/reactions.
- [ ] **SH-02 (P1)** Native weapon/tool inventory, blackjack directional/alert restrictions, sword damage, bow draw and arrow types; original ammo stack use, recoverability, water-arrow torch behavior, fire/rope/vine/moss/noisemaker/gas and other available tool effects. Audit source behavior rather than assuming every item is identical across games.
  - **V2 vine arrows and Frogbeast eggs.** The shared patch restored vine deployment on wood and metal grates, with the ordinary rope arrow rejected on the same grate. Native egg impact hatched a Frogbeast that damaged a hostile guard. Test inventory inputs, climbing, recovery, break effects and save/load. [Tool evidence](EXPERIMENTS.md#vine-arrows-and-frogbeast-eggs)
- [ ] **SH-03 (P1)** Noisemaker and suspicious object responses; projectile stimuli, AI investigation/return, alarm interactions; compare timings and range. Test rope/vine attachments, climbing and retrieval where authored.
  - **V2 sender, V1 receivers.** A staged physical drop in Soulforge verified that a real collision supplies the original AI signal with that projectile's ID. Verify selective audibility, native travel, overlapping arrows and return to patrol after a natural shot. [Noisemaker evidence](EXPERIMENTS.md#noisemaker-signals-and-ai-investigation)
- [ ] **SH-04 (P1)** Timed potions and powerups (speed, invisibility, breath and healing where present), activation, duration, stacking, expiry, audiovisual cues and save/load. Check player death, drowning and damage states.
  - **V1 healing fonts.** The original four-point heal and three-minute recharge are restored on the three Blackmail fonts and one Soulforge font. Check natural use, visible feedback, and save/load during recharge. [Font evidence](EXPERIMENTS.md#healing-fonts-and-weather-audio)
- [ ] **SH-05 (P1)** Scouting orb: already verified throw/settle/view/Attack return in directed testing; finish activation flash, moving vs settled speed gate, damage-triggered camera return, pickup/rethrow, inaccessible orb, multiple orbs and saved camera state. Mechanical eye zoom is player-verified; compare controls and limits with original.
  - **Standing V2, crouching V1.** The standing model and restoration were observed in the remaster. Campaign `fm.cfg` now gives the native crouch path its original `garcrh`, and the orb preserves that selection. Confirm both bodies in the camera view and restore from a saved remote view.
- [ ] **SH-06 (P1)** `PhysARContact`: Shipping cauldron and both Soulforge cauldrons deliver/remove correct stimuli on real contact and separation. Check repeated contacts and save/load.
- [ ] **SH-07 (P1)** `NoticesPlayerBumps`: 32 authored AI across seven missions; natural repeated collisions, original one-second moderate alert floor, preservation of externally changed alert floors, restoration and persistence.
- [ ] **SH-08 (P1)** Stats and rewards: loot credit, pickpockets, knockouts, kills, innocents, secrets, discovered map areas and mission results. Compare attribution of indirect kills, finishing unconscious AI and failed/aborted missions with original.
- [ ] **SH-09 (P1)** `PlayerTally`, `Loadup`, `LastMissionLoot`, `FixLootGoal`: real Courier→Trail, Cargo→Kidnap and preceding Ambush transition; empty/nonempty inventories and loot, CombineType and stack counts, purse pickup/credit and Trail bonus goals; no duplicate loadout or loot on reload/restart. Verify read/unused mission carry variables persist only where authored.

### Security and AI lifecycle

- [ ] **SEC-01 (P1)** `CameraAlert`, `CameraAlert2`, `LobbyCamera`, `CameraKiller`: natural player sighting/occlusion, idle/alert models, output links, alert decay, disable/re-enable, destruction, timed alarm reset, different difficulties and saved alert state. Test real camera links in Framed, Bank, Soulforge and all other authored assignments.
- [ ] **SEC-02 (P1)** `TurretAlert`: actual targeting and shots, sleep/wake, multiple cameras with overlapping alerts, delayed shutdown, loss of sight and save/load. Ensure alarm disable affects only linked devices.
- [ ] **SEC-03 (P1)** `GuardSummoner`, `SummonableGuard`: real dispatch, arrival, routes, return to patrol, cleanup, cooldown and repeated alarms. `AIKillerWork`, `AIKillerLong`, `AIKillerHX`, `CameraKiller`: verify difficulty-specific randomized selection and linked cleanup without respawning on reload.
- [ ] **SEC-04 (P1)** `BotStationManager`/`BotStationBot`: door opening, robot departure, arrival at authored markers, patrol handoff, alert release, obstruction, dead/missing bots and saved state.
- [ ] **SEC-05 (P1)** `WorkerRobot`: both original search signals, 17-second search interval, high-alert camera deployment/interruption, recovery. `RobotSlayScript`: native slay on dead mode with positive HP, destruction effects and no repeated events. Compare combat, damage vulnerabilities and death behavior for original servants/combat bots and other robot variants.
  - **V1 CombatBot steam.** Restored the authored particle attachments, pulse cap, and alert-dependent timing. Check effects in a real patrol, pursuit, and recovery. [Steam evidence](EXPERIMENTS.md#combat-bot-steam-pulses)
- [ ] **SEC-06 (P1)** `CleanUpAttack`, `NoPingBack`, `SlayHaltSpeech`, `Karras`: death/knockout, attack abort, correct donor/relay use, speech interruption, no stale or repeated links. Test actual actor-driven priest relay separately from camera-driven intercom.
- [ ] **SEC-07 (P1, additional audit)** Original guard/civilian/creature patrol and alert semantics, sound/light perception, pursuit, investigation, combat, retreat, unconscious/dead body discovery, door suspicion, flee/help calls and conversations. Compare representative archetypes and each unique AI script assigned by the audit; include nonhuman enemies and mission-specific scripted overrides.

### Locks, triggers, switches and objective devices

- [ ] **DEV-01 (P1)** `StdDoor`, `StdKey`, `TransformLock`, `TrapDoorLock`, `DiffBasedKeyDst`, `DoorTranslator`: every distinct lock/door flag pattern, correct/wrong key or pick, locked state, transform and region masks, reusable vs consumed key, sound, persistence. Keep Ruby fix scoped.
- [ ] **DEV-02 (P1)** `SecurityDoor`/`InstantiateSuspicious`: both starting orientations, native state messages, per-instance flags, guard reactions and save/load.
- [ ] **DEV-03 (P1)** `DoubleButton` (65 authored instances), `StdLever`, scoped rotate/lever adapters: physical player frob and projectile input where authored, opposed joints, halt/end state, simultaneous input, linked results, both directions and save/load. Cover elevators, hatches, lights, lockers and case switches.
  - **Framed V3, other instances V1.** Existing Expert checkpoint reproduced the first-use-only behavior. Repeated player interaction with light switch 684 and book 1863 worked after the controller began checking the saved joint position. Use the 15-mission fixture manifest to select more targets. Prior bedroom and Framed sconce evidence applies to their scoped paths. [Switch audit and evidence](EXPERIMENTS.md#shared-switch-controls)
  - **Paired pose V1.** The shared follower compensates for the two opposite model axes across all 65 paired switches, including the native bedroom adapter. Check the top button pressed on On and the bottom button pressed on Off, plus both end states after reload.
  - **Slider and momentary V1.** All 37 Sliding On/Off controls use the authored handle geometry and Blackmail's one-shot button retains both target links and its once-only lock. Native lift routes are present. Batch both slider orientations with the linked device, lift reversing and the Blackmail trigger.
- [ ] **DEV-04 (P1)** `NumberButton`, `Odometer`, `TrapRevert`: real frobs/projectiles, leading zeros, valid/invalid codes, digit roll, reset timing, feedback audio, authored targets and save/load. The seven original odometers are in Shipping, Framed and Kidnap. Filtering joint callbacks and recovering a stopped display from a saved busy state passed headless checks (V1).
- [ ] **DEV-05 (P1)** `TrapRelay`, `TrapSetQVar`, `TrigQVar`: enumerate every original flag/operator combination; prove inversion, once, reset, delay, lock, off/on, initialization, inactive difficulty and reversal as authored. Some native same-name implementations are known mismatches. Test scoped ports against unchanged original cases.
  - **V1 relay attachments.** Both shared relay donors use original Thief II flag and chance behavior. Soulforge's capacitor circuit retains one relay and Running Interference's voice relay retains its separate sound script. [Circuit evidence](EXPERIMENTS.md#shared-switch-controls)
  - **V1 timing and requirement gates.** Four bank capacitors, the Soulforge selector and Kidnap's flagged two-input latch use the original rules. Runtime and in-progress saves remain open. [Circuit evidence](EXPERIMENTS.md#shared-switch-controls)
  - **V1 quest receiver.** All five authored `QuestVarTrap` operators use a shared implementation. Compare initial and saved states after natural reader, map-page and switch input, including the Courier's subtraction. [Circuit evidence](EXPERIMENTS.md#shared-switch-controls)
- [ ] **DEV-06 (P1)** `TrigRoomObject`, `TrigRoomDeposit`, `TrigOBBPlayer`, `TrapTeleporter`: real room/bounds entry/exit, carried vs dropped objects, multiple occupants, locking conditions, destination/orientation and one-shot/retrigger behavior; ensure saved occupancy is correct.
- [ ] **DEV-07 (P1)** `TrapFindSecret`, `SlayFind`, `FrobFind`, `TrackHid`: all authored discovery routes, duplicate prevention, negative cases, native secret count/hidden flag and Casing→Masks carryover. `SlayFind` assignments span ten missions.
- [ ] **DEV-08 (P1)** `TrapTexture`: all 16 authored bank and mansion switches; on/off material paths, radius, polarity, lock/once state and persistence. `Instrument`: original environmental sounds on world/inventory frobs across five mission databases.
- [ ] **DEV-09 (P1)** `VisitDecal` and native automap: Kidnap marker 786's 12 page-1 links, Casing Expert mapping, visited flags and persistence; compare original map notes, compass and location display.
- [ ] **DEV-10 (P1)** `TrapNonFinalComplete`, `SpecialGoals`, `PickPocketGoalScript` and shared goal setters: real original thresholds, reverse/inactive/optional/bonus semantics, failure and victory precedence, no duplicate callbacks. Resolve remaining same-name mission-local behavior independently.
- [ ] **DEV-11 (P2)** Investigate `TrolRoutePrinter` (Shipping patrol marker, unmatched class in documented experiment); determine whether it is debug-only or affects gameplay before implementing anything. `AICheatScript` is marked unused for ordinary play; keep excluded unless original behavior audit proves a production dependency.

### Audio and narrative

- [ ] **AUD-01 (P1)** Compare all original conversation trigger conditions, speaker positions, ordering, duration, subtitles/text where applicable, interruption, repeat eligibility and distance audibility. Inventory every conversation rather than only progression-critical ones. No forced playback that changes authored triggering.
- [ ] **AUD-02 (P1)** `BroadcastSchemaListNoRep`, `LoudspeakerRelay`: complete no-repeat cycle, original ramble timer, attack and opening suppression, moving between speakers, simultaneous alarms and mid-clip save/load. Preserve already verified four-part Soulforge opening audio.
- [ ] **AUD-03 (P1)** `TheRecording`, `Victrola`, `SoundGuy`, `ListenClosely`, `ConvJukebox`, voice-delay and letter handlers: natural world/inventory use, full untruncated playback, correct location/variant, callbacks, objective linkage, interruptions and save/load.
- [ ] **AUD-04 (P2, additional audit)** Compare ambient room audio, footsteps on terrain, impact/frob sounds, alarm and machinery loops, music, speech propagation/occlusion and underwater audio. Track silent or incorrect schemas back to original sound data and native API semantics.
  - **V1 asset baseline.** Both song definitions, all WAV paths and the original environment sound and schema sample chunks are present. Running Interference and Framed are the only authored `SONGPARAMS` tracks. Trace local cues and a guard on the Shipping catwalk in both engines. [Audio evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)
  - **V1 adaptive score repair.** Isolated the original Thief II silence sample in both authored scores. Headless checks preserve all 18 Music markers and every other score field. Compare repeated start/end markers, Framed's musical sections, and quickload before grading playback. Other missions still need their ambient cues traced. [Adaptive music evidence](EXPERIMENTS.md#adaptive-mission-music)
  - **V2 streamed ambient repair (village cue).** Its streamed playback discarded about 16 seconds of the opening. Buffering restored 71.555 seconds of audio. The same Stream flag is cleared on the eight authored environmental music schemas that use it, preserving 26 native triggers and all loop data. The remaining seven cues, repetitions, save/load and unrelated effects need comparison. [Ambient cue evidence](EXPERIMENTS.md#environmental-music-and-streamed-cues)
  - **V1 audio follow-up.** Prioritize the `m08tension`, `m04throb`, and `m11tunnel` sample lookups and timing. The Shipping catwalk material and its original footstep data match. Determine which schema the walking guard actually dispatches and where its volume is lost.
  - **V1 weather audio.** Ten Precious Cargo and eight Masks rain emitters now honor the original weather condition. Check changes from the game menu in both missions. [Rain evidence](EXPERIMENTS.md#healing-fonts-and-weather-audio)
- [ ] **AUD-05 (P1)** Compare the last line and page breaks in affected original readables. All 533 archived book files match the original at import (V1). Exercise ordinary scrolls, books, original multi-page ledgers and objective-bearing documents. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)
  - **V1 source repairs.** Framed's Watch notice and Masks' letter from Duma now match the readables used by the original installed game. Verify the final paragraph, the second page and the general reader layout in-game. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)
  - **V1 page index repair.** Precious Cargo's `M14B14` letter was the sole English title with a missing page index. Deployment fixes its first-page index and preserves all text. In-game display and the broader clipping reports remain open.

## 4. Mission-by-mission acceptance checklist (original campaign order)

All missions require fresh Normal, Hard and Expert completion in original order, original briefing/loadout/objectives and failure rules, loot/secret/stat accounting, original extraction and next mission unlock. Complete natural play (V4) separately from directed scenario tests. At least one mid-progression save/reload per mission plus each high-risk state; test difficulty-specific and random branches individually. Where an objective or event below is uncertain, verify against original source data first.

### 01 — Running Interference (`miss1.mis`)
Baseline: Normal completed; Expert result recorded with six goals/13 knockouts, threshold directed-tested. Preserve verified rescue and basement torch conversation.

- [ ] **RI-01** Birdcall inventory activation, original sound and 75-unit range, out-of-range rejection, Basso inbound markers, lock-picking Jenivere's door, conversation, outbound escort and all required actors reaching extraction alive. Compare wrong-order inputs and blocked route; save before signal, at the door and during escort.
- [ ] **RI-02** Tutorial cues and original basement water-arrow extinguish/guard conversation; no duplicate or premature speech. Real light switch and linked lamp, elevator switch pair, locker/display-case controls; both directions and physical activation.
- [ ] **RI-03** Hidden speed potion 364 gives exactly one secret on pickup, stats persist; check all other authored secrets and difficulty goals. Expert knockout goal remains incomplete at seven and completes at eight naturally; compare collateral deaths and old-save handling.
- [ ] **RI-04** Full natural Hard and Expert route and failure variants, then complete Normal regression.

### 02 — Shipping… and Receiving (`miss2.mis`)
Baseline: Expert label swap player-verified; gearbox, keypad and leading-zero circuit directed-tested on Normal.

- [ ] **SR-01** Physical warehouse keypads, all authored codes including leading zero, incorrect entries, resets, doors, odometer wheel movement, sound and tutorial prompts. Verify other keypad instances, not only tested bay.
- [ ] **SR-02** Metal gear pickup/use, gearbox model and gate, wrong item and repeated use; label swap and destination on Hard/Expert; label goal inactive on Normal as authored.
- [ ] **SR-03** Fifth spice requirement, real pickup counts, all cargo/loot/mission goals, cauldron contact and scouting orb behavior; manual extraction across difficulties.
  - **V1.** A reported checkpoint contained nine counter increments across seven authored bags. The counter now credits distinct player pickups and forwards the original fifth-bag threshold. Check a fresh Expert route and the guard's carried bag. [Spice evidence](EXPERIMENTS.md#shipping-spice-pickup-accounting)

### 03 — Framed (`miss4.mis`)
Baseline: Normal directed evidence/keypad/key tests, cave sconce manually verified, first secret credit directed-verified. Latest casualty and alarm ports V1.

- [ ] **FR-01** Both evidence deposits in exact original rooms, held vs dropped behavior, removing/replacing evidence reverses/restores goals, actual Mosley key pickup, records-room unlock and return to desk; wrong room/key and save/load.
- [ ] **FR-02** Physical vault keypad (valid/invalid suffix, display, reset), vault door and camera disable/re-enable polarity; original alarm/camera/turret response during natural play.
- [ ] **FR-03** Every torch sconce secret door, both directions and second secret credit, no duplicate awards. Original TimeToGo voice cue only when authored nonfinal goals satisfied; reversal if supported.
- [ ] **FR-04** Casualties limit 5 Normal/2 Hard/0 Expert as original; actual kills/knockouts, attribution and kill after knockout; Hard/Expert alarm restriction, inactive Normal condition; failure and exit via native victory logic.

### 04 — Ambush! (`miss5.mis`)
Baseline: directed Normal route completed, not full natural coverage.

- [ ] **AM-01** Original apartment discovery and objective reveals, physical coat-hook lever and hidden exit, Shalebridge key and gate, wrong key and locked gate behavior.
- [ ] **AM-02** Real transition from Framed with zero/nonzero carried loot, purse credit, authored guard pursuit/conversations and extraction through original exit. Hard/Expert variants and original failure conditions.

### 05 — Eavesdropping (`miss6.mis`)
Baseline: bell/conversation player-verified, wax/key return directed; native victory restoration V1 on latest main.

- [ ] **ED-01** Bell and full Karras/Truart conversation, alternate listening room, authored position/range and completion conditions, all random key location variants and audio cues.
  - **V1.** Confirmed nine selectable variants in the original module. The remaster debug override now honors that range, and saves that already selected the tenth placement keep their key location.
- [ ] **ED-02** Manual wax cube, genuine vs decoy key, putty knife, cutout, naming/containment/removal, delayed wax deletion; return genuine key to original room, reject wrong room/held key and verify reversal.
- [ ] **ED-03** Native victory with all required loot/wax/key/exit conditions in all difficulties; save/load mid-conversation and during wax/key sequence.
  - **V1.** Restored Garrett's once-only exit voice cue after completed goals 0–3 and original Normal or Hard loot. The Expert loot goal and native exit logic retain their original separate handling. [Eavesdropping evidence](EXPERIMENTS.md#eavesdropping-victory-handler)

### 06 — First City Bank and Trust (`miss7.mis`)
Baseline: directed Normal camera/startup/vault/recording checks; Hall of Records receiver latest V1.

- [ ] **BK-01** Random difficulty-specific camera, worker-bot and patrol omission; real lobby camera destruction/reset, turret/security and guard arrival/recovery. Test original selection counts and dependencies.
- [ ] **BK-02** Physical six-knob combinations (both valid patterns, mixed invalid), stable relay timing/cancellation, locking bar, actual vault/door/key use and save/load in both positions.
  - **V3 Expert vault door.** The manual-opening script now works on the reported quicksave once the original rod and lock have released. Full entry from a fresh mission and save/load after opening remain pending. [Vault evidence](EXPERIMENTS.md#bank-vault-and-blackmail-discovery)
  - **V2 Normal knob repair.** A directed replay moved the original handles, rejected a mixed pattern, opened the vault and unlocked the bar at all-off, then recorded all six direct inputs at all-on. Manual frobs and save/load remain open. [Vault evidence](EXPERIMENTS.md#bank-vault-and-blackmail-discovery)
- [ ] **BK-03** Genuine wax cylinder pickup and inventory recording, playback callback and simultaneous-use prevention; Hall of Records book/recording in both orders and objective retirement; original deposit box and loot/exit chain.
- [ ] **BK-04** Original 60-frob and eight-hour fallback (`FrobTracker`/`IveBeenFrobbed`), timing and reset without changing production timers; `TrapTexture` assignments and natural mission completion on all difficulties.
- [ ] **BK-05** Lobby conversation and patrol handoff, the six-second follow-up lobby line, and Garrett's loot comment. **V2** verifies patrol enable, four watch links and the six-second relay delay. **V1** for the loot cue. Verify physical trigger entry, the complete audible conversation, subsequent guard travel, and loot pickup. [Bank lobby evidence](EXPERIMENTS.md#bank-lobby-dialogue-and-patrol-handoff)

### 07 — Blackmail (`miss9.mis`)
Baseline: directed Normal room and evidence sequence V2.

- [ ] **BL-01** Manual discovery room, original guard conversation, retire confrontation goal and reveal evidence; bedroom entry and genuine evidence pickup through natural controls.
- [ ] **BL-02** Original loadout recording, loot/other difficulty objectives, independent extraction and save/reload before/after discovery. Check premature pickup/reversed order against original rather than forcing expected story state.

### 08 — Trace the Courier (`miss8.mis`)
Baseline: staged detection failure and Expert pickpocket threshold verified; successful original handoff remains unverified.

- [ ] **TC-01** Follow Mosley naturally from start to original stakeout/route traps; lookback, distance, detection before and after release, correct failure timing and quest state.
  - **V1 letter voice-over.** `GoalScroll` on 735 now plays both original cues. Verify world focus and closing the readable during the complete letter handoff.
  - **V1.** Ten remaining street traps now set patrol on their original linked actors. The market patrol's on/off behavior passed headless checks. See the [patrol evidence](EXPERIMENTS.md#linked-street-and-excavation-patrols).
- [ ] **TC-02** Letter drop/protection, Pagan pickup, wrong/premature pickup and reading, original ambush, pause-marker watch, retreat, cemetery and portal fade/transition; test save/load before drop, after pickup and during pursuit.
- [ ] **TC-03** Six real Expert pickpockets, five vs six and impossible target failure; Hard innocent casualty restriction; natural inventory/loot handoff to Trail of Blood with no duplicate supplies.

### 09 — Trail of Blood (`miss10.mis`)
Baseline: phantoms, socket insertion and two-ruby portal player-verified; rubies remain unconsumed.

- [ ] **TB-01** All six phantom conversations, correct visibility/50% fade where authored, actor restoration, room triggers, audio and one-shot behavior. Test all original ghost encounters and Maw eyeball plants.
- [ ] **TB-02** Both ruby sockets, model/lock change, actual consumed rubies, original 0/1/2-ruby portal gate and destination; save/load between insertions and after transit.
  - Follow CORE-02 for consumption evidence. The original native teleporter reached the Maw in prior V2 testing after both sockets unlocked. The latest Normal consumption candidate must repeat the second insertion and transit before this case is closed.
- [ ] **TB-03** Dewdrop original three-attacker threshold, nearby condition, summoning once, audible line, flash and natural enemy blindness, fade/removal, repeat and save/load; below threshold and distant negative cases.
- [ ] **TB-04** Courier carryover, carried loot purse and all three bonus loot adjustments (goals 3–5); original goals and mission ending on each difficulty. Check cave/portal liquid and fog presentation without altering gameplay.
- [ ] **TB-05** Pick up the village map and see the optional goal update. A Normal pickup after staged positioning ticked the objective in the pause journal (V2). V1 also covers a map already in inventory on load. Check the automap page, save/load and remaining difficulties.

### 10 — Life of the Party (`miss11.mis`)
Baseline: first Angelwatch recording player-heard, native callback verified; six files and authored links present.

- [ ] **LP-01** All six Karras recordings: physical activation, full audio, callback, completion at correct count, repeats/out-of-order use, and scripture reading through its separate receiver. Verify the current authored objective requirements per difficulty.
- [ ] **LP-02** Rooftop and Angelwatch conversations, elevators, alarms, security door, archer behavior, native AI/robot reactions, authored triggers/loot and exit. Validate all remaining authored interactions.
- [ ] **LP-03** Night sky, fog, rooftop visibility and traversal in classic and HD modes; original stealth/light exposure and fall/rope behavior. Do not globally disable fog or change mission visuals to mask another issue.

### 11 — Precious Cargo (`miss14.mis`)
Baseline: two hatch animations directed-verified; boarding and reading relays V1.

- [ ] **PC-01** All hatch variants and four dual-joint controls, physical open/close, reversed/forward joints, lock and transform behavior; save/load on submarine.
- [ ] **PC-02** Lotus original dialogue and dying request, scripture, captain's log, cargo manifest, exact objective reveals and reading flags; natural boarding, transition and inventory/loot tally into Kidnap.
- [ ] **PC-03** Original submarine/cargo route and water/underwater movement, stealth and difficulty conditions; no premature extraction or duplicate carryover.

### 12 — Kidnap (`miss15.mis`)
Baseline: route 2/sensor/casualty response directed-tested, other routes and progression relays remain open.

- [ ] **KD-01** All three Cavador patrol branches, original gates and linked guards, natural arrival/departure and cancellation on return; original four-minute sensor timer (diagnostic used eight seconds), locked doors and interruption/reload.
  - **V1.** Traps 726, 1894 and 1895 use the shared linked patrol receiver with their original targets and flags. The excavation no-off case passed headless checks. See the [patrol evidence](EXPERIMENTS.md#linked-street-and-excavation-patrols).
- [ ] **KD-02** Original Cavador knockout, guard watch removal, death fails survival goal; real carrying, room entry/exit, objective response, drop/re-pickup and original Lost City extraction. Check premature exit and missing/dead Cavador.
  - **V1.** The original `MrCavador` responds to the transition into Dead AI mode, which also covers a knockout. The port uses that native message to remove incoming watches from the two escort guards. The survival goal still fails separately on `Slain`. [Kidnap evidence](EXPERIMENTS.md#kidnap-patrol-and-excavation-sensors)
- [ ] **KD-03** Cargo carryover/loadout and purse, scripture, map marker's 12 linked locations, other goals and difficulty variants; save/load during patrol and while carrying target.
- [ ] **KD-04** Read Cavador's route note after natural selection of route 1, 2 and 3. Verify each original text and voice clue before and after save/reload.
  - **V1.** The shared quest-selected reader adapter restores `m15b01` through `m15b03`; native `StdScroll`, `TrigInvFrob` and original links are retained. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

### 13 — Casing the Joint (`miss12.mis`)
Baseline: directed Normal clock/staircase, letter/secret carryover and exit; confrontation port V1 draft.

- [ ] **CJ-01** Manual cuckoo key, both clock hands, locked adjustment, original one-minute timing, opening/closing staircase and secret credit; save/load before and after opening.
- [ ] **CJ-02** All library book/whisper states and natural ghost jukebox bounds entry; original positioning, audio and one-shot link removal; compare repeated visits and saves.
  - **V1 shared release trap.** Casing and Masks' notes and letters now use their original NoOff behavior, as does the Trail of Blood portal. Cycle the originating mechanisms and quickload after release. [Release evidence](EXPERIMENTS.md#shared-switch-controls)
  - **V1 library carryover.** The original difficulty handler initializes the campaign-scoped clue mask. Leaving an earlier Casing save migrates its existing clue bits. Verify a partially read set and the original remaining whispers and reward across the real Masks transition. [Library evidence](EXPERIMENTS.md#casing-the-joint-to-masks)
- [ ] **CJ-03** Karras letter read/unread paths, original voice line, inventory and discovery state; natural secret discovery and carryover into Masks, no duplicate secret total.
- [ ] **CJ-04** Hard/Expert secret goals, Expert map objective, original confrontation failure (`AICatchPlayer`) on actual detection/knockout; native exit and transition in all difficulties.
  - **V1 confrontation handler.** The original sixteen guards accept native high-alert notifications and the original positive-HP dead-mode condition. Moderate alert and zero-HP death do not trigger that script. Check physical detection and knockout. [Casing evidence](EXPERIMENTS.md#casing-the-joint-to-masks)

### 14 — Masks (`miss13.mis`)
Baseline: directed Normal objectives/carryover; first briefing goal text fixed V2; initialization, collection reveal, inactive guards V1 on latest main.

- [ ] **MK-01** Full original briefing and in-game objective texts for all difficulties, startup with and without Casing letter discovery and legacy save, original Cultivator cue/discovery/collection and visibility gates.
- [ ] **MK-02** Real pickups of original masks and Cultivator, first/wooden/three-mask states where authored, security and traps, mansion terrain switches, all five clocks; no premature completion, duplicate pickup or lost progress.
- [ ] **MK-03** Real secret carryover and correct adjusted count, local Karras letter as first discovery, Hard innocent casualty restriction, original extraction and difficulty goals.

### 15 — Sabotage at Soulforge (`miss16.mis`)
Baseline: four opening clips natural/audio verified V3, many manufacturing and antenna directed checks V2; blueprint/difficulty reveal latest V1.

- [ ] **SF-01** Preserve four original opening clips (77.348 seconds recorded in prior experiment), one playback each; natural camera activation, moving between speakers, interruption/save/load, ramble, attack and no-repeat sequence.
- [ ] **SF-02** Read correct difficulty's blueprint; only authored active antenna objective revealed, correct voice cue and manufacturing goals. Original 5/6/7 antenna threshold by difficulty; physical switches, toggle-off reversal, mixed order, repeated use and persistence.
- [ ] **SF-03** Real original conveyor and machine contacts: bellows HIPStage0→HIPStage1, rolling to HIPStage2, linking gauge/node→RegRound, sealing to HIPStage3, fusing to Guiding Beacon; actual inputs, both supported orders, missing/wrong parts, rejected inputs, output pickup, slot contact loss, jams and repeated use. Verify other belts and machine slots, not merely bellows.
  - **V2 on Normal.** Staged physical drops contacted the original linking, fusing and amalgamating trays. Native belt contact again advanced the original stage-zero part. Two pairs banked in the linker produced two regulating rounds on three directed controls. The other physical trays, natural controls and pickup, save/load and the complete chain remain open. [Manufacturing evidence](EXPERIMENTS.md#soulforge-ingredient-stock-and-physical-contacts)
- [ ] **SF-04** Renewable fixtures (including original 180-second fallback), count cap, natural pickups, replacement after consumption, all variants; optional AmalgMachine component/mine recipes, failure/recovery and save/load.
  - **V2 on Normal for two optional outputs.** Physical acid and wire made a flux spheroid, and physical chassis and lime made a mine bulb after directed control inputs. Other recipes and the armed flash mine lifecycle remain open.
- [ ] **SF-05** Real Guiding Beacon socket installation, correct/incorrect object, physical fit/lock/goal and duplicate prevention; original antenna and manufacturing requirements gate finale exactly as authored.
- [ ] **SF-06** Five flame controls (render and heat donor), cauldron stimuli, five-/twenty-second independent voice delays, opposite inputs/cancellation, sermon donor and actual downstream actor behavior. Check bot station routes, worker robot search, death and combat in natural gameplay.
- [ ] **SF-07** Original escape/extraction, difficulty-specific goals, mission results, ending cinematic/credits and return to menu; complete full campaign with no debug shortcuts.

## 5. Graphics, resource integrity and original art direction

- [ ] **GFX blood decals.** The reported oversized, opaque blood marks use the original model geometry and palette-keyed textures through nine gamesys donors and campaign-local paths (V1). Compare the reported trail, freshly spawned stains and a pre-fix Trail of Blood save with HD graphics enabled. [Blood decal evidence](EXPERIMENTS.md#blood-decals-and-original-geometry)

The currently published pack is not the original 4,203-entry HD pack. Repository documentation records a compatible 843-custom-terrain baseline, an expanded 745-model pack, and 648 object plus 81 mesh replacements. The combined PNG archive is identified in `EXPERIMENTS.md` as SHA-256 `8d6ae01c6bcd154e59d23f4af4157cc1f606835f318d6b9da76c78ace8e3b0f6`. Verify the actual LFS object and installed hash before relying on that identifier. No full archive inspection or in-game execution was performed by the reviewer.

- [ ] **GFX-01 (P0)** Run original/classic, compatible baseline HD, and current expanded HD as separately identifiable test configurations. Compare renderer crashes with both supported rendering backends where available. Repeat mission load→menu→different mission, restart, quickload, death/retry, campaign switch and quit cycles; track device-loss/crash logs and memory trends.
- [ ] **GFX-02 (P0)** Regression for custom sky issue: preserve stable sky resources, exclude the 201 problematic custom sky pairs unless a separately proven fix exists. Check cloud movement, sky color, fog, stars, water/lava animation and under-water rendering throughout relevant missions. Terrain BC7 success is not evidence of DDS object compatibility; retain tested PNG object/mesh pipeline unless new format is independently validated.
- [ ] **GFX-03 (P1)** Verify every custom terrain material resolves to the intended source family/path, not a basename collision. Check virtual terrain size, aspect ratio, texture UV orientation, offsets, animation, tiled seams and distant mip behavior; compare original appearance and material mapping. Prior scaling/misplacement problems warrant systematic checks rather than isolated screenshots.
- [ ] **GFX-04 (P1)** Audit all expanded model replacements against original pivot, scale, bounding boxes, collision, material names, joints, attachments and animation. Prioritize doors, tables/chairs, lights, pipes, switches, ropes/vines, moving equipment, creatures and robots. Current V2 table placement is only a sample. Check interaction reach, movement, obstruction, climbing and AI pathfinding; revert incompatible individual replacements to original models.
- [ ] **GFX-05 (P1)** Verify 648 PNG object replacements retain original UVs, exact 4× dimensions, correct `txt`/`txt16` identity, and texture priority even with stock `thiefee.kpf` mounted. Test every distinct cutout type; 94 binary masks use `force_alpha_key 1` and `no_mipmap 1`. Preserve holes, silhouettes, signs, labels and digits; test close/far/moving viewing, not only ivy. Check opaque vs cutout classification against original palette and material behavior.
  - **Shipping warehouse doors, V2.** The previous patch rendered bay 0457 in both graphics modes but went black on quickload. The update reinitializes closed panels on `BeginScript` and uses the original door archetype for all nine bays. Bay 0457 passed HD-on quickload and an earlier-save check. Door 305 was also checked visually. Verify individual sightlines for the remaining bays and repeat input and classic-mode checks. [Door and toggle evidence](EXPERIMENTS.md#shipping-bay-0457-and-the-graphics-option)
- [ ] **GFX-06 (P1)** Review all 81 opaque mesh textures on their actual animated meshes, not merely flat images. Check faces, hands, clothing, joints, seams, silhouettes, original colors and readability in motion. Basso V2 verifies one resolution/lookup path, not all characters. **User preference:** keep humanoid enemy replacements out of the preferred release unless explicitly approved; current repo documents that 81 mesh replacements are included, so establish exact affected actors and offer a separate/opt-in build rather than silently shipping unwanted changes. Preserve already approved mechanical/prop/player assets; use original model/texture fallback when uncertain.
- [ ] **GFX-07 (P1)** Audit texture/model assets against both fitted and stock HD archives, including aliases, material includes, runtime overrides and case-insensitive path collisions. Re-run Codex's prior asset inventory with current pack hash instead of assuming its older coverage numbers still apply. Keep uncovered humanoids/utility/sprites/cutouts/animated art separate for review; do not upscale all remaining assets blindly.
- [ ] **GFX-08 (P1)** Preserve original gameplay visibility: compare ambient/point lighting, lightgem response, dynamic lights, torch extinguish, darkness, transparency, stealth occlusion and shadows; verify both graphics settings. Visual improvements must not change AI detection or obstruct playable paths.
  - **V2 gas lamps and torch.** Directed water extinguished Framed's gas lamp and torch plus Eavesdropping's Mechanist gas lamp. The latter used the replacement plume and stopped emitting on extinguish. Coverage across all authored fixtures is static. Check real arrows, near misses, relighting and classic rendering. [Lighting evidence](EXPERIMENTS.md#gas-lamps-torches-and-body-height)
- [ ] **GFX body height.** Reproduce the hovering body near Eavesdropping's rooftop key placement and in other reported locations. The candidate rooftop guards use the original model and skeleton paths. Separate knockouts, authored bodies, dropped bodies, and save/load before changing collision or display offsets. [Body evidence](EXPERIMENTS.md#gas-lamps-torches-and-body-height)
- [ ] **GFX-09 (P2)** Compare artistic fidelity for AI replacements against original and compatible Nightdive assets: restrained painted shading, geometry, texture palette and consistent surface detail; examine tiled surfaces and in-engine render at gameplay distance. Reject excessive photorealism, invented lettering/detail and distorted symbols. Prefer targeted fallback over global quality reductions.
- [ ] **GFX-10 (P2)** Compare original animated effects, bitmap sprites, sky/liquid frames, particles, water/fire, decals and UI art; preserve frame order/timing and palette transparency. No generic image upscaling for special assets unless verified. Preserve original cinematics/audio; any future enhancement is optional and must retain original timing, aspect ratio and synchronization.

## 6. Campaign presentation, saves, and installation (additional parity coverage)

- [ ] **SYS-01 (P0)** Test save/load at startup, in active dialogue, after partial goals, during timed traps, while carrying NPCs, amid alarms, in manufacturing and during multi-mission carryover. Cover quicksave/quickload, named slots, reload after process restart and saves made before a patch. Explicitly document unsupported old saves; never mark them compatible without evidence.
- [ ] **SYS-02 (P0)** Clean install from locally owned original game, update an existing imported campaign, repeat deployment, interrupted/failed installation and rollback. Ensure original files match source hashes, no base-game or player-profile changes, no unexpected overwrite, no duplicated campaign entry, accurate backup receipt and expected HD selection. Check path quoting/spaces, actual Steam/GOG editions where accessible, and missing source/LFS handling. Do not claim support for untested editions or platforms.
- [ ] **SYS-03 (P1)** Verify all 15 mission names/order, briefing videos, difficulty selection, loadout/shop availability and prices, original goal text and transitions, automap, books/scrolls and localization files. Compare soundtrack/voice cues, cinematic aspect and audio timing; fix missing resources by copying from user's installation where permitted. Check ending and credits.
- [ ] **SYS-04 (P1)** Verify mission results, campaign unlocks, statistics, restart/difficulty changes and achievements behavior; audit Garrett's `NDPlayer` script-slot adjustment and donor so Thief I achievement or campaign behavior is not unintentionally triggered by shared classes. Distinguish original gameplay parity from remaster-specific UI conventions.
- [ ] **SYS-05 (P1)** Compare current source vs previous deployed receipts, document tested release hash, rollback steps and known limitations. Check release creation and local installer with actual LFS object or a local build; avoid distributing original/derivative game assets without appropriate rights. Maintain a compatibility-only distribution path that reconstructs resources from local installations.
- [ ] **SYS-06 (P2)** Compare input controls, inventory selection, subtitles/accessibility and common graphics settings against the intended remaster functionality without changing original mechanics. Test supported display configurations and representative hardware where accessible; report scope honestly.

## 7. Campaign-wide completion matrix

The [objective baseline](PARITY-MATRIX.md) covers all 45 mission/difficulty cells at V1. Track gameplay evidence below and link it to objective comparisons, required scripted events, negative cases, and save/load results as checks land. A V4 cell requires actual start-to-extraction play. This table follows the original campaign order.

| Mission | MIS | Normal | Hard | Expert |
|---|---|---|---|---|
| Running Interference | 1 | Completed (documented); regress current build | Open | Expert completion recorded; route/old-save coverage open |
| Shipping… and Receiving | 2 | Directed | Open | Label swap verified; full run open |
| Framed | 4 | Partial natural + directed | Open | Open |
| Ambush! | 5 | Directed completion | Open | Open |
| Eavesdropping | 6 | Partial natural + directed; new victory fix | Open | Open |
| First City Bank and Trust | 7 | Directed | Open | Open |
| Blackmail | 9 | Directed | Open | Open |
| Trace the Courier | 8 | Success chain open | Open | Directed pickpocket check |
| Trail of Blood | 10 | Partial natural and directed. First ruby consumption and checkpoint reload V2. Second insertion pending. | Open | Open |
| Life of the Party | 11 | Partial recording evidence; verify difficulty in logs | Open | Open |
| Precious Cargo | 14 | Directed hatch tests | Open | Open |
| Kidnap | 15 | Directed | Open | Open |
| Casing the Joint | 12 | Directed transition | Incomplete diagnostic | Open |
| Masks | 13 | Directed + briefing fix | Open | Open |
| Sabotage at Soulforge | 16 | Natural intro + directed manufacturing | Open | Open |

These cells summarize repository evidence, not a fresh runtime assessment. Grade and update from actual logs; do not upgrade based on this table alone. If a natural full run was completed outside Git, import the evidence and scope it to its exact build.

## 8. Execution order and release gates

1. Refresh source and deploy reproducibly; establish baseline smoke tests. Run the newest V1 objective fixes through focused engine and natural tests (Masks, Eavesdropping, Bank, Soulforge) before moving on. Resolve Courier handoff, ruby consumption, Soulforge physical chain and Cargo/Kidnap transitions as the highest progression risks.
2. Run shared security, locks/switches, inventory/carryover, statistics and AI batches. Enumerate all original class assignments, not just currently patched instances; investigate mismatch before broadening patches.
3. Complete all mission-specific checklists in campaign order and all difficulty branches. Compare optional events, dialogue, secrets and failure conditions to original. Do not allow a successful completion to substitute for optional-event coverage.
4. Run classic and HD graphics regression, model/texture review, long sessions and repeated mission switches. Keep visual changes independently reversible.
5. Finish the 45-cell matrix and the clean-install/update/rollback matrix; record all unresolved limitations. A release candidate should have no known progression-blocking bugs, no reproducible crashes within tested configurations, no silently bypassed authored objectives, and no unauthorized proprietary assets in distribution. If anything remains untested, state it explicitly instead of claiming full compatibility.

### Next grouped gameplay pass

1. **Trace the Courier and Trail of Blood.** Follow Mosley without detection. Highlight dropped letter 735, read it, return it and follow the Pagan through the cemetery to the Maw. Run a separate missed-handoff failure case. Continue into Trail of Blood with a known inventory, then use both original rubies and check release 720 → portal 699. Save and reload after the first ruby and again after portal release.
2. **Soulforge.** Start fresh and manufacture the beacon from original ingredients using all five processing steps, including the dual trays. Exercise one optional recipe and the replenishment circuit. Use the finished item on the original socket, operate enough antennas, reverse one below the threshold and then extract. Keep Expert's seven-antenna threshold in the first full run.
3. **Precious Cargo and Kidnap.** Operate the original hatches, board the submarine and reach Kidnap by completing the mission. Compare the carried loadout. Cover all three Cavador routes across sessions, then use keypad 745 during a separate save and reload. Confirm timed door closure, reopening on re-entry, abduction, and extraction with a living Cavador.
4. **Eavesdropping and Life of the Party.** Hear the entire Eavesdropping conversation, verify the line matches the selected key location, use the real and decoy keys on the wax and return the real key before exiting. Check the post-conversation cues with and without the key or good wax already held. In Angelwatch, play all six recordings, confirm the objective counter and operate the elevators and hatch 1362 with both graphics modes.
5. **Casing and Masks.** Operate both 935 release traps from their original switches and verify the released letter and notes survive reload. Check the library, clock and secrets, then proceed through the original extraction into Masks and verify carried knowledge, the objectives list and all required pickups.
6. **Shared regression.** Frob Framed light switch 684, fireplace statue 1579 and control panel 153 repeatedly in both directions. Compare both graphics modes and reload mid-stroke. Confirm control recipients, Framed clock 860 and Running Interference footlocker 35. Repeat the verified Running Interference birdcall, Basso escort, opening torch conversation and mission completion. Batch pressure plates, ordinary paired doors and overlapping noisemakers with these missions.

## Reviewed repository sources (pinned)

- [Baseline commit / PR #21 merge](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/commit/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89)
- [AGENTS.md](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/AGENTS.md)
- [COMPATIBILITY.md](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/COMPATIBILITY.md)
- [HANDOFF.md](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/HANDOFF.md)
- [EXPERIMENTS.md](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/EXPERIMENTS.md)
- [Script disposition registry](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/tools/script-dispositions.json)
- [README and installer guidance](https://github.com/Schnitzee/Thief2-Remastered-Nightdive/blob/2d45cc8d77d28e47e3ca7dd9e06508649c3f4e89/README.md)

The review read repository tree, README, AGENTS, compatibility and handoff records, disposition registry, and relevant experimental sections. It did not independently execute the game, inspect the binary LFS payload, or perform a line-by-line audit of every Squirrel/DML implementation. This checklist directs Codex to close those evidence gaps using its local workspace and both installed games.
