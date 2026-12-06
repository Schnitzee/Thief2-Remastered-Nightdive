import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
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

console.log("Verified the Eavesdropping and Soulforge attachments and five rejection cases.");
