import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readLinks, readNames, readProperties, readQuest, readScriptHierarchy } from "./dark-db.mjs";
import { renderScriptPatch } from "./render-script-patch.mjs";

const campaign = process.argv[2];
if (!campaign) throw new Error("Usage: node tools/test-script-attachments.mjs <Thief2 campaign path>");

const fixture = JSON.parse(readFileSync(new URL("./attachments/miss16-camera-relay.json", import.meta.url), "utf8"));
const deployed = readFileSync(new URL("../campaign/miss16.mis.dml", import.meta.url), "utf8");
assert.equal(renderScriptPatch(campaign, fixture), deployed.replaceAll("\r\n", "\n"));

const incorrectFlags = structuredClone(fixture);
incorrectFlags.slots[0].trapFlags = 2;
assert.throws(() => renderScriptPatch(campaign, incorrectFlags), /Trap flags mismatch/);

const unexpectedInheritance = structuredClone(fixture);
unexpectedInheritance.slots[0].suppressInherited = [];
assert.throws(() => renderScriptPatch(campaign, unexpectedInheritance), /Inherited script mismatch/);

const duplicateSlot = structuredClone(fixture);
duplicateSlot.slots.push(duplicateSlot.slots[0]);
assert.throws(() => renderScriptPatch(campaign, duplicateSlot), /More than one patch block/);

const unexpectedMission = structuredClone(fixture);
unexpectedMission.database = "miss4.mis";
assert.throws(() => renderScriptPatch(campaign, unexpectedMission), /Name fingerprint mismatch/);

const listeningRooms = JSON.parse(readFileSync(new URL("./attachments/miss6-listening-rooms.json", import.meta.url), "utf8"));
const listeningPatch = readFileSync(new URL("../campaign/miss6.mis.dml", import.meta.url), "utf8");
assert.equal(renderScriptPatch(campaign, listeningRooms), listeningPatch.replaceAll("\r\n", "\n"));

const occupiedRoomSlot = structuredClone(listeningRooms);
occupiedRoomSlot.slots[1].slot = 0;
assert.throws(() => renderScriptPatch(campaign, occupiedRoomSlot), /Original script slot mismatch/);

const wrongPlayerFactory = structuredClone(listeningRooms);
wrongPlayerFactory.slots.find(({ replacement }) => replacement === "VictoryCheck").playerFactoryTarget = -1;
assert.throws(() => renderScriptPatch(campaign, wrongPlayerFactory), /PlayerFactory target mismatch/);

const keypad = JSON.parse(readFileSync(new URL("./attachments/miss4-vault-keypad.json", import.meta.url), "utf8"));
const keypadPatch = readFileSync(new URL("../campaign/miss4.mis.dml", import.meta.url), "utf8");
assert.equal(renderScriptPatch(campaign, keypad), keypadPatch.replaceAll("\r\n", "\n"));

const alteredCode = structuredClone(keypad);
alteredCode.slots.find((slot) => slot.replacement === "T2MatchQuestDigits").trapQuest = '"0000:door_combo';
assert.throws(() => renderScriptPatch(campaign, alteredCode), /Quest directive mismatch/);

const warehouse = JSON.parse(readFileSync(new URL("./attachments/miss2-warehouse-keypads.json", import.meta.url), "utf8"));
const warehousePatch = readFileSync(new URL("../campaign/miss2.mis.dml", import.meta.url), "utf8");
const modelPatch = ["", "// The secret lift painting exposes the rear surface of the original model.",
  '+ObjProp 257 "ModelName" = "t2paint6"', "", "// Match the camera lever's ON/OFF labels to its original handle geometry.",
  '+ObjProp 1798 "ModelName" = "t2swchup"', ""].join("\n");
assert.equal(renderScriptPatch(campaign, warehouse) + modelPatch, warehousePatch.replaceAll("\r\n", "\n"));
const shipping = readDatabase(join(campaign, warehouse.database));
const shippingGamesys = readDatabase(join(campaign, "dark.gam"));
const shippingHierarchy = readScriptHierarchy(shipping, shippingGamesys);
assert.ok(shippingHierarchy.parents.get(257).includes(-215));
assert.ok(shippingHierarchy.parents.get(1798).includes(-449));
const shippingDevices = readLinks(shipping, "ControlDevice");
assert.ok(shippingDevices.some(({ source, destination }) => source === 144 && destination === 257));
assert.ok(shippingDevices.some(({ source, destination }) => source === 1798 && destination === 1792));
const rotatingDoors = new Set([...readProperties(shipping.get("P$RotDoor"))].map(([id]) => id));
const modelDonor = -6113;
assert.equal(readNames(shippingGamesys).get(modelDonor), "whbaydoor2");
const originalBayDoors = [...rotatingDoors].filter((id) => shippingHierarchy.parents.get(id)?.includes(modelDonor));
assert.deepEqual(originalBayDoors.sort((a, b) => a - b), [303, 305, 1019, 1020, 1026, 1027, 1031, 1776, 1799]);
assert.deepEqual(shippingHierarchy.trace(modelDonor).map(({ name }) => name), ["StdDoor", "LockSounds"]);
for (const id of originalBayDoors)
  assert.deepEqual(shippingHierarchy.trace(id).map(({ name }) => name), ["StdDoor", "LockSounds"]);
const campaignGamesysPatch = readFileSync(new URL("../campaign/gamesys.dml", import.meta.url), "utf8");
for (const [id, donor, model] of [[-443, "ControlPanel", "control"], [-152, "FootLocker", "footlock"],
  [-426, "ClockFace", "watchfac"]]) {
  assert.equal(readNames(shippingGamesys).get(id), donor);
  assert.equal(new Map(readProperties(shippingGamesys.get("P$ModelName"))).get(id).toString("latin1").split("\0", 1)[0], model);
  assert.ok(campaignGamesysPatch.includes(`ObjProp "${donor}" "ModelName" = "t2${model}"`));
}
assert.equal(readNames(shippingGamesys).get(-2648), "CreateTrap");
assert.deepEqual(shippingHierarchy.records.get(-2648).slots, ["TrapRelease", "", "", ""]);
assert.equal(new Map(readProperties(shippingGamesys.get("P$TrapFlags"))).get(-2648).readUInt32LE(), 8);
assert.match(campaignGamesysPatch, /ObjProp "CreateTrap" "Scripts"\s*\{\s*"Script 0" "T2TrapRelease"\s*\}/);
for (const [mission, receiver, item] of [[10, 720, 699], [12, 161, 373], [12, 935, 374], [13, 931, 1002], [13, 935, 1014]]) {
  const db = readDatabase(join(campaign, `miss${mission}.mis`));
  assert.ok(readScriptHierarchy(db, shippingGamesys).trace(receiver).some(({ donor, name }) =>
    donor === -2648 && name === "TrapRelease"));
  assert.ok(readLinks(db, "Contains").some(({ source, destination }) => source === receiver && destination === item));
  assert.ok(readLinks(db, "ControlDevice").some(({ destination }) => destination === receiver));
}
const masks = new Map(readProperties(shippingGamesys.get("P$CanAttach")));
assert.equal(masks.get(-3114).readInt32LE(), 3);
assert.equal(masks.get(-2603).readInt32LE(), 1);
assert.equal(masks.get(-6102).readInt32LE(), 2);
assert.deepEqual(shippingHierarchy.records.get(-3114).slots, ["DeployVine", "", "", ""]);
assert.deepEqual(shippingHierarchy.records.get(-2573).slots, ["RopeFX", "", "", ""]);
assert.match(campaignGamesysPatch, /ObjProp "VineArrow" "Scripts"\s*\{\s*"Script 0" "DeployRope"\s*"Script 1" "T2RopeSurfaceRules"\s*\}/);
assert.match(campaignGamesysPatch, /ObjProp "RopeArrow" "Scripts"\s*\{\s*"Script 1" "T2RopeSurfaceRules"\s*\}/);
assert.match(campaignGamesysPatch, /ObjProp "RopeArrowRope" "Scripts"\s*\{\s*"Script 1" "T2VineRope"\s*\}/);
assert.match(campaignGamesysPatch, /\+ObjProp "whbaydoor2" "Scripts"\s*\{\s*"Script 0" "T2WarehouseDoorDisplay"\s*\}/);
const bookDonor = -2575;
assert.equal(readNames(shippingGamesys).get(bookDonor), "CamoButton-Book");
assert.ok(!shippingHierarchy.records.has(bookDonor));
assert.deepEqual(shippingHierarchy.trace(bookDonor).map(({ name }) => name), ["StdLever"]);
assert.equal(new Map(readProperties(shippingGamesys.get("P$TrapFlags"))).get(bookDonor).readUInt32LE(), 2);
assert.match(campaignGamesysPatch, /\+ObjProp "CamoButton-Book" "Scripts"\s*\{\s*"Script 0" "T2BookLever"\s*"Don't Inherit" TRUE\s*\}/);
for (const [id, name] of [[-1704, "RelayTrap"], [-2120, "Inverter"]]) {
  assert.equal(readNames(shippingGamesys).get(id), name);
  assert.deepEqual(shippingHierarchy.records.get(id).slots, ["TrapRelay", "", "", ""]);
  assert.match(campaignGamesysPatch, new RegExp(`ObjProp "${name}" "Scripts"\\s*\\{\\s*"Script 0" "T2TrapRelay"\\s*\\}`));
}
const running = readDatabase(join(campaign, "miss1.mis"));
assert.equal(readNames(shippingGamesys).get(-3851), "PatrolTrap");
assert.deepEqual(shippingHierarchy.records.get(-3851).slots, ["TrapPatrol", "", "", ""]);
assert.match(campaignGamesysPatch, /ObjProp "PatrolTrap" "Scripts"\s*\{\s*"Script 0" "T2LinkedPatrolTrap"\s*\}/);
assert.ok(readScriptHierarchy(running, shippingGamesys).trace(454).some(({ donor }) => donor === -3851));
assert.equal(new Map(readProperties(running.get("P$TrapFlags"))).get(454).readUInt32LE(), 9);
assert.ok(readLinks(running, "ControlDevice").some(({ source, destination }) => source === 404 && destination === 454));
assert.ok(readLinks(running, "ControlDevice").some(({ source, destination }) => source === 454 && destination === 223));
assert.deepEqual(readScriptHierarchy(running, shippingGamesys).records.get(400).slots, ["VOSounds", "TrapRelay", "", ""]);
assert.equal(new Map(readProperties(running.get("P$TrapFlags"))).get(400).readUInt32LE(), 9);
const runningPatch = readFileSync(new URL("../campaign/miss1.mis.dml", import.meta.url), "utf8");
assert.match(runningPatch, /ObjProp 400 "Scripts"\s*\{\s*"Script 1" "T2TrapRelay"\s*\}/);
assert.equal(readNames(shippingGamesys).get(-3090), "TorchLever");
assert.deepEqual(shippingHierarchy.trace(-3090).map(({ name }) => name), ["StdLever"]);
assert.match(campaignGamesysPatch, /\+ObjProp "TorchLever" "Scripts"\s*\{\s*"Script 0" "T2RotateLever"\s*"Don't Inherit" TRUE\s*\}/);
const framedFireplace = readDatabase(join(campaign, "miss4.mis"));
assert.equal(readLinks(framedFireplace, "FrobProxy")
  .find(({ source, destination }) => source === 1595 && destination === 1579).data.readUInt32LE(), 16);
assert.deepEqual(readLinks(framedFireplace, "ControlDevice")
  .filter(({ source }) => source === 1595).map(({ destination }) => destination).sort((a, b) => a - b),
  [1121, 1560, 1594]);
assert.equal(readNames(shippingGamesys).get(-5389), "Capacitor");
assert.deepEqual(shippingHierarchy.records.get(-5389).slots, ["TrapCapacitor", "", "", ""]);
assert.match(campaignGamesysPatch, /ObjProp "Capacitor" "Scripts"\s*\{\s*"Script 0" "T2TrapCapacitor"\s*\}/);
const forge = readDatabase(join(campaign, "miss16.mis"));
assert.equal(new Map(readProperties(forge.get("P$ScriptTim"))).get(587).readUInt32LE(), 120);
const bankDb = readDatabase(join(campaign, "miss7.mis"));
const bankTiming = new Map(readProperties(bankDb.get("P$ScriptTim")));
assert.equal(bankTiming.get(298).readUInt32LE(), 30);
const selfTiming = readLinks(bankDb, "ScriptParams").find(({ source, destination }) => source === 273 && destination === 273);
assert.equal(selfTiming.data.toString("latin1").split("\0", 1)[0], "15");
assert.equal(readNames(shippingGamesys).get(-449), "Sliding On/Off");
assert.equal(new Map(readProperties(shippingGamesys.get("P$ModelName"))).get(-449).toString("latin1").split("\0", 1)[0], "swchup");
assert.match(campaignGamesysPatch, /ObjProp "Sliding On\/Off" "ModelName" = "t2swchup"/);
const blackmail = readDatabase(join(campaign, "miss9.mis"));
assert.deepEqual(readScriptHierarchy(blackmail, shippingGamesys).trace(329).map(({ name }) => name), ["StdButton"]);
assert.equal(new Map(readProperties(blackmail.get("P$TrapFlags"))).get(329).readUInt32LE(), 1);
assert.deepEqual(readLinks(blackmail, "ControlDevice").filter(({ source }) => source === 329)
  .map(({ destination }) => destination), [365, 368]);
const blackmailPatch = readFileSync(new URL("../campaign/miss9.mis.dml", import.meta.url), "utf8");
assert.match(blackmailPatch, /\+ObjProp 329 "Scripts"\s*\{\s*"Script 0" "T2OnceButton"\s*"Don't Inherit" TRUE\s*\}/);
assert.equal(readNames(shippingGamesys).get(-1823), "QuestVarTrap");
assert.deepEqual(shippingHierarchy.records.get(-1823).slots, ["TrapSetQVar", "", "", ""]);
assert.match(campaignGamesysPatch, /ObjProp "QuestVarTrap" "Scripts"\s*\{\s*"Script 0" "T2SetQuestDigits"\s*\}/);

const bank = JSON.parse(readFileSync(new URL("./attachments/miss7-vault-inverters.json", import.meta.url), "utf8"));
const bankPatch = readFileSync(new URL("../campaign/miss7.mis.dml", import.meta.url), "utf8");
assert.equal(renderScriptPatch(campaign, bank), bankPatch.replaceAll("\r\n", "\n"));

const courier = JSON.parse(readFileSync(new URL("./attachments/miss8-courier-note.json", import.meta.url), "utf8"));
const courierPatch = readFileSync(new URL("../campaign/miss8.mis.dml", import.meta.url), "utf8");
assert.equal(renderScriptPatch(campaign, courier), courierPatch.replaceAll("\r\n", "\n"));

const rubies = JSON.parse(readFileSync(new URL("./attachments/miss10-ruby-eyes.json", import.meta.url), "utf8"));
const trailPatch = readFileSync(new URL("../campaign/miss10.mis.dml", import.meta.url), "utf8").replaceAll("\r\n", "\n");
assert.ok(trailPatch.startsWith(renderScriptPatch(campaign, rubies) + "\n"));
const trail = readDatabase(join(campaign, rubies.database));
const trailGamesys = readDatabase(join(campaign, "dark.gam"));
const rubyDonor = rubies.fingerprint.names.find(({ name }) => name === "RubyEye").id;
const trailScripts = readScriptHierarchy(trail, trailGamesys);
const rubyKeys = [...readProperties(trail.get("P$KeySrc"))].filter(([id]) => trailScripts.parents.get(id)?.includes(rubyDonor));
const rubySlots = rubies.slots.filter(({ replacement }) => replacement === "T2RubyEyeConsumption");
assert.deepEqual(rubySlots.map(({ id }) => id), rubyKeys.map(([id]) => id).sort((a, b) => a - b));
for (const { id } of rubySlots)
  assert.deepEqual(trailScripts.trace(id).map(({ name }) => name), ["StdKey"]);
assert.deepEqual(trailScripts.trace(430).map(({ name }) => name), ["MapSupplement", "StdButton", "StdScroll"]);
assert.equal(readQuest(trail).get("goal_target_1"), 430);
assert.equal(readQuest(trail).get("goal_type_1"), 1);
assert.equal(new Map(readProperties(trail.get("P$Automap"))).get(430).readInt32LE(), 3);
const removedByDifficulty = new Map(readProperties(trail.get("P$DiffDestr")));
for (const [difficulty, expected] of [[0, [487, 696]], [1, [868, 894]], [2, [937, 938]]]) {
  const active = rubyKeys.filter(([id]) => !(removedByDifficulty.get(id).readUInt32LE() & (1 << difficulty)));
  assert.deepEqual(active.map(([id]) => id).sort((a, b) => a - b), expected);
  assert.deepEqual(active.map(([, key]) => [...key.subarray(0, 5)]), [[1, 1, 0, 0, 0], [1, 1, 0, 0, 0]]);
}
const sockets = [...readProperties(trail.get("P$KeyDst"))];
assert.deepEqual(sockets.map(([id]) => id).sort((a, b) => a - b), [364, 365]);
for (const [id, key] of sockets) {
  assert.deepEqual([...key], [0, 1, 0, 0, 0, 1]);
  assert.equal(trailScripts.trace(id)[0].name, "TransformLock");
  assert.deepEqual(readLinks(trail, "Lock").filter(({ destination }) => destination === id)
    .map(({ source }) => source).sort((a, b) => a - b), [103, 719]);
}

const recordings = JSON.parse(readFileSync(new URL("./attachments/miss11-recording-goal.json", import.meta.url), "utf8"));
const recordingPatch = readFileSync(new URL("../campaign/miss11.mis.dml", import.meta.url), "utf8").replaceAll("\r\n", "\n");
assert.ok(recordingPatch.startsWith(renderScriptPatch(campaign, recordings) + "\n"),
  "The complete generated recording and scripture patch must precede the sky settings");

for (const mission of [12, 13]) {
  const library = JSON.parse(readFileSync(new URL(`./attachments/miss${mission}-library-triggers.json`, import.meta.url), "utf8"));
  const libraryPatch = readFileSync(new URL(`../campaign/miss${mission}.mis.dml`, import.meta.url), "utf8");
  assert.equal(renderScriptPatch(campaign, library), libraryPatch.replaceAll("\r\n", "\n"));
}

for (const [mission, name] of [[14, "cargo"], [15, "kidnap"]]) {
  const spec = JSON.parse(readFileSync(new URL(`./attachments/miss${mission}-${name}-objectives.json`, import.meta.url), "utf8"));
  const patch = readFileSync(new URL(`../campaign/miss${mission}.mis.dml`, import.meta.url), "utf8");
  assert.equal(renderScriptPatch(campaign, spec), patch.replaceAll("\r\n", "\n"));
  const otherReader = structuredClone(spec);
  otherReader.slots[0].controlDeviceFrom = [1];
  assert.throws(() => renderScriptPatch(campaign, otherReader), /ControlDevice sources mismatch/);
  if (mission === 15) {
    const kidnap = readDatabase(join(campaign, spec.database));
    const { records } = readScriptHierarchy(kidnap, shippingGamesys);
    assert.deepEqual(records.get(508).slots, ["StdScroll", "TrigInvFrob", "", ""]);
    assert.equal(new Map(readProperties(kidnap.get("P$Book"))).get(508).toString("latin1", 4, 8), "m15b");
  }
}

console.log("Verified twelve campaign attachment manifests, Trail of Blood difficulty fixtures, and nine rejection cases.");
