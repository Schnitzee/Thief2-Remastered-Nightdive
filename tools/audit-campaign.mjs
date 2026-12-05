import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readModules, readScripts } from "./dark-db.mjs";

const [campaign, remaster] = process.argv.slice(2);
if (!campaign || !remaster) {
  throw new Error("Usage: node tools/audit-campaign.mjs <Thief2 campaign path> <remaster path>");
}

const baseNames = new Set(readdirSync(remaster).map((name) => name.toLowerCase()));
const nativeModules = new Map();

function getNativeStrings(module) {
  if (!nativeModules.has(module)) {
    const names = [
      `${module}-windows-x86_64.dll`,
      `${module.replace(/^miss(\d)$/, "miss0$1")}-windows-x86_64.dll`,
    ];
    const file = names.find((name) => baseNames.has(name));
    const strings = new Set();
    if (file) {
      const binary = readFileSync(join(remaster, file)).toString("latin1");
      for (const match of binary.matchAll(/(?:^|\0)([a-zA-Z_][a-zA-Z_0-9]{2,31})(?=\0)/g)) {
        strings.add(match[1].toLowerCase());
      }
    }
    nativeModules.set(module, { file, strings });
  }
  return nativeModules.get(module);
}

function classNames(chunks) {
  const names = readScripts(chunks).flatMap(({ slots }) => slots);
  return [...new Set(names.filter((name) => name.trim()))].sort();
}

const files = new Set(readdirSync(campaign).map((name) => name.toLowerCase()));
const flags = readFileSync(join(campaign, "strings", "MISSFLAG.STR"), "utf8");
const next = new Map(Array.from(flags.matchAll(/^miss_(\d+)_next:\s*"(\d+)"/gm),
  ([, from, to]) => [Number(from), Number(to)]));
const missions = new Map(Array.from(flags.matchAll(/^miss_(\d+):\s*"([^"]*)"/gm),
  ([, number, missionFlags]) => [Number(number), missionFlags.split(",")]));

const gameClasses = classNames(readDatabase(join(campaign, "dark.gam")));
console.log(`Gamesys class names: ${gameClasses.length}`);
console.log("Name matches in native binaries are static leads. They do not prove class registration or behavior.");

const visited = new Set();
for (let mission = 1; missions.has(mission); mission = next.get(mission) ?? mission + 1) {
  if (visited.has(mission)) throw new Error(`Campaign progression cycle at mission ${mission}`);
  visited.add(mission);
  const missionFlags = missions.get(mission);
  if (missionFlags.includes("skip")) continue;

  const filename = `miss${mission}.mis`;
  const chunks = readDatabase(join(campaign, filename));
  const modules = readModules(chunks);
  const native = modules.map((name) => getNativeStrings(name.toLowerCase()));
  const classes = classNames(chunks);
  const missing = classes.filter((name) => !native.some(({ strings }) => strings.has(name.toLowerCase())));
  const installed = modules.filter((name) => files.has(`${name.toLowerCase()}.osm`));
  console.log(`\n${filename} (${classes.length} direct class names)`);
  console.log(`  Requested modules: ${modules.join(", ")}`);
  console.log(`  Imported OSM files: ${installed.join(", ")}`);
  console.log(`  Candidate native modules: ${native.map(({ file }) => file).filter(Boolean).join(", ")}`);
  console.log(`  Direct class names absent from candidate native binaries: ${missing.join(", ")}`);
  if (missionFlags.includes("end")) break;
}
