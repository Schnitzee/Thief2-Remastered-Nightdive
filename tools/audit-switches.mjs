import assert from "node:assert/strict";
import { readdirSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readLinks, readNames, readProperties, readScriptHierarchy } from "./dark-db.mjs";

const [root, mode] = process.argv.slice(2);
if (!root || (mode && mode !== "--json" && mode !== "--verify-paired")) {
  throw new Error("Usage: node tools/audit-switches.mjs <Thief II installation or campaign> [--json|--verify-paired]");
}

const gamesys = readDatabase(join(root, "dark.gam"));
const gamesysNames = readNames(gamesys);
const switchClasses = new Set([
  "doublebutton", "jumperswitch", "stdlever", "levernochain", "nagginglever", "stdbutton", "numberbutton",
  "trigpplate", "trigpplateimmed",
]);
const propertyNames = ["TrapFlags", "StTweqJoi", "CfgTweqJo", "StTweqRot", "CfgTweqRo", "JointPos", "FrobInfo", "ModelName"];
const fixtures = [];
const missions = readdirSync(root).filter((name) => /^miss\d+\.mis$/i.test(name))
  .sort((a, b) => a.localeCompare(b, "en", { numeric: true }));
if (!missions.length) throw new Error(`No mission databases found in ${root}`);

for (const mission of missions) {
  const database = readDatabase(join(root, mission));
  const names = new Map([...gamesysNames, ...readNames(database)]);
  const { records, parents, trace } = readScriptHierarchy(database, gamesys);
  const properties = new Map(propertyNames.map((name) => [name, new Map([
    ...readProperties(gamesys.get(`P$${name}`)), ...readProperties(database.get(`P$${name}`)),
  ])]));
  const links = ["ControlDevice", "FrobProxy", "ScriptParams", "Lock"].flatMap((relation) =>
    [...readLinks(gamesys, relation), ...readLinks(database, relation)].map(({ source, destination, data }) => ({
      source, destination, relation,
      ...(relation === "ScriptParams" && data && { parameter: data.toString("latin1").split("\0", 1)[0] }),
    })),
  );
  const outgoing = new Map();
  const attachedLinks = new Map();
  for (const link of links) {
    for (const endpoint of new Set([link.source, link.destination])) {
      if (!attachedLinks.has(endpoint)) attachedLinks.set(endpoint, []);
      attachedLinks.get(endpoint).push(link);
    }
    if (link.relation === "ControlDevice") {
      if (!outgoing.has(link.source)) outgoing.set(link.source, []);
      outgoing.get(link.source).push(link.destination);
    }
  }

  function inheritedProperties(id) {
    const result = {};
    const seen = new Set();
    function visit(donor) {
      if (seen.has(donor)) return;
      seen.add(donor);
      for (const [name, entries] of properties) {
        const bytes = entries.get(donor);
        if (bytes && !(name in result)) result[name] = { donor, bytes: bytes.toString("hex") };
      }
      for (const parent of parents.get(donor) ?? []) visit(parent);
    }
    visit(id);
    return result;
  }

  function downstream(id) {
    const visited = new Set([id]);
    const receivers = [];
    const queue = [{ from: id, depth: 0 }];
    for (const { from, depth } of queue) {
      for (const destination of outgoing.get(from) ?? []) {
        if (visited.has(destination)) continue;
        visited.add(destination);
        const scripts = [...new Set(trace(destination).map(({ name }) => name))];
        receivers.push({ id: destination, name: names.get(destination) ?? null, depth: depth + 1, scripts });
        queue.push({ from: destination, depth: depth + 1 });
      }
    }
    return receivers;
  }

  const ids = [...new Set([...parents.keys(), ...records.keys()])].filter((id) => id > 0).sort((a, b) => a - b);
  for (const id of ids) {
    const slots = trace(id);
    const controllers = slots.filter(({ name }) => switchClasses.has(name.toLowerCase()));
    if (!controllers.length) continue;
    fixtures.push({
      mission, id, name: names.get(id) ?? null, controllers, slots,
      properties: inheritedProperties(id),
      links: attachedLinks.get(id) ?? [],
      receivers: downstream(id),
    });
  }
}

if (mode === "--verify-paired") {
  const paired = fixtures.filter(({ controllers }) => controllers.some(({ name }) => name === "DoubleButton"));
  assert.equal(paired.length, 65, "Original paired switch count differs");
  for (const { mission, id, controllers, properties } of paired) {
    const label = `${mission}/${id}`;
    assert.ok(controllers.some(({ name, donor }) => name === "DoubleButton" && donor === -2214), label);
    assert.equal(Buffer.from(properties.ModelName.bytes, "hex").toString("latin1").split("\0", 1)[0], "vswitch1", label);
    const config = Buffer.from(properties.CfgTweqJo.bytes, "hex");
    assert.equal(properties.CfgTweqJo.donor, -2214, label);
    assert.equal(config.readUInt32LE(config.length - 4), 2, label);
    const positions = Buffer.from(properties.JointPos.bytes, "hex");
    assert.equal(positions.readFloatLE(0), positions.readFloatLE(4), `${label} authored unequal button coordinates`);
  }
  assert.ok(paired.some(({ mission, id }) => mission === "miss1.mis" && id === 440));
  console.log("Verified model, primary joint and matched authored coordinates for all 65 paired switches.");
} else if (mode === "--json") {
  console.log(JSON.stringify(fixtures, null, 2));
} else {
  const totals = new Map();
  for (const fixture of fixtures) {
    for (const name of new Set(fixture.controllers.map(({ name }) => name))) {
      totals.set(name, (totals.get(name) ?? 0) + 1);
    }
  }
  console.log(`${fixtures.length} original fixtures across ${missions.length} databases`);
  for (const [name, count] of [...totals].sort()) console.log(`${name} ${count}`);
  const directReceivers = new Set(fixtures.flatMap(({ mission, receivers }) =>
    receivers.filter(({ depth }) => depth === 1).map(({ id }) => `${mission}/${id}`)));
  console.log(`${directReceivers.size} distinct immediate ControlDevice receivers`);
  const books = fixtures.filter(({ controllers }) =>
    controllers.some(({ chain }) => chain.includes(-2575)));
  console.log(`Camouflaged books: ${books.map(({ mission, id }) => `${mission}/${id}`).join(", ")}`);
}
