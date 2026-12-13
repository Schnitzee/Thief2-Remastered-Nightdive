import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readLinks, readNames, readProperties, readScriptHierarchy } from "./dark-db.mjs";

const [root, ...options] = process.argv.slice(2);
const inventoryOption = options.indexOf("--compatibility");
const inventoryPath = inventoryOption < 0 ? null : options.splice(inventoryOption, 2)[1];
const modes = new Set(options);
if (!root || (inventoryOption >= 0 && !inventoryPath) || options.some((mode) =>
  !["--json", "--interactions", "--verify-paired"].includes(mode))) {
  throw new Error("Usage: node tools/audit-switches.mjs <Thief II installation or campaign> " +
    "[--interactions] [--json|--verify-paired] [--compatibility <audit-campaign JSON>]");
}

const broad = modes.has("--interactions");
const inventory = inventoryPath ? JSON.parse(readFileSync(inventoryPath, "utf8")) : null;
const classStatus = new Map((inventory?.classes ?? []).map(({ name, status }) => [name.toLowerCase(), status]));
const patchesByObject = new Map();
for (const patch of inventory?.attachments ?? []) {
  if (patch.id == null) continue;
  const key = `${patch.mission ?? "gamesys"}/${patch.id}`;
  if (!patchesByObject.has(key)) patchesByObject.set(key, []);
  patchesByObject.get(key).push(patch);
}
const gamesys = readDatabase(join(root, "dark.gam"));
const gamesysNames = readNames(gamesys);
const switchClasses = new Set([
  "doublebutton", "jumperswitch", "stdlever", "levernochain", "nagginglever", "stdbutton", "numberbutton",
  "trigpplate", "trigpplateimmed",
]);
const propertyNames = ["TrapFlags", "StTweqJoi", "CfgTweqJo", "StTweqRot", "CfgTweqRo", "JointPos", "FrobInfo", "ModelName"];
if (broad) propertyNames.push("Locked", "KeySrc", "KeyDst", "TransDoor", "RotDoor", "PhysPPlate", "PhysType",
  "Collision", "ScriptTim", "TrapQVar", "InvType", "DiffScript", "DiffDestro", "DiffPermi", "DiffLock");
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
  const relations = ["ControlDevice", "FrobProxy", "ScriptParams", "Lock"];
  if (broad) relations.push("Route", "Contains", "Owns", "TerrPath", "AIConversationActor");
  const links = relations.flatMap((relation) =>
    [...readLinks(gamesys, relation), ...readLinks(database, relation)].map(({ source, destination, data }) => ({
      source, destination, relation,
      ...(relation === "ScriptParams" && data && { parameter: data.toString("latin1").split("\0", 1)[0] }),
      ...(broad && data && { data: data.toString("hex") }),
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

  function donorChain(id) {
    const seen = new Set();
    function visit(donor) {
      if (seen.has(donor)) return;
      seen.add(donor);
      for (const base of parents.get(donor) ?? []) visit(base);
    }
    visit(id);
    return [...seen];
  }

  function inheritedProperties(id) {
    const result = {};
    for (const donor of donorChain(id)) {
      for (const [name, entries] of properties) {
        const bytes = entries.get(donor);
        if (bytes && !(name in result)) result[name] = { donor, bytes: bytes.toString("hex") };
      }
    }
    return result;
  }

  function relevantPatches(id) {
    const number = Number(/^miss(\d+)/i.exec(mission)[1]);
    return donorChain(id).flatMap((donor) => {
      const global = patchesByObject.get(`gamesys/${donor}`) ?? [];
      const local = patchesByObject.get(`${number}/${donor}`) ?? [];
      return [...global, ...local];
    }).map(({ file, id: target, slot, original, replacement, stopsInheritance }) =>
      ({ file, target, slot, original, replacement, ...(stopsInheritance && { stopsInheritance }) }));
  }

  function describeScripts(slots) {
    return [...new Set(slots.map(({ name }) => name))].map((name) => ({
      name,
      status: classStatus.get(name.toLowerCase()) ?? "unclassified",
    }));
  }

  function downstream(id, proxies) {
    const visited = new Set([id, ...proxies]);
    const receivers = [];
    const queue = [id, ...proxies].map((from) => ({ from, depth: 0 }));
    for (const { from, depth } of queue) {
      for (const destination of outgoing.get(from) ?? []) {
        if (visited.has(destination)) continue;
        visited.add(destination);
        const scripts = describeScripts(trace(destination));
        receivers.push({ id: destination, name: names.get(destination) ?? null, depth: depth + 1,
          scripts: broad ? scripts : scripts.map(({ name }) => name),
          ...(broad && { scriptPatches: relevantPatches(destination) }) });
        queue.push({ from: destination, depth: depth + 1 });
      }
    }
    return receivers;
  }

  const ids = [...new Set([...parents.keys(), ...records.keys()])].filter((id) => id > 0).sort((a, b) => a - b);
  for (const id of ids) {
    const slots = trace(id);
    const controllers = slots.filter(({ name }) => switchClasses.has(name.toLowerCase()));
    if (!broad && !controllers.length) continue;
    const authored = inheritedProperties(id);
    const objectLinks = attachedLinks.get(id) ?? [];
    const frob = authored.FrobInfo && Buffer.from(authored.FrobInfo.bytes, "hex").subarray(0, 12);
    const proxies = broad ? objectLinks.filter(({ relation }) => relation === "FrobProxy")
      .map(({ source, destination }) => source === id ? destination : source) : [];
    const kinds = [
      ...(controllers.length ? ["controller"] : []),
      ...(frob?.some(Boolean) ? ["frob"] : []),
      ...(authored.RotDoor || authored.TransDoor ? ["door"] : []),
      ...(authored.Locked || authored.KeySrc || authored.KeyDst ? ["key-or-lock"] : []),
      ...(objectLinks.some(({ relation }) => relation === "ControlDevice") ? ["circuit"] : []),
      ...(proxies.length ? ["proxy"] : []),
      ...(slots.some(({ name }) => /^(trig|trap)|elevator|clock|machine|light/i.test(name)) ? ["scripted-device"] : []),
    ];
    if (broad && !kinds.length) continue;
    fixtures.push({
      mission, id, name: names.get(id) ?? null, controllers, slots,
      ...(broad && { kinds, donors: (parents.get(id) ?? []).map((donor) => ({ id: donor, name: names.get(donor) ?? null })),
        scripts: describeScripts(slots), scriptPatches: relevantPatches(id) }),
      properties: authored,
      links: objectLinks,
      receivers: downstream(id, proxies),
    });
  }
}

if (modes.has("--verify-paired")) {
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
} else if (modes.has("--json")) {
  console.log(JSON.stringify(fixtures, null, 2));
} else if (broad) {
  const gaps = new Map();
  for (const { mission, scripts } of fixtures) {
    for (const { name, status } of scripts) {
      if (!["uninvestigated", "native-mismatch"].includes(status)) continue;
      if (!gaps.has(name)) gaps.set(name, { name, status, objects: 0, missions: new Set() });
      const gap = gaps.get(name);
      ++gap.objects;
      gap.missions.add(mission);
    }
  }
  console.log(`${fixtures.length} original interaction objects across ${missions.length} databases`);
  console.table([...gaps.values()].sort((a, b) => b.objects - a.objects)
    .map(({ missions: affectedMissions, ...gap }) => ({ ...gap, missions: affectedMissions.size })));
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
