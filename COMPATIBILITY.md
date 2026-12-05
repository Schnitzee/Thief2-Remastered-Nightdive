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
| Basement torch conversation | A scoped relay port is deployed. The original torch starts lit in a fresh run. Player-fired water arrow verification is pending. |
| Training, fail cases, and difficulty variants | Pending gameplay verification. |

## Original campaign order

The static audit reads each mission's requested modules and assigned classes. Candidate native matches are based on class-name strings in the installed DLLs. Runtime registration and gameplay behavior require separate validation.

| Mission | Database | Status |
| --- | --- | --- |
| Running Interference | `miss1.mis` | Completed on Normal. Hard and Expert verification pending. |
| Shipping… and Receiving | `miss2.mis` | Unlocked after the Normal playtest. The `TransformLock` port is deployed for the gearbox and shipping label. Runtime checks and tutorial cues are pending. |
| Framed | `miss4.mis` | Static inventory complete. Check special goals, deposit detection, and lockpick training. |
| Ambush! | `miss5.mis` | Static inventory complete. Check carried loot and the door sequence. |
| Eavesdropping | `miss6.mis` | Static inventory complete. Check the eavesdrop and key-copy sequence. |
| First City Bank and Trust | `miss7.mis` | Static inventory complete. Check security cameras, locks, doors, and recording. |
| Blackmail | `miss9.mis` | Static inventory complete. Check recording, lock, deposit, and healing-water scripts. |
| Trace the Courier | `miss8.mis` | Static inventory complete. Check the courier, note, sabotage/failure conditions, and portal. |
| Trail of Blood | `miss10.mis` | Static inventory complete. Check loadout, loot, doll, and ghost events. |
| Life of the Party | `miss11.mis` | Static inventory complete. Check alarms, security door, and archer behavior. |
| Precious Cargo | `miss14.mis` | Static inventory complete. Check tally and transform locks. |
| Kidnap | `miss15.mis` | Static inventory complete. Check Cavador's patrol, loadout, and extraction. |
| Casing the Joint | `miss12.mis` | Static inventory complete. Check campaign variables, library, caches, and mission goals. |
| Masks | `miss13.mis` | Static inventory complete. Check the shared `miss12` module and mission-specific goals. |
| Sabotage at Soulforge | `miss16.mis` | Static inventory complete. Check machine stages, Karras, bot stations, and final objectives. |
