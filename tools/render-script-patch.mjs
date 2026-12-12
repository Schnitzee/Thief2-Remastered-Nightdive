import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { readDatabase, readLinks, readNames, readProperties, readQuest, readScriptHierarchy } from "./dark-db.mjs";

function quote(text) {
  assert.match(text, /^[\w .-]+$/, "Expected a name without DML escapes");
  return '"' + text + '"';
}

export function renderScriptPatch(campaign, spec) {
  assert.match(spec.database, /^(dark\.gam|miss[1-9][0-9]*\.mis)$/);
  const database = readDatabase(join(campaign, spec.database));
  const gamesys = spec.database === "dark.gam" ? new Map() : readDatabase(join(campaign, "dark.gam"));
  const names = new Map([...readNames(gamesys), ...readNames(database)]);
  const quest = readQuest(database);
  const { records, parents, trace } = readScriptHierarchy(database, gamesys);
  const flags = new Map(readProperties(database.get("P$TrapFlags")));
  const questDirectives = new Map(readProperties(database.get("P$TrapQVar")));
  const links = readLinks(database, "ControlDevice");

  const identity = [];
  if (spec.fingerprint.quest) {
    const { name, value } = spec.fingerprint.quest;
    assert.match(name, /^\w+$/);
    assert.equal(quest.get(name), value, "Quest fingerprint mismatch for " + name);
    identity.push("    QVAR " + name + " == " + value);
  }
  assert.ok(spec.fingerprint.names.length >= 2, "Require at least two named fingerprint checks");
  for (const { id, name } of spec.fingerprint.names) {
    assert.equal(names.get(id), name, "Name fingerprint mismatch for object " + id);
    identity.push("    NAME " + id + " " + quote(name));
  }

  const edits = [];
  const seen = new Set();
  for (const { id, slot, original, replacement, additionalSlots = [], suppressInherited, trapFlags, trapQuest,
    controlDevice, controlDeviceFrom, playerFactoryTarget, comment } of spec.slots) {
    assert.ok(records.has(id) || parents.has(id) || names.has(id), "Unknown object " + id);
    assert.ok(!seen.has(id), "More than one patch block for object " + id);
    seen.add(id);
    const record = records.get(id);
    const assignments = [{ slot, original, replacement }, ...additionalSlots];
    assert.equal(new Set(assignments.map((entry) => entry.slot)).size, assignments.length,
      "Duplicate script slot for object " + id);
    for (const entry of assignments) {
      assert.ok(Number.isInteger(entry.slot) && entry.slot >= 0 && entry.slot < 4, "Script slot outside 0–3");
      assert.equal(record?.slots[entry.slot] || null, entry.original, "Original script slot mismatch for object " + id);
    }
    if (suppressInherited) {
      const inherited = trace(id).filter((entry) => entry.donor !== id).map(({ name }) => name).sort();
      assert.deepEqual(inherited, [...suppressInherited].sort(), "Inherited script mismatch for object " + id);
    }
    if (trapFlags !== undefined)
      assert.equal(flags.get(id)?.readUInt32LE(), trapFlags, "Trap flags mismatch for object " + id);
    if (trapQuest !== undefined) {
      const raw = questDirectives.get(id);
      assert.ok(raw && raw.length >= 5 && raw.readUInt32LE() === raw.length - 4 && raw.at(-1) === 0,
        "Missing or invalid TrapQVar property on object " + id);
      assert.equal(raw.toString("latin1", 4, raw.length - 1), trapQuest, "Quest directive mismatch for object " + id);
    }
    if (controlDevice) {
      const destinations = links.filter(({ source }) => source === id).map(({ destination }) => destination);
      assert.deepEqual(destinations, controlDevice, "ControlDevice targets mismatch for object " + id);
    }
    if (controlDeviceFrom) {
      const sources = links.filter(({ destination }) => destination === id).map(({ source }) => source);
      assert.deepEqual(sources, controlDeviceFrom, "ControlDevice sources mismatch for object " + id);
    }
    if (playerFactoryTarget !== undefined) {
      const targets = readLinks(database, "PlayerFactory").filter(({ source }) => source === id)
        .map(({ destination }) => destination);
      assert.deepEqual(targets, [playerFactoryTarget], "PlayerFactory target mismatch for object " + id);
    }
    if (comment) edits.push(...comment.split("\n").map((line) => "// " + line));
    edits.push((record ? "" : "+") + 'ObjProp ' + id + ' "Scripts"', "{");
    for (const entry of assignments) edits.push('    "Script ' + entry.slot + '" ' + quote(entry.replacement));
    if (suppressInherited) edits.push('    "Don\'t Inherit" TRUE');
    edits.push("}", "");
  }
  assert.ok(edits.length, "The patch needs at least one script edit");
  const modules = (spec.requiredModules ?? []).map((name) => "#script " + quote(name));
  if (modules.length) modules.push("");
  return ["DML1", "", "FINGERPRINT", "{", ...identity, "}", "", ...modules, ...edits].join("\n");
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [campaign, manifest] = process.argv.slice(2);
  if (!campaign || !manifest)
    throw new Error("Usage: node tools/render-script-patch.mjs <Thief2 campaign path> <attachment manifest.json>");
  process.stdout.write(renderScriptPatch(campaign, JSON.parse(readFileSync(manifest, "utf8"))));
}
