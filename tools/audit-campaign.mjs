import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { readDatabase, readLinks, readModules, readScripts } from "./dark-db.mjs";

const [campaign, remaster] = process.argv.slice(2);
if (!campaign || !remaster) {
  throw new Error("Usage: node tools/audit-campaign.mjs <Thief2 campaign path> <remaster path>");
}

const baseNames = new Map(readdirSync(remaster).map((name) => [name.toLowerCase(), name]));
const nativeModules = new Map();

function getNativeStrings(module) {
  if (!nativeModules.has(module)) {
    const file = baseNames.get(`${module}-windows-x86_64.dll`);
    const padded = module.replace(/^miss(\d)$/, "miss0$1");
    const nearMatch = padded !== module && baseNames.get(`${padded}-windows-x86_64.dll`);
    const strings = new Set();
    if (file) {
      const binary = readFileSync(join(remaster, file)).toString("latin1");
      for (const match of binary.matchAll(/(?:^|\0)([a-zA-Z_][a-zA-Z_0-9]{2,31})(?=\0)/g)) {
        strings.add(match[1].toLowerCase());
      }
    }
    nativeModules.set(module, { file, nearMatch, strings });
  }
  return nativeModules.get(module);
}

function classNames(records) {
  const names = new Map();
  for (const { slots } of records) {
    for (const name of slots) {
      if (name.trim()) names.set(name.toLowerCase(), name);
    }
  }
  return [...names.values()].sort();
}

function missionScriptRecords(mission, gamesys) {
  const missionScripts = readScripts(mission);
  const records = new Map([...readScripts(gamesys), ...missionScripts].map((record) => [record.id, record]));
  const donors = new Map();
  for (const { source, destination } of [...readLinks(gamesys, "MetaProp"), ...readLinks(mission, "MetaProp")]) {
    if (!donors.has(source)) donors.set(source, []);
    donors.get(source).push(destination);
  }

  const visited = new Set();
  const reachable = [];
  function visit(id) {
    if (visited.has(id)) return;
    visited.add(id);
    const scripts = records.get(id);
    if (scripts) reachable.push(scripts);
    if (!scripts?.stopInheritance) {
      for (const donor of donors.get(id) ?? []) visit(donor);
    }
  }

  for (const id of donors.keys()) if (id > 0) visit(id);
  for (const { id } of missionScripts) if (id > 0) visit(id);
  return { direct: classNames(missionScripts), reachable: classNames(reachable) };
}

const sourceDir = fileURLToPath(new URL("../campaign/sq_scripts/", import.meta.url));
const sharedPorts = new Set();
for (const file of readdirSync(sourceDir).filter((name) => name.endsWith(".nut"))) {
  const source = readFileSync(join(sourceDir, file), "utf8");
  for (const [, name] of source.matchAll(/^\s*class\s+(\w+)\s+extends\s+/gm)) {
    sharedPorts.add(name.toLowerCase());
  }
}
const files = new Set(readdirSync(campaign).map((name) => name.toLowerCase()));
const flags = readFileSync(join(campaign, "strings", "MISSFLAG.STR"), "utf8");
const next = new Map(Array.from(flags.matchAll(/^miss_(\d+)_next:\s*"(\d+)"/gm),
  ([, from, to]) => [Number(from), Number(to)]));
const missions = new Map(Array.from(flags.matchAll(/^miss_(\d+):\s*"([^"]*)"/gm),
  ([, number, missionFlags]) => [Number(number), missionFlags.split(",")]));

const gamesys = readDatabase(join(campaign, "dark.gam"));
const gameClasses = classNames(readScripts(gamesys));
console.log(`Gamesys class names: ${gameClasses.length}`);
console.log("Name matches in native binaries are static leads. Mission-local script slot replacements are tracked in the DML.");

const visited = new Set();
const unresolved = new Map();
let missionCount = 0;
for (let mission = 1; missions.has(mission); mission = next.get(mission) ?? mission + 1) {
  if (visited.has(mission)) throw new Error(`Campaign progression cycle at mission ${mission}`);
  visited.add(mission);
  const missionFlags = missions.get(mission);
  if (missionFlags.includes("skip")) continue;

  const filename = `miss${mission}.mis`;
  const chunks = readDatabase(join(campaign, filename));
  const modules = readModules(chunks);
  const native = modules.map((name) => getNativeStrings(name.toLowerCase()));
  const { direct, reachable } = missionScriptRecords(chunks, gamesys);
  const classes = classNames([{ slots: [...direct, ...reachable] }]);
  const missing = classes.filter((name) => {
    const key = name.toLowerCase();
    return !sharedPorts.has(key) && !native.some(({ strings }) => strings.has(key));
  });
  for (const name of missing) {
    const key = name.toLowerCase();
    const entry = unresolved.get(key) ?? { name, count: 0 };
    entry.count++;
    unresolved.set(key, entry);
  }
  const installed = modules.filter((name) => files.has(`${name.toLowerCase()}.osm`));
  missionCount++;
  console.log(`\n${filename} (${direct.length} direct, ${classes.length} including reached donors)`);
  console.log(`  Requested modules: ${modules.join(", ")}`);
  console.log(`  Imported OSM files: ${installed.join(", ")}`);
  console.log(`  Same-name native files: ${native.map(({ file }) => file).filter(Boolean).join(", ")}`);
  const nearMatches = native.filter(({ file, nearMatch }) => !file && nearMatch).map(({ nearMatch }) => nearMatch);
  if (nearMatches.length) console.log(`  Padded filename alternatives: ${nearMatches.join(", ")}`);
  console.log(`  Same-name Squirrel ports: ${classes.filter((name) => sharedPorts.has(name.toLowerCase())).join(", ")}`);
  console.log(`  Original class names without a same-name match: ${missing.join(", ")}`);
  if (missionFlags.includes("end")) break;
}
console.log(`\n${missionCount} missions scanned and ${unresolved.size} distinct original class names without a same-name match.`);
const common = [...unresolved.values()].filter(({ count }) => count > 1).sort((a, b) => b.count - a.count);
console.log(`Shared audit leads: ${common.map(({ name, count }) => `${name} (${count})`).join(", ")}`);
