import { readFileSync } from "node:fs";
import { pathToFileURL } from "node:url";

const headerSize = 24;

function cstring(bytes) {
  const end = bytes.indexOf(0);
  return bytes.toString("latin1", 0, end === -1 ? bytes.length : end);
}

export function readDatabase(path) {
  const bytes = readFileSync(path);
  if (bytes.length < 272 || bytes.readUInt32BE(268) !== 0xdeadbeef) {
    throw new Error(`Invalid Dark database header in ${path}`);
  }

  const directory = bytes.readUInt32LE(0);
  if (directory < 272 || directory > bytes.length - 4) {
    throw new Error(`Invalid chunk directory offset in ${path}`);
  }
  const count = bytes.readUInt32LE(directory);
  if (count > Math.floor((bytes.length - directory - 4) / 20)) {
    throw new Error(`Truncated chunk directory in ${path}`);
  }

  const chunks = new Map();
  for (let index = 0; index < count; index++) {
    const entry = directory + 4 + index * 20;
    const tag = cstring(bytes.subarray(entry, entry + 12));
    const offset = bytes.readUInt32LE(entry + 12);
    const size = bytes.readUInt32LE(entry + 16);
    const start = offset + headerSize;
    if (!tag || chunks.has(tag) || offset < 272 || start + size > directory ||
        cstring(bytes.subarray(offset, offset + 12)) !== tag) {
      throw new Error(`Invalid chunk ${JSON.stringify(tag)} in ${path}`);
    }
    chunks.set(tag, bytes.subarray(start, start + size));
  }
  return chunks;
}

export function* readProperties(bytes = Buffer.alloc(0)) {
  for (let offset = 0; offset < bytes.length;) {
    if (offset + 8 > bytes.length) throw new Error("Truncated property header");
    const id = bytes.readInt32LE(offset);
    const size = bytes.readUInt32LE(offset + 4);
    const end = offset + 8 + size;
    if (end > bytes.length) throw new Error(`Truncated property on object ${id}`);
    yield [id, bytes.subarray(offset + 8, end)];
    offset = end;
  }
}

export function readNames(chunks) {
  return new Map(Array.from(readProperties(chunks.get("P$SymName")), ([id, value]) => {
    if (value.length < 4 || value.readUInt32LE(0) !== value.length - 4) {
      throw new Error(`Invalid name size for object ${id}`);
    }
    return [id, cstring(value.subarray(4))];
  }));
}

export function readScripts(chunks) {
  return Array.from(readProperties(chunks.get("P$Scripts")), ([id, value]) => {
    if (value.length !== 132) throw new Error(`Unexpected Scripts size for object ${id}`);
    const slots = Array.from({ length: 4 }, (_, index) => {
      return cstring(value.subarray(index * 32, (index + 1) * 32));
    });
    return { id, slots, stopInheritance: value.readUInt32LE(128) !== 0 };
  });
}

export function scriptAssignments(record, chain = [record.id]) {
  return record.slots.flatMap((name, slot) => name.trim()
    ? [{ name, donor: record.id, slot, chain, stopInheritance: record.stopInheritance }]
    : []);
}

export function readScriptHierarchy(database, gamesys = new Map()) {
  const records = new Map([...readScripts(gamesys), ...readScripts(database)].map((record) => [record.id, record]));
  const parents = new Map();
  for (const { source, destination } of [...readLinks(gamesys, "MetaProp"), ...readLinks(database, "MetaProp")]) {
    if (!parents.has(source)) parents.set(source, []);
    parents.get(source).push(destination);
  }

  function trace(id) {
    const visited = new Set();
    const slots = [];
    function visit(donor, chain) {
      if (visited.has(donor)) return;
      visited.add(donor);
      const record = records.get(donor);
      if (record) slots.push(...scriptAssignments(record, chain));
      if (!record?.stopInheritance) {
        for (const parent of parents.get(donor) ?? []) visit(parent, [...chain, parent]);
      }
    }
    visit(id, [id]);
    return slots;
  }

  return { records, parents, trace };
}

export function readModules(chunks) {
  const bytes = chunks.get("ScrModules") ?? Buffer.alloc(0);
  if (bytes.length % 128 !== 0) throw new Error("Invalid script module list");
  const modules = [];
  for (let offset = 0; offset < bytes.length; offset += 128) {
    modules.push(cstring(bytes.subarray(offset, offset + 128)));
  }
  return modules.filter(Boolean);
}

export function readQuest(chunks) {
  const bytes = chunks.get("QUEST_DB") ?? Buffer.alloc(0);
  const values = new Map();
  for (let offset = 0; offset < bytes.length;) {
    if (offset + 4 > bytes.length) throw new Error("Truncated quest variable length");
    const length = bytes.readUInt32LE(offset);
    const end = offset + 4 + length;
    if (!length || end + 4 > bytes.length || bytes[end - 1] !== 0) {
      throw new Error("Truncated quest variable");
    }
    const name = cstring(bytes.subarray(offset + 4, end));
    values.set(name, bytes.readInt32LE(end));
    offset = end + 4;
  }
  return values;
}

export function readLinks(chunks, tag) {
  const links = chunks.get(`L$${tag.slice(0, 9)}`) ?? Buffer.alloc(0);
  const records = chunks.get(`LD$${tag.slice(0, 8)}`) ?? Buffer.alloc(4);
  if (links.length % 14 !== 0 || records.length < 4) {
    throw new Error(`Invalid link chunk for ${tag}`);
  }
  const dataSize = records.readUInt32LE(0);
  if ((records.length - 4) % (dataSize + 4) !== 0) {
    throw new Error(`Invalid link data chunk for ${tag}`);
  }
  const dataById = new Map();
  for (let offset = 4; offset < records.length; offset += dataSize + 4) {
    dataById.set(records.readUInt32LE(offset), records.subarray(offset + 4, offset + 4 + dataSize));
  }
  const result = [];
  for (let offset = 0; offset < links.length; offset += 14) {
    const id = links.readUInt32LE(offset);
    const source = links.readInt32LE(offset + 4);
    const destination = links.readInt32LE(offset + 8);
    result.push({ id, source, destination, data: dataById.get(id) });
  }
  return result;
}

function main([path, ...objects]) {
  if (!path) throw new Error("Usage: node tools/dark-db.mjs <mission.mis|gamesys.gam|save.sav> [--quest] [object ID or name ...]");
  const chunks = readDatabase(path);
  if (objects[0] === "--quest") {
    for (const [name, value] of readQuest(chunks)) console.log(`${name} = ${value}`);
    objects.shift();
    if (!objects.length) return;
  }
  const names = readNames(chunks);
  const scripts = readScripts(chunks);
  if (objects.length === 0) {
    const classes = [...new Set(scripts.flatMap(({ slots }) => slots).filter(Boolean))].sort();
    console.log(classes.join("\n"));
    return;
  }

  const labels = new Map([...names].map(([id, name]) => [name.toLowerCase(), id]));
  const ids = new Set(objects.map((object) => {
    const id = /^-?\d+$/.test(object) ? Number(object) : labels.get(object.toLowerCase());
    if (id === undefined) throw new Error(`Object ${JSON.stringify(object)} was not found`);
    return id;
  }));
  const label = (id) => names.has(id) ? `${id} ${names.get(id)}` : String(id);
  const positions = new Map(readProperties(chunks.get("P$Position")));
  for (const id of ids) {
    console.log(label(id));
    const position = positions.get(id);
    if (position?.length >= 12) {
      const coordinates = [0, 4, 8].map((offset) => position.readFloatLE(offset).toFixed(2));
      console.log(`  Position ${coordinates.join(", ")}`);
    }
    const entry = scripts.find((script) => script.id === id);
    if (entry) console.log(`  Scripts ${JSON.stringify(entry.slots)}; stop inheritance ${entry.stopInheritance}`);
    for (const relation of ["MetaProp", "ScriptParams", "ControlDevice", "AIWatchObj", "AIConversationActor", "Route", "AIPatrol", "AIDoor", "Contains"]) {
      for (const link of readLinks(chunks, relation)) {
        if (link.source !== id && link.destination !== id) continue;
        const data = relation === "ScriptParams" && link.data ? ` (${cstring(link.data)})` : "";
        console.log(`  ${relation} ${label(link.source)} -> ${label(link.destination)}${data}`);
      }
    }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main(process.argv.slice(2));
}
