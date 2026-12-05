import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { basename } from "node:path";

function cstring(bytes, offset) {
  return bytes.toString("latin1", offset, bytes.indexOf(0, offset));
}

function originalDescriptors(bytes, sections, imageBase) {
  // The stock x86 compiler emits calls with a factory, parent name, class
  // name and writable descriptor address. Record matches as static evidence.
  const executable = sections.filter(({ flags }) => flags & 0x20000000);
  const writable = sections.filter(({ flags }) => flags & 0x80000000);
  const contains = (address, entries) => entries.some(({ rva, virtualSize }) =>
    address >= imageBase + rva && address < imageBase + rva + virtualSize);
  const stringAt = (address) => {
    const offset = address - imageBase;
    const section = sections.find(({ rva, size, flags }) =>
      !(flags & 0x20000000) && offset >= rva && offset < rva + size);
    if (!section) return "";
    const start = section.offset + offset - section.rva;
    const end = bytes.indexOf(0, start);
    if (end < start || end > start + 63) return "";
    return cstring(bytes, start);
  };
  const classes = new Map();
  for (const { offset, size } of executable) {
    for (let at = offset; at + 25 <= offset + size; at++) {
      if (bytes[at] !== 0x68 || bytes[at + 5] !== 0x68 || bytes[at + 10] !== 0x68 ||
          bytes[at + 15] !== 0xb9 || bytes[at + 20] !== 0xe8) continue;
      if (!contains(bytes.readUInt32LE(at + 1), executable) ||
          !contains(bytes.readUInt32LE(at + 16), writable)) continue;
      const parent = stringAt(bytes.readUInt32LE(at + 6));
      const name = stringAt(bytes.readUInt32LE(at + 11));
      if (/^\w+$/.test(parent) && /^[a-z][a-z0-9_]*$/i.test(name)) {
        classes.set(name, { name, parent });
      }
    }
  }
  return [...classes.values()].sort((a, b) => a.name.localeCompare(b.name, "en"));
}

export function inspectScriptModule(path, original = false) {
  const bytes = readFileSync(path);
  const file = basename(path);
  const id = file.replace(/(?:\.osm|-windows-[\w]+\.dll)$/i, "").toLowerCase();
  const header = bytes.readUInt32LE(0x3c);
  if (bytes.readUInt16LE(0) !== 0x5a4d || bytes.readUInt32LE(header) !== 0x4550) {
    throw new Error(`Invalid PE module: ${path}`);
  }
  const machine = bytes.readUInt16LE(header + 4);
  const optional = header + 24;
  const sectionTable = optional + bytes.readUInt16LE(header + 20);
  const sections = Array.from({ length: bytes.readUInt16LE(header + 6) }, (_, index) => {
    const at = sectionTable + index * 40;
    return {
      virtualSize: bytes.readUInt32LE(at + 8),
      rva: bytes.readUInt32LE(at + 12),
      size: bytes.readUInt32LE(at + 16),
      offset: bytes.readUInt32LE(at + 20),
      flags: bytes.readUInt32LE(at + 36),
    };
  });
  const fromRva = (address) => {
    const section = sections.find(({ rva, size }) => address >= rva && address < rva + size);
    if (!section) throw new Error(`Unmapped PE address ${address} in ${file}`);
    return section.offset + address - section.rva;
  };
  const x86 = bytes.readUInt16LE(optional) === 0x10b;
  const exportAddress = bytes.readUInt32LE(optional + (x86 ? 96 : 112));
  const exports = [];
  if (exportAddress) {
    const entry = fromRva(exportAddress);
    const count = bytes.readUInt32LE(entry + 24);
    const names = count ? fromRva(bytes.readUInt32LE(entry + 32)) : 0;
    for (let index = 0; index < count; index++) {
      exports.push(cstring(bytes, fromRva(bytes.readUInt32LE(names + index * 4))));
    }
  }
  const signatures = new Set();
  for (const [, name] of bytes.toString("latin1").matchAll(/(?:^|\0)([a-z_][a-z_0-9]{1,62})(?=\0)/gi)) {
    signatures.add(name.toLowerCase());
  }
  const descriptors = original && x86
    ? originalDescriptors(bytes, sections, bytes.readUInt32LE(optional + 28))
    : [];
  const info = {
    id, file, bytes: bytes.length, sha256: createHash("sha256").update(bytes).digest("hex"),
    machine: `0x${machine.toString(16).padStart(4, "0")}`,
    peTimestamp: bytes.readUInt32LE(header + 8), exports, descriptors,
  };
  return { info, signatures };
}
