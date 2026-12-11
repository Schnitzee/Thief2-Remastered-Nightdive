import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import {
  readDatabase, readLinks, readModules, readNames, readProperties, readQuest,
  readScripts, readScriptHierarchy, scriptAssignments,
} from "./dark-db.mjs";
import { inspectScriptModule } from "./script-modules.mjs";

const sourceDir = fileURLToPath(new URL("../campaign/", import.meta.url));
const dispositions = JSON.parse(readFileSync(new URL("./script-dispositions.json", import.meta.url), "utf8"));
const compareText = (a, b) => a.localeCompare(b, "en");
const ordered = (map) => [...map.values()].sort((a, b) => compareText(a.name, b.name));
const usage = "Usage: node tools/audit-campaign.mjs <Thief2 campaign path> <remaster path> [--original <Thief II path>] [--json]";

function readOptions([campaign, remaster, ...options]) {
  if (!campaign || !remaster) throw new Error(usage);
  const args = { campaign, remaster, original: null, json: false };
  while (options.length) {
    const option = options.shift();
    if (option === "--json") args.json = true;
    else if (option === "--original" && options.length) args.original = options.shift();
    else throw new Error(usage);
  }
  return args;
}

function append(map, key, item) {
  if (!map.has(key)) map.set(key, []);
  map.get(key).push(item);
}

function registrations() {
  const scripts = join(sourceDir, "sq_scripts");
  const classes = new Map();
  for (const file of readdirSync(scripts).filter((name) => name.endsWith(".nut")).sort(compareText)) {
    const source = readFileSync(join(scripts, file), "utf8");
    for (const [, name, parent] of source.matchAll(/^\s*class\s+(\w+)\s+extends\s+(\w+)/gm)) {
      if (classes.has(name.toLowerCase())) throw new Error("Duplicate Squirrel class " + name);
      classes.set(name.toLowerCase(), { name, parent, file });
    }
  }
  return classes;
}

function missionOrder(campaign) {
  const flags = readFileSync(join(campaign, "strings", "MISSFLAG.STR"), "utf8");
  const next = new Map(Array.from(flags.matchAll(/^miss_(\d+)_next:\s*"(\d+)"/gm),
    ([, from, to]) => [Number(from), Number(to)]));
  const missions = new Map(Array.from(flags.matchAll(/^miss_(\d+):\s*"([^"]*)"/gm),
    ([, number, missionFlags]) => [Number(number), missionFlags.split(",").map((flag) => flag.trim())]));
  const order = [];
  const visited = new Set();
  for (let mission = 1; missions.has(mission); mission = next.get(mission) ?? mission + 1) {
    if (visited.has(mission)) throw new Error("Campaign progression cycle at mission " + mission);
    visited.add(mission);
    const missionFlags = missions.get(mission);
    if (!missionFlags.includes("skip")) order.push({ mission, flags: missionFlags });
    if (missionFlags.includes("end")) break;
  }
  return order;
}

function missionObjects(mission, gamesys) {
  const names = new Map([...readNames(gamesys), ...readNames(mission)]);
  const direct = readScripts(mission);
  const { records, parents, trace } = readScriptHierarchy(mission, gamesys);
  const connections = new Map();
  for (const relation of ["ControlDevice", "ScriptParams", "Route", "AIPatrol", "AIConversationActor", "AIWatchObj", "Contains"]) {
    for (const { source, destination } of readLinks(mission, relation)) {
      append(connections, source, { relation, to: destination });
      if (destination !== source) append(connections, destination, { relation, from: source });
    }
  }
  const difficulty = new Map();
  for (const tag of [...mission.keys()].filter((tag) => tag.startsWith("P$Diff")).sort(compareText)) {
    for (const [id, value] of readProperties(mission.get(tag))) {
      if (value.length === 4) append(difficulty, id, { property: tag.slice(2), value: value.readInt32LE() });
    }
  }
  const ids = [...new Set([...parents.keys(), ...records.keys()])].filter((id) => id > 0).sort((a, b) => a - b);
  const objects = [];
  for (const id of ids) {
    const slots = trace(id);
    if (!slots.length && !records.has(id)) continue;
    objects.push({
      id, name: names.get(id) ?? null, donors: parents.get(id) ?? [],
      stopInheritance: records.get(id)?.stopInheritance ?? false, slots,
      ...(connections.has(id) && { links: connections.get(id) }),
      ...(difficulty.has(id) && { difficulty: difficulty.get(id) }),
    });
  }
  return { names, direct, objects };
}

function patchSlots(files, mission, names, objects) {
  const result = [];
  const byId = new Map(objects.map((object) => [object.id, object]));
  const byName = new Map([...names].map(([id, name]) => [name.toLowerCase(), id]));
  for (const file of files) {
    const source = readFileSync(join(sourceDir, file), "utf8");
    const fingerprint = source.match(/FINGERPRINT\s*\{([^}]*)\}/i)?.[1].trim() ?? null;
    for (const [, target, body] of source.matchAll(/^\s*\+?ObjProp\s+("(?:[^"]+)"|-?\d+)\s+"Scripts"\s*\{([^}]*)\}/gmi)) {
      const id = target.startsWith('"') ? byName.get(target.slice(1, -1).toLowerCase()) : Number(target);
      for (const [, index, replacement] of body.matchAll(/"Script ([0-3])"\s+"([^"]*)"/gi)) {
        const slot = Number(index);
        const assigned = byId.get(id)?.slots ?? [];
        const original = assigned.find((entry) => entry.donor === id && entry.slot === slot)?.name;
        const stopsInheritance = /"Don't Inherit"\s+TRUE/i.test(body);
        result.push({
          file, mission, fingerprint, target, id: id ?? null, slot,
          original: original ?? null, replacement: replacement || null,
          ...(stopsInheritance && {
            stopsInheritance, suppressed: assigned.filter((entry) => entry.donor !== id),
          }),
        });
      }
    }
  }
  return result;
}

function objectiveText(directory, goals) {
  const paths = [directory, join(directory, "english")];
  return paths.flatMap((folder, index) => {
    if (!existsSync(folder)) return [];
    const filename = readdirSync(folder).find((name) => name.toLowerCase() === "goals.str");
    if (!filename) return [];
    const content = readFileSync(join(folder, filename), "latin1");
    const entries = new Map([...content.matchAll(/^\s*(fiction|text)_(\d+)\s*:\s*"((?:\\[\s\S]|[^"\\])*)"/gim)]
      .map(([, kind, id, value]) => [`${kind.toLowerCase()}_${id}`, value.trim()]));
    const missing = goals.flatMap(({ id }) => ["fiction", "text"].map((kind) => `${kind}_${id}`))
      .filter((key) => !entries.get(key) || entries.get(key) === "$" + key);
    return [{ locale: index ? "english" : "neutral", entries: entries.size, missing }];
  });
}

function objectiveCircuits(database, objects, attachments, interfaceDirectory) {
  const goals = new Map();
  for (const [name, value] of readQuest(database)) {
    const match = /^goal_(.+)_(\d+)$/i.exec(name);
    if (!match) continue;
    const [, field, id] = match;
    if (!goals.has(id)) goals.set(id, {});
    goals.get(id)[field.toLowerCase()] = value;
  }

  const byId = new Map(objects.map((object) => [object.id, object]));
  const questScript = /^(TrigQVar|TrapSetQVar)$/i;
  const patches = new Map(attachments.filter(({ original, suppressed }) =>
    questScript.test(original ?? "") || suppressed?.some(({ name }) => questScript.test(name)))
    .map((entry) => [entry.id, entry]));
  const questDevices = [];
  for (const [id, bytes] of readProperties(database.get("P$TrapQVar"))) {
    const object = byId.get(id);
    if (!object || bytes.length < 5 || bytes.at(-1) !== 0 || bytes.readUInt32LE() !== bytes.length - 4) continue;
    const directive = bytes.toString("latin1", 4, bytes.length - 1);
    const match = /^.(-?\d+):(.+)$/.exec(directive);
    if (!match) continue;
    const original = object.slots.map(({ name }) => name).filter((name) => questScript.test(name));
    if (!original.length) continue;
    questDevices.push({
      id, name: object.name, directive, variable: match[2].toLowerCase(), original,
      replacement: patches.get(id)?.replacement ?? null,
      links: (object.links ?? []).filter(({ relation }) => relation === "ControlDevice"),
    });
  }

  const records = [...goals].sort(([a], [b]) => Number(a) - Number(b)).map(([id, fields]) => ({
      id: Number(id), fields,
      difficulties: ["Normal", "Hard", "Expert"].filter((_, difficulty) =>
        difficulty >= (fields.min_diff ?? 0) && difficulty <= (fields.max_diff ?? 2)),
    }));
  return {
    goals: records,
    missingInitialStates: records.filter(({ fields }) => fields.state === undefined).map(({ id }) => id),
    visibleAtStart: Object.fromEntries(["Normal", "Hard", "Expert"].map((difficulty) => [
      difficulty, records.filter((goal) => goal.fields.visible && goal.fields.state !== 2 &&
        goal.difficulties.includes(difficulty)).map(({ id }) => id),
    ])),
    text: objectiveText(interfaceDirectory, records),
    questDevices,
  };
}

function audit({ campaign, remaster, original }) {
  const ports = registrations();
  const campaignFiles = readdirSync(campaign).sort(compareText);
  const target = readdirSync(remaster).filter((name) => /-windows-\w+\.dll$/i.test(name))
    .sort(compareText).map((file) => inspectScriptModule(join(remaster, file)));
  const installed = original
    ? readdirSync(original).filter((name) => /\.osm$/i.test(name)).sort(compareText)
      .map((file) => inspectScriptModule(join(original, file), true))
    : [];
  const addonsPath = original && join(original, "OSM");
  const addons = addonsPath && existsSync(addonsPath)
    ? readdirSync(addonsPath).filter((name) => /\.osm$/i.test(name)).sort(compareText)
      .map((file) => inspectScriptModule(join(addonsPath, file)).info)
    : [];
  const gamesys = readDatabase(join(campaign, "dark.gam"));
  const gamesysScripts = readScripts(gamesys);
  const byClass = new Map();
  function entry(name) {
    const key = name.toLowerCase();
    if (!byClass.has(key)) byClass.set(key, { name, libraries: [], references: [], assignments: [] });
    return byClass.get(key);
  }
  for (const { info } of installed) {
    for (const { name, parent } of info.descriptors) entry(name).libraries.push({ module: info.id, parent });
  }
  for (const record of gamesysScripts) {
    for (const slot of scriptAssignments(record)) entry(slot.name).assignments.push({ database: "dark.gam", ...slot });
  }

  const patches = readdirSync(sourceDir).filter((name) => name.endsWith(".dml")).sort(compareText);
  const gamesysNames = readNames(gamesys);
  const initialObjects = gamesysScripts.map((record) => ({ id: record.id, slots: scriptAssignments(record) }));
  const attachments = patchSlots(patches.filter((name) => name === "gamesys.dml"), null, gamesysNames, initialObjects);
  const interfaceRoot = join(campaign, "intrface");
  const interfaceFolders = new Map((existsSync(interfaceRoot) ? readdirSync(interfaceRoot) : [])
    .map((name) => [name.toLowerCase(), name]));
  const missions = [];
  for (const { mission, flags } of missionOrder(campaign)) {
    const file = "miss" + mission + ".mis";
    const chunks = readDatabase(join(campaign, file));
    const modules = readModules(chunks).map((name) => name.toLowerCase());
    const { names, direct, objects } = missionObjects(chunks, gamesys);
    for (const record of direct) {
      for (const slot of scriptAssignments(record)) entry(slot.name).assignments.push({ database: file, ...slot });
    }
    const instances = new Map();
    for (const { id, slots } of objects) {
      for (const name of new Set(slots.map(({ name }) => name.toLowerCase()))) append(instances, name, id);
    }
    for (const [key, ids] of instances) byClass.get(key).references.push({ mission, objects: ids });
    const missionAttachments = patchSlots(patches.filter((name) => name === file + ".dml"), mission, names, objects);
    attachments.push(...missionAttachments);
    missions.push({
      mission, file, flags, modules, objects,
      objectives: objectiveCircuits(chunks, objects, missionAttachments,
        join(interfaceRoot, interfaceFolders.get(`miss${mission}`) ?? `miss${mission}`)),
      playerStarts: readLinks(chunks, "PlayerFactory").map(({ source, destination }) => ({
        id: source, archetype: destination, authoredScripts: objects.find(({ id }) => id === source)?.slots ?? [],
        patchedSlots: missionAttachments.filter(({ id }) => id === source),
      })),
      originalMarker: readQuest(chunks).get("T2origmis") ?? null,
      classes: [...instances.keys()].map((key) => byClass.get(key).name).sort(compareText),
      imported: modules.filter((id) => campaignFiles.some((name) => name.toLowerCase() === id + ".osm")),
      exactNativeModules: target.filter(({ info }) => modules.includes(info.id)).map(({ info }) => info.file),
      paddedNativeModules: target.filter(({ info }) => modules.some((id) =>
        /^miss\d$/.test(id) && info.id === id.replace("miss", "miss0"))).map(({ info }) => info.file),
    });
  }

  for (const [key, record] of byClass) {
    const declared = dispositions[record.name];
    const candidateModules = target.filter(({ signatures }) => signatures.has(key)).map(({ info }) => info);
    record.nativeCandidates = candidateModules.map(({ file, id }) => ({
      file, requestedBy: missions.filter(({ modules }) => modules.includes(id)).map(({ mission }) => mission),
    }));
    const exact = candidateModules.some(({ id }) => record.references.some(({ mission }) =>
      missions.find((value) => value.mission === mission).modules.includes(id)));
    const port = ports.get((declared?.replacement ?? record.name).toLowerCase());
    record.status = declared?.status ?? (port ? "port-implemented" : exact ? "native-candidate" : "uninvestigated");
    if (port) record.squirrel = port;
    if (declared) record.evidence = declared;
  }
  return {
    schemaVersion: 1,
    originalModules: installed.map(({ info }) => info),
    optionalModules: addons,
    remasterModules: target.map(({ info }) => info),
    squirrelDeclarations: ordered(ports),
    attachments,
    missions,
    classes: ordered(byClass),
  };
}

function printSummary(report) {
  const required = report.classes.filter((entry) => entry.references.length);
  const counts = new Map();
  for (const { status } of required) counts.set(status, (counts.get(status) ?? 0) + 1);
  const unresolved = required.filter(({ status }) => status === "uninvestigated" || status === "missing");
  unresolved.sort((a, b) => b.references.length - a.references.length ||
    b.references.reduce((sum, { objects }) => sum + objects.length, 0) -
    a.references.reduce((sum, { objects }) => sum + objects.length, 0) || compareText(a.name, b.name));
  console.log(report.missions.length + " missions, " + required.length + " statically referenced classes");
  console.log([...counts].sort(([a], [b]) => compareText(a, b)).map(([status, count]) => status + " " + count).join(", "));
  if (report.originalModules.length) {
    console.log("Original OSMs: " + report.originalModules.map(({ id, descriptors }) =>
      id + " (" + descriptors.length + " descriptors)").join(", "));
  }
  if (report.optionalModules.length)
    console.log("Separate OSM/ add-ons: " + report.optionalModules.map(({ file }) => file).join(", "));
  console.log("Descriptors, donor chains, candidate native names and Squirrel declarations are static evidence.");
  for (const { file, modules, classes, objects, exactNativeModules, paddedNativeModules } of report.missions) {
    console.log(file + " " + classes.length + " classes on " + objects.length + " objects; requests " + modules.join(", "));
    console.log("  Exact DLLs " + exactNativeModules.join(", ") + (paddedNativeModules.length
      ? "; padded name leads " + paddedNativeModules.join(", ") : ""));
  }
  console.log("Highest-reuse unresolved classes:");
  for (const { name, references } of unresolved.slice(0, 30)) {
    console.log("  " + name + " — " + references.length + " missions, " +
      references.reduce((sum, { objects }) => sum + objects.length, 0) + " object references");
  }
}

const args = readOptions(process.argv.slice(2));
const report = audit(args);
if (args.json) console.log(JSON.stringify(report));
else printSummary(report);
