# Campaign scripting compatibility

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
| Training, fail cases, and difficulty variants | Pending gameplay verification. |

## Shared library and security ports

| Class or path | Evidence | Remaining gameplay checks |
| --- | --- | --- |
| `CameraAlert` | Normal engine alert and original `ControlDevice` dispatch in Framed, First City Bank and Trust, and Soulforge. A Soulforge reset sent `TurnOff` and restored the idle model. | Natural sighting and alert decay, disable and re-enable, destruction, save and load. |
| `TurretAlert` | Framed turrets 1588 and 1589 received camera 1586's signal, reached alert cap 3, and left sleep mode. | Firing, simultaneous camera inputs, delayed sleep. |
| `CameraAlert2` and `LobbyCamera` | Implemented on the bank's four original lobby cameras. | Destruction and timed alarm reset. |
| `GuardSummoner` and `SummonableGuard` | Bank Normal accepted four original patrol response requests after the camera probe. | Guard arrivals, route cleanup, cooldown and return to patrol. |
| `CameraKiller`, `AIKillerWork`, and `AIKillerLong` | The bank's original Normal quest variables selected six cameras, two worker bots, and three long-route patrollers for omission. | Hard and Expert selection, linked components and persistence. |
| `AIKillerHX`, `DiffBasedKeyDst`, `DoorTranslator`, and `TrapDoorLock` | Implemented from the original bank script behavior. | Difficulty, key and door interactions. |
| `BroadcastSchemaListNoRep` and `LoudspeakerRelay` | Soulforge camera 828 started the four-part opening once. A later camera alert played and completed a `kar1603` attack schema. An alert during the opening was suppressed. | Full no-repeat cycle, ramble timer, sublevel speaker coverage and persistence. |
| `BotStationManager` and `BotStationBot` | Soulforge station 821 dispatched to door 822 and AI accepted the two original bot routes. | Physical arrival, patrol handoff, alert release and failure cases. |
| `Karras`, `CleanUpAttack`, `NoPingBack`, and `SlayHaltSpeech` | Implemented. | Individual handlers and gameplay effects. |
| `TrapRelay` | Native flag mismatch. The campaign-local replacements preserved the Running Interference torch conversation and Soulforge intro relay. | Audit the other Thief II flag combinations and switches. |

The security traces use forced high alerts to isolate the engine message dispatch. Soulforge's opening camera activated without the probe. Complete playthroughs of Framed, the bank, and Soulforge are pending.

## Original campaign order

The static audit reads each mission's requested modules and assigned classes. Candidate native matches are based on class-name strings in the installed DLLs. Runtime registration and gameplay behavior require separate validation.

| Mission | Database | Status |
| --- | --- | --- |
| Running Interference | `miss1.mis` | Completed on Normal. Hard and Expert verification pending. |
| Shipping… and Receiving | `miss2.mis` | Unlocked after the Normal playtest. The `TransformLock` port is deployed for the gearbox and shipping label. Runtime checks and tutorial cues are pending. |
| Framed | `miss4.mis` | Camera-to-turret alert verified on Normal with an isolated stimulus. Check natural firing, special goals, deposit detection, and lockpick training. |
| Ambush! | `miss5.mis` | Static inventory complete. Check carried loot and the door sequence. |
| Eavesdropping | `miss6.mis` | Static inventory complete. Check the eavesdrop and key-copy sequence. |
| First City Bank and Trust | `miss7.mis` | Normal startup selection and camera-to-guard dispatch verified. Check guard arrival, vault, doors, and recording. |
| Blackmail | `miss9.mis` | Static inventory complete. Check recording, lock, deposit, and healing-water scripts. |
| Trace the Courier | `miss8.mis` | Static inventory complete. Check the courier, note, sabotage/failure conditions, and portal. |
| Trail of Blood | `miss10.mis` | Static inventory complete. Check loadout, loot, doll, and ghost events. |
| Life of the Party | `miss11.mis` | Static inventory complete. Check alarms, security door, and archer behavior. |
| Precious Cargo | `miss14.mis` | Static inventory complete. Check tally and transform locks. |
| Kidnap | `miss15.mis` | Static inventory complete. Check Cavador's patrol, loadout, and extraction. |
| Casing the Joint | `miss12.mis` | Static inventory complete. Check campaign variables, library, caches, and mission goals. |
| Masks | `miss13.mis` | Static inventory complete. Check the shared `miss12` module and mission-specific goals. |
| Sabotage at Soulforge | `miss16.mis` | Normal opening and camera-triggered attack announcement verified. Original bot station routes started. Check physical bot movement, machine stages, and final objectives. |
