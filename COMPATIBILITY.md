# Campaign scripting compatibility

Soulforge completed on Normal in a directed remaster run (V2). Physical contact drove all five beacon outputs. The original socket, reversible five-antenna threshold and outside room then satisfied the remaining objectives. [Manufacturing and extraction evidence](EXPERIMENTS.md#soulforge-guiding-beacon-installation)

Trace the Courier's letter uses its original world-focus and reading cues (V1). Audible playback and the full letter handoff are pending.

Shipping, Framed and Kidnap odometers ignore frame callbacks and recover interrupted wheel motion when the simulation resumes (V1). Natural keypad use, feedback audio and mid-stroke reload remain to be checked for this change.

Blood trails and ordinary, bug, crayman, and zombie stains use their original geometry and textures through campaign-local paths (V1). Visual confirmation with HD graphics enabled is pending. [Blood decal evidence](EXPERIMENTS.md#blood-decals-and-original-geometry)

The optional custom HD texture pack passed a two-mission load and exit cycle on Vulkan (V3) with the 843 rebuilt terrain textures and stable sky resources. Original mission and script resources were preserved. See the [custom HD pack experiment](EXPERIMENTS.md#custom-hd-pack-mission-reload) for scope and remaining verification.

The separate expanded HD archive adds 745 models and their supporting files (V1). The table fit in Running Interference was checked visually in a fresh mission (V2). Other model placements, collision, animation and mission reloads still need a grouped runtime check. See [the expanded pack notes](EXPERIMENTS.md#expanded-pack).

Shipping bay 0457's closed riveted panels are visible with the supplied upscale after loading new and pre-fix checkpoints (V2, Vulkan). The nine warehouse doors inherit the renderer from the original archetype. The title-screen Remastered Graphics option controls whether the engine mounts the Thief II `mod_hd` pack. [Door and toggle evidence](EXPERIMENTS.md#shipping-bay-0457-and-the-graphics-option)

Shipping's Expert spice counter credits seven distinct pickups and crosses the original threshold on the fifth (V1). Natural pickups and migration of inflated saves remain open. [Spice evidence](EXPERIMENTS.md#shipping-spice-pickup-accounting)

Invisibility and slowfall reached their original effect states and expired on the remaster (V2). The scouting orb now switches Garrett to the original standing model while viewing remotely and restores the normal model afterward (V2 script trace). [Player evidence](EXPERIMENTS.md#shipping-player-and-prop-reports)

Running Interference and Framed use their original adaptive song definitions and trigger markers. Deployment isolates their original silence sample from the base game's shorter sample (V1). Music playback timing still needs a natural comparison. [Music evidence](EXPERIMENTS.md#adaptive-mission-music)

Framed's Watch notice retains its last paragraph and Masks' letter from Duma has two defined pages, matching the original installed readables (V1). Check native layout and page turns in-game. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

Eight environmental music schemas use buffered playback (26 authored markers). The original Trail of Blood village cue lost its first roughly 16 seconds in streamed playback. Directed tests heard the full clip when buffered (V2). The other seven cues retain their authored timing and still need audible runtime checks. [Ambient cue evidence](EXPERIMENTS.md#environmental-music-and-streamed-cues)

The shared library now handles the original healing and recharge cycle at four Blackmail and Soulforge fonts and the weather-dependent audio at 18 Precious Cargo and Masks rain emitters (V1). [Font and rain evidence](EXPERIMENTS.md#healing-fonts-and-weather-audio)

Noisemaker arrows supply their original source ID to the sound system. A staged Soulforge collision verified the sender (V2). The original AI receivers across all 15 missions are covered headlessly (V1). Actual bow use and NPC audibility still need checks. [Noisemaker evidence](EXPERIMENTS.md#noisemaker-signals-and-ai-investigation)

Vine arrows deployed on wood and the metal grate that rejected a regular rope arrow. A Frogbeast egg hatched on impact and its creature damaged a guard (both V2). Verify natural inventory use, vine climbing/recovery and save/load. [Tool evidence](EXPERIMENTS.md#vine-arrows-and-frogbeast-eggs)

Soulforge's antenna manager counts settled handle positions across all eight switches. Actual joint travel completed and reversed the Normal goal in a directed run (V2). The 6/7 thresholds passed headless checks for Hard and Expert (V1). [Antenna evidence](EXPERIMENTS.md#soulforge-antenna-switch-stops)

Soulforge's original intake slots bank loose ingredients as transferable stock inside each machine. Physical tray contacts and directed control signals produced two regulating rounds, a flux spheroid and a mine bulb on Normal (V2). Manual inputs, later beacon contacts and save/load remain open. [Manufacturing evidence](EXPERIMENTS.md#soulforge-ingredient-stock-and-physical-contacts)

The Bank's lobby patrol handoff and delayed voice relay passed directed checks (V2). The loot voice remains V1. [Bank lobby evidence](EXPERIMENTS.md#bank-lobby-dialogue-and-patrol-handoff)

The Bank's six vault knobs drive both original requirement circuits from their physical positions (V2 on Normal). [Vault evidence](EXPERIMENTS.md#bank-vault-and-blackmail-discovery)

Casing the Joint's sixteen confrontation guards now handle the native alert notification and distinguish a knockout from a kill in their original failure logic (V1). [Confrontation evidence](EXPERIMENTS.md#casing-the-joint-to-masks)

Casing's library clue bits now persist to Masks in their original campaign quest scope (V1). [Library carryover evidence](EXPERIMENTS.md#casing-the-joint-to-masks)

Kidnap's Cavador clears the original incoming escort watches when the native AI enters Dead mode, as it does on a knockout (V1). The original failure remains tied to `Slain`. [Kidnap evidence](EXPERIMENTS.md#kidnap-patrol-and-excavation-sensors)

Eavesdropping restores the original nine key selections and Garrett's once-only exit cue on the original Normal and Hard loot conditions (V1). The native victory and exit still need a full playthrough. [Eavesdropping evidence](EXPERIMENTS.md#eavesdropping-victory-handler)

Combat bots recover the original steam flicker rates and particle output at each alert level (V1). [Steam evidence](EXPERIMENTS.md#combat-bot-steam-pulses)

The combined pack uses PNG for 648 object replacements upscaled 4×. The 94 cutout masks stay binary and use alpha keying with mipmaps disabled (V1). Running Interference's original wall ivy retained solid leaves and transparent gaps at the near and far test positions (V2). See [the object pack notes](EXPERIMENTS.md#upscaled-object-textures).

All 81 opaque mesh replacements preserve the supplied pixels and original proportions at 4× (V1). Running Interference loaded with the PNG pack and rendered Basso with the supplied texture during a marked legacy fallback comparison (V2). The remaining meshes await visual checks. See [the mesh pack notes](EXPERIMENTS.md#upscaled-mesh-textures).

## Running Interference

| Feature | Evidence |
| --- | --- |
| Squirrel discovery and class attachment | Verified at runtime using the loose FM `.nut` and fingerprinted mission DML. |
| Inventory activation | Verified at runtime from `FrobInvEnd` on object 378. |
| Original birdcall sound and range | Runtime confirmed that the sound service started `use_birdcall` and the original 75-unit link range was used. |
| Signal objective | Verified on the remaster's objectives page in a new Normal run. |
| Basso's response and route | Verified in a Normal run. The trace and saves show Basso advancing through the original inbound markers to Jenivere's door. |
| Jenivere's door, conversation, and escort | Door-picking handlers, the original conversation, and the start of the outbound escort verified in the remaster trace. |
| Extraction and mission completion | Verified on Normal by a cleared-route playtest. The remaster recorded three objectives complete, zero kills, and the unlock of Shipping… and Receiving. |
| Garrett's remaster script | `NDPlayer.OnBeginScript` verified on Garrett in the completed Normal run. |
| Basement torch conversation | Verified by the player in a fresh Normal run after dousing the lit torch with a water arrow. |
| Wall light switch and other controls | Directed `Toggle` messages on the bedroom switch moved the native lever and changed the linked lamp state in both directions (V2). Physical use and visible lighting changes remain open. |
| Hidden speed potion | V1 restores the missing `FrobFind` behavior on potion 364, using native secret credit on a successful world frob. Real pickup and stats still need checking. |
| Expert knockout objective | The restored `>7:DrSKnockout` circuit kept goal 6 open at seven and completed it at eight in the engine (V2). The player's Expert mission result records six completed objectives and 13 knockouts. Pre-patch save compatibility remains open. |
| Training, fail cases, and remaining difficulty variants | Pending gameplay verification. |

## Shared library and security ports

Shipping's five-spice objective and Casing's Hard and Expert secret objectives and Expert automap objective use the authored thresholds and links through the V1 quest ports. Real pickups, secrets and map visits remain open. See [the difficulty objective checks](EXPERIMENTS.md#shipping-and-casing-difficulty-objectives).

| Class or path | Evidence | Remaining gameplay checks |
| --- | --- | --- |
| `CameraAlert` | Normal engine alert and original `ControlDevice` dispatch in Framed, First City Bank and Trust, and Soulforge. A Soulforge reset sent `TurnOff` and restored the idle model. | Natural sighting and alert decay, disable and re-enable, destruction, save and load. |
| `TurretAlert` | Framed turrets 1588 and 1589 received camera 1586's signal, reached alert cap 3, and left sleep mode. | Firing, simultaneous camera inputs, delayed sleep. |
| `CameraAlert2` and `LobbyCamera` | Implemented on the bank's four original lobby cameras. | Destruction and timed alarm reset. |
| `GuardSummoner` and `SummonableGuard` | Bank Normal accepted four original patrol response requests after the camera probe. | Guard arrivals, route cleanup, cooldown and return to patrol. |
| `CameraKiller`, `AIKillerWork`, and `AIKillerLong` | The bank's original Normal quest variables selected six cameras, two worker bots, and three long-route patrollers for omission. | Hard and Expert selection, linked components and persistence. |
| `AIKillerHX`, `DiffBasedKeyDst`, `DoorTranslator`, and `TrapDoorLock` | Implemented from the original bank script behavior. | Difficulty, key and door interactions. |
| `NonAutoDoor` | The bank's sole assignment opened from an actual click on the reported Expert quicksave with the original lock released (V3). | Full fresh entry, door obstruction, and save/load after opening. |
| `BroadcastSchemaListNoRep` and `LoudspeakerRelay` | In a fresh Normal run, camera 828 triggered all four opening clips once and the recorded game mix matched each clip, including the previously truncated second and fourth parts. The intro uses one nearby authored loudspeaker per clip. Earlier security tests verified a later `kar1603` attack and suppression during the intro. | Opening coverage while moving, playback after saving and loading, the full no-repeat cycle, and the ramble timer. |
| `BotStationManager` and `BotStationBot` | Soulforge station 821 dispatched to door 822 and AI accepted the two original bot routes. | Physical arrival, patrol handoff, alert release and failure cases. |
| `Karras`, `CleanUpAttack`, `NoPingBack`, and `SlayHaltSpeech` | Implemented. | Individual handlers and gameplay effects. |
| `TrapRelay` | Both original relay donors now inherit the existing Thief II implementation (111 inherited assignments, V1). Earlier scoped tests cover the Running Interference torch, Soulforge intro, Framed camera cutoff, and bank vault polarity. | Runtime tests of the wider donor change, including one-shot and chance gates. |
| `StdLever` on rotate-only torch sconces | Three manual uses opened, closed, and reopened the Framed cave door on Normal. The shared `TorchLever` donor reaches all ten authored instances, including the four elsewhere (V1 for the wider attachment). | Other sconces and save and load. |
| `TrapCapacitor` and flagged `TrapRequireAll` | V1 checks cover original bank and Soulforge capacitor intervals and the two inputs to Kidnap's `NoOff` patrol gate. | Natural input, timed output and save/reload during charge. |
| `TrapSetQVar` | The shared donor covers all five operations used by 81 inherited assignments, with original flag handling (V1). | Natural reading, lever and keypad paths, and save/reload. |
| Sliding On/Off and once-only button | The 37 sliders share the original geometry through a single donor alias. The physical Blackmail button uses the authored one-shot behavior (V1). | Visible handle alignment, ordinary frob and projectile use, both linked actors. |
| `TrapFindSecret` | Normal Framed test opened the cave door through its original sconce, awarded one secret credit, cleared the hidden flag, and locked the one-shot trap. Closing the door preserved the credit. | The second Framed secret and save and load. |
| `SlayFind` | V1 port uses the same engine secret service when an authored hidden object is destroyed. | Destruction, duplicate events, and carryover into Masks. |
| `PlayerTally` and `Loadup` | V1 ports preserve the original inventory handoff for Trace the Courier → Trail of Blood and Precious Cargo → Kidnap. | Real transitions, stack counts, save and load. |
| `LastMissionLoot` | V1 port restores the original purse logic in Ambush!, Trail of Blood, and Kidnap. | Nonzero and empty carryover through native mission transitions, pickup and loot credit, and Trail of Blood's bonus totals. |
| `SubDoorJoints` | Two Precious Cargo hatches on Normal opened with reversed joints and closed with forward joints through their original native door handlers. | Manual hatch use, the other hatch variants, and submarine boarding. |
| `SecurityDoor` and `InstantiateSuspicious` | V1 ports restore per-object suspicious flags using the original assignments and native door state messages. | Both starting orientations, normal door use, guard response, and save/load. |
| `DoubleButton` and camouflaged book levers | Shared controller handles authored joint endpoints and separate output polarity. In an Expert Framed quicksave, switch 684 repeatedly turned lamp 685 on and off and book 1863 worked the secret door through its original relay (V2 replay, V3 inputs). The other 64 dual-joint switches and six book models share the controller (V1). | Remaining fixtures, projectile input, and save/reload during movement. |
| Framed switch circuit batch | The current deployment cycled the paired light switch, secret-book inverter, ordinary lever, torch sconce and original lift stops through directed commands on Expert (V2). | Physical slider and paired-button appearance, other lifts and pressure plates, and full campaign coverage. |
| Joint and rotate completion | Headless checks preserve Framed's actual switch endpoints and statue proxy. Interrupted joint travel produces no output. A valid rotate halt produces one output (V1). | Reload mid-stroke, the linked grate pair and sconce variants. |
| Animated HD geometry | Original geometry aliases restore joint mapping on 22 control panels, 124 footlockers and Framed's big clock. The clock now drives joints 1 and 2 (V1). | Observe panels, lids and hands in both graphics modes. |
| `TrapRelease` | The shared NoOff release port covers the five original portal and document traps (V1). | Trigger the portal and letter mechanisms and quickload after release. |
| Framed fireplace statue | Player confirmed the angel switch works in their copied Expert quicksave (V3). The hidden joint lever retains the original grate and steam links. | Fresh mission and switching back from inside the passage. |
| Gas lamps and torches | The gas donor reuses native `Extinguishable`. Directed tests put out a Framed gas lamp and torch and the Mechanist gas fixture in Eavesdropping. The latter displayed the textured flame and switched to its original unlit model (V2). | Real water-arrow impacts and near misses, repeated torch failures, guard relights, and classic rendering. |

The security traces use forced high alerts to isolate the engine message dispatch. Soulforge's opening camera activated without the probe. Complete playthroughs of Framed, the bank, and Soulforge are pending.

## Scouting orb

The Shipping… and Receiving Normal probe used Garrett's inventory control to throw a stock orb. The camera attached when physics reported that it had settled, and Attack returned the camera to Garrett. The shared port also implements the original speed check, the activation flash and return on damage. Those paths, physical retrieval and rethrow, and save and load still need gameplay verification.

The player accepted the scouting orb for now and verified that Garrett's mechanical eye zoom works with the remaster's native commands. Further tool checks follow the mission-specific audit.

## Trail of Blood

| Interaction | Evidence |
| --- | --- |
| Village map | V2. On Normal, actual pickup after staging near the authored map ticked optional goal 1 in the pause journal. Old held-item saves passed headlessly. Check map-page display, save/load and the other difficulty variants. |
| Pagan phantoms | Player verified the appearances in a Normal workspace playtest. The trace shows the original conversations fading actors in to 50% opacity and hiding the doll actors again at the end. The mission defines six phantom conversations. |
| Ruby insertion | Both original sockets accepted a ruby. The existing `TransformLock` changed each socket's model and made the socket unavailable for further key use. |
| Skull portal | Player verified transit to the Maw after inserting both rubies. A follow-up blocked an actual bounds entry with zero rubies, verified the lock stayed closed with one ruby, and reached the Maw through the original teleporter after both sockets unlocked. |
| Ruby consumption | V2 for the first socket on Normal. The actual use control consumed only ruby 487 on unlocking socket 364. Reload preserved the remaining ruby and both socket states. The alternate insertion order, the second consumption and Hard/Expert play remain open. |
| Dewdrop | A staged Normal run verified the three-Mechanist threshold, the nearby-attacker condition, the flash service call, and the ghost's fade and removal. A V1 follow-up requests the original line at the ghost's new coordinates after the object-based call failed. Check the audible line, natural combat blinding, and save and load. |
| Other special interactions | The doll-room phantoms still appeared, and the eyeball plants rendered in the Maw during the Dewdrop diagnostic. Check the plants' response, the other ghost encounters, and difficulty variants. |

## Original campaign order

The static audit reads each mission's requested modules and assigned classes. Candidate native matches are based on class-name strings in the installed DLLs. Runtime registration and gameplay behavior require separate validation.

| Mission | Database | Status |
| --- | --- | --- |
| Running Interference | `miss1.mis` | Completed on Normal. Hard and Expert verification pending. |
| Shipping… and Receiving | `miss2.mis` | The player verified the label swap on Expert. Normal diagnostics verified the gearbox and linked gate, numeric input with a leading zero, display wheel movement, and the linked warehouse bay opening. Check manual button and gear use, other codes, and tutorial cues. |
| Framed | `miss4.mis` | Normal diagnostics verified the keypad's digit traps, rotating display, vault door and camera switching, both evidence deposits and their reversal, Mosley's records-room key, and the cave sconce's secret credit. The exit voice cue has a V1 port. Check manual button use and key return, the cue after objectives are met, natural turret firing, and Hard or Expert alarm conditions. |
| Ambush! | `miss5.mis` | A single Normal diagnostic verified the apartment objective and reveals, native coat-hook lever dispatch, the Shalebridge gate key and gate response, and completion through the original exit room. Check manual use, the full route, carried loot and Hard or Expert. |
| Eavesdropping | `miss6.mis` | The player verified the bell and conversation. A Normal diagnostic verified variant 1 key placement, rejected a decoy impression, created the genuine wax, and checked that only the original room satisfies the return objective. Removing the wax or picking up the returned key cleared the corresponding goal. The original inherited victory handler is restored through the native module (V1). Check physical tool use, the other variants, full audio, save/load and extraction. |
| First City Bank and Trust | `miss7.mis` | Normal diagnostics verified startup selection, camera dispatch, rejection of a mixed knob pattern, vault opening with both valid patterns, and the locking-bar circuit unlocking. Adding the cylinder completed its objective, and the linked recording started and finished. The Hall of Records clue's completion and retirement links pass attachment checks (V1). Check both objective orders, physical knob and cylinder use, guard arrival, and other difficulties. |
| Blackmail | `miss9.mis` | In a directed Normal run (V2), entering the original discovery room triggered the guard conversation and replaced the confrontation goal. Entering the original bedroom and taking the authored evidence through engine containment completed both objectives. Check manual traversal and pickup, extraction, and the loadout recording. |
| Trace the Courier | `miss8.mis` | A directed Expert test (V2) verified the original six-pickpocket objective and its impossible-target failure. A staged Normal run confirmed failure when Mosley spotted Garrett with the letter still in her inventory. The successful letter handoff, ambush, cemetery transition, and manual pickpocketing need gameplay verification. |
| Trail of Blood | `miss10.mis` | Phantom appearances, ruby insertion, and portal transit verified on Normal. A V1 port restores the original adjustment for carried loot on the three bonus goals. Ruby consumption, carryover and the remaining interactions listed above still need checks. |
| Life of the Party | `miss11.mis` | The player heard the first Angelwatch recording and the native Victrola returned a playback callback. All six authored audio files and objective links are present. Check the other five in play, objective completion, rooftop conversations, Angelwatch elevators, alarms, the security door, and archer behavior. |
| Precious Cargo | `miss14.mis` | Normal diagnostics verified opening and closing animations on two hatches. Check manual hatch use, Lotus's conversation and dying request, the cargo manifest, submarine boarding and transition, loot tally, and transform locks. |
| Kidnap | `miss15.mis` | A Normal diagnostic confirmed route 2's original patrol links, arrival and delayed departure signals with cancellation on return, guard watch removal on knockout, and survival objective failure on death. Check the full patrol and timed-door circuits in natural play, routes 1 and 3, extraction, loadout, and carried-over loot. |
| Casing the Joint | `miss12.mis` | Directed Normal runs (V2) verified cuckoo key acceptance, clock hand motion, the original staircase opening and closing, library book whisper suppression, and completion through the street exit. The library jukebox accepted the original trigger via a scripted message. Manual interactions, ghost audio, staircase secret credit, and save/load remain open. The confrontation failure port is a V1 draft. |
| Masks | `miss13.mis` | The campaign-local original text restored the first briefing objective (V2). The missing discovery-state initialization, inactive difficulty guards, and collection reveal pass headless checks (V1). The prior directed Normal transitions exercised Casing carryover and pickup credit (V2). Verify the full briefing and in-game lists across difficulties, save/load, the Cultivator cue, mask security, and traps. |
| Sabotage at Soulforge | `miss16.mis` | Karras's four opening clips played once in a fresh Normal run and matched the game audio capture (V3). Directed Normal tests (V2) verified the beacon recipes and installation, the five-antenna threshold and reversal, HIPStage0 refill and cap, both voice delays, sermon donor assignment, and the five flame controls. The original conveyor fed a physical ingredient into the bellows and the recipe produced HIPStage1. Other machine slots, natural refills and installation, other difficulties, and extraction remain open. |

Precious Cargo's boarding, scripture and captain's log receivers and Kidnap's scripture, Cavador room and Lost City exit receivers passed the original-database attachment checks (V1). Group manual testing with the Precious Cargo to Kidnap transition. See [the progression relays](EXPERIMENTS.md#precious-cargo-and-kidnap-progression-relays).

Kidnap's patrol note selects one of three original text resources with `cav_patrol` and retains the native reader and voice links (V1). Confirm the displayed note and voice clue in each patrol variant. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

Precious Cargo's `M14B14` letter uses the native reader with its original text indexed from the first page (V1). Actual display and other reported readable cutoffs remain open. [Readable evidence](EXPERIMENTS.md#readable-and-audio-asset-baseline)

Trace the Courier and Kidnap now route 13 additional patrol traps to their original linked AI (V1). Natural routes and timing remain open. See the [patrol evidence](EXPERIMENTS.md#linked-street-and-excavation-patrols).

Framed's casualty tracker is implemented (V1). The original limits are five on Normal, two on Hard, and zero on Expert. The native victory script still handles mission failure. Check real knockout, kill attribution, finishing a knocked-out guard, and save/load in the remaster.

Framed's Hard and Expert alarm restriction and the Hard innocent casualty restrictions in Trace the Courier and Masks use their original alarm and statistic links through the shared failure receiver (V1). Natural alarms, kill attribution, and save/load remain open.

Soulforge's blueprint circuit closes the plans objective and reveals manufacturing, installation, and only the selected difficulty's antenna goal through the authored one-shot relay (V1). The headless tests verify five, six and seven active switches and the switch-off reversal. Verify physical reading, lever use, the voice response, and save/load.
