import { readdirSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readNames, readScriptHierarchy } from "./dark-db.mjs";

const root = process.argv[2];
if (!root) throw new Error("Usage: node tools/audit-lights.mjs <Thief II installation>");

const gamesys = readDatabase(join(root, "dark.gam"));
const namedIds = new Map([...readNames(gamesys)].map(([id, name]) => [name, id]));
const water = namedIds.get("WaterStim");
if (!water) throw new Error("The original gamesys is missing WaterStim");

function waterReceivers(database) {
  // Receptron payloads have their own layout. Only the fixed relation records
  // are needed to discover which donors and objects receive this stimulus.
  const links = database.get("L$Receptron") ?? Buffer.alloc(0);
  if (links.length % 14 !== 0) throw new Error("Invalid Receptron link records");
  const receivers = new Set();
  for (let offset = 0; offset < links.length; offset += 14) {
    if (links.readInt32LE(offset + 8) === water) receivers.add(links.readInt32LE(offset + 4));
  }
  return receivers;
}

const stockWater = waterReceivers(gamesys);
const summary = {};
const missions = readdirSync(root).filter((name) => /^miss\d+\.mis$/i.test(name))
  .sort((a, b) => a.localeCompare(b, "en", { numeric: true }));
if (!missions.length) throw new Error("No original mission databases found");
for (const mission of missions) {
  const database = readDatabase(join(root, mission));
  const { parents, trace } = readScriptHierarchy(database, gamesys);
  const missionWater = waterReceivers(database);
  const rows = { gas: 0, extinguishable: 0, otherWaterLight: 0, electric: 0, gasEmitter: 0 };
  for (const id of parents.keys()) {
    if (id <= 0) continue;
    const chain = new Set([id]);
    for (const donor of chain) for (const parent of parents.get(donor) ?? []) chain.add(parent);
    const inherits = (name) => chain.has(namedIds.get(name));
    const scripts = trace(id).map(({ name }) => name);
    const takesWater = [...chain].some((donor) => stockWater.has(donor) || missionWater.has(donor));
    if (scripts.includes("GasLight") && takesWater) rows.gas++;
    else if (scripts.includes("Extinguishable") && takesWater) rows.extinguishable++;
    else if ((inherits("Lights") || inherits("Flame")) && takesWater) rows.otherWaterLight++;
    if (inherits("Electrics") || inherits("ElectricLampBasic")) rows.electric++;
    if (inherits("GasFlame")) rows.gasEmitter++;
  }
  summary[mission] = rows;
}

console.table(summary);
const totals = Object.fromEntries(Object.keys(Object.values(summary)[0]).map((name) =>
  [name, Object.values(summary).reduce((total, mission) => total + mission[name], 0)]));
console.log(totals);
