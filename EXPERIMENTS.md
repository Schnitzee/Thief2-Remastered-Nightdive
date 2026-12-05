# Experiments and findings

## Remaster baseline

- The installed remaster reported build date December 2, 2026 and Dark Engine version 1.29. Its Squirrel runtime reported game mode `0` and API `13`, so the Thief I service surface is the runtime reference.
- PE headers show x86 machine type `0x014c` and export `_ScriptModuleInit@20` in the original `miss1.osm` and the installed community `T2Fix.osm`. Nightdive's remaster and its script DLLs use x64 `0x8664`. The native DLLs export `ScriptModuleInit` and `ScriptModuleTerm`.
- Running Interference's `ScrModules` lists `convict`, `gen`, and `miss1`. Native `convict` and `gen` candidates exist. Native `miss01` contains Thief I behavior. The original `WhistleCall` and `Basso` classes are absent from the candidate native set.
- The live mission process mapped Nightdive's x64 `convict` and `gen` DLLs. It had neither the imported x86 OSMs nor the zero-padded native `miss01` DLL mapped. A save still listed `miss1` in its serialized module table alongside `squirrel`.
- The baseline engine trace finds the bundled `t1fixed` patch for `miss1.mis`, then rejects its Thief I mission fingerprint. The separate base `miss1_ach.dml` applies to object 190. The latter still needs campaign scoping investigation.
- The installed `t1fixed` archive gives every included mission DML the same `T1FixedND` gamesys name check plus any mission-specific checks. The base achievement DML for `miss1`, `miss10`, and `miss16` has no fingerprint. Those patches add Thief I achievement metaproperties to object 190, object 643, and `StartingPoint`, respectively.
- Garrett's gamesys Scripts property contains `Sanctifier`, `CamReturn`, `SecretSounds`, and `PlayerCheatScript`. Nightdive's archetype script reports that it cannot find a free slot for `NDPlayer`.
- The original installation contains additional T2Fix DML. Running Interference's T2Fix patch depends on additional scripts and changes the lockout and two AI watch links. The current campaign uses its original links and conversation.

## Community references

- Jax64's NewT2OSM release supplies replacement legacy modules for the original campaign. The author's thread describes a combination of original sources and reverse-engineered implementations. The local T2Fix module retains the x86 OSM ABI. A separately licensed x64 implementation of Jax64's release has not been identified. [Thief 2 Fixed Scripts release thread](https://www.ttlg.com/forums/showthread.php?t=152664)
- Telliamed's script documentation describes the Running Interference handlers and the Thief II-specific scripts across the campaign. The installed mission records and OSM were used to verify the exact distance, timers, link names, and numbered `M-Follow0` through `M-Follow2` donors. [Thief II script reference](https://thiefmissions.com/telliamed/scripts2.html)
- The original installation includes NewDark's Squirrel API and DML sample under `DOC`. The remaster's bundled Tarnished Mirror Squirrel files independently show the matching `SqRootScript` event model and core service calls. NVScript and KDScript expose community implementations for generic traps and service calls. [NVScript source](https://github.com/Xanfre/nvscript) · [KDScript documentation](https://kdau.github.io/KDScript/introduction.html)
- openDarkEngine is a GPL-2.0 reimplementation and useful format reference for offline inspection. The public Dark Engine restoration repository demonstrates a legacy x86 bridge in a different executable and distinguishes game-specific service layouts. No source or binary from either project is embedded in the campaign. [openDarkEngine](https://github.com/volca02/openDarkEngine) · [Dark Engine restoration](https://github.com/dima424658/darkengine/)

## Campaign-local loading probe

A temporary `miss1.mis.dml` requested the remaster's `squirrel` module and aliased original x86 module, then attached an observing Squirrel class to an unused script slot on the whistle. The FM's loose `.nut` was discovered and registered. Its instance received `BeginScript` and the player's `FrobInvEnd` messages on object 378 while the original whistle did nothing. The probe and the aliased OSM were rolled back after recording the runtime trace under `.local/validation/`.

## Running Interference implementation

- The campaign-local patch is fingerprinted to the original quest marker and named mission objects. It uses the original item, schema, objective variables, AI watch points, route links, conversations, and extraction room.
- The first playtest reported `birdcall schema started=true`, `distance=15.1661 radius=75`, and `birdcall signaled Basso`. The objectives page showed the signal objective checked. Enter generated two inventory-use events in the same simulation tick. The port now suppresses same-tick duplicates.
- The first playtest save showed Basso still in the gatehouse with his original pending route and setup metaproperty after the signal. The port's first version stopped thinking while it waited for the whistle. The recurring timer and stall detection restored movement.
- In the second Normal playtest, Basso followed the original markers through the torch corridor, kitchen, storeroom, and west hall. The trace recorded his arrival, door picking, conversation with Jenivere, and her follow event before the outbound west-hall leg. The screen then showed the rescue objective failed with the route guards still active. The trace and pre-escort save are under `.local/validation/`.
- The remaster's `-userpath` switch redirected Dark script logging, game settings, and test saves to the workspace. KEX's bootstrap log used the standard diagnostic location. Diagnostic logs were read or copied out for evidence.
- The NewDark service reference selects different calls by game mode. Examples include the extra stimulus-source argument and network sound calls in the Thief II interface. The rescue port uses remaster-supported AI, sound, links, properties, and quest services. This avoids rebuilding legacy native modules against the wrong service ABI.
