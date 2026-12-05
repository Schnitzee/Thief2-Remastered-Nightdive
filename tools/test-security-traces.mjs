import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const [framedPath, bankSoulforgePath] = process.argv.slice(2);
if (!framedPath || !bankSoulforgePath) {
  throw new Error("Usage: node tools/test-security-traces.mjs <Framed Dark log> <Bank and Soulforge Dark log>");
}

function load(path) {
  const trace = readFileSync(path, "utf8");
  assert.doesNotMatch(trace, /AN ERROR HAS OCCURRED|CALLSTACK|SQUIRREL>.*(?:compile error|failed to compile)/i);
  return trace;
}

function ordered(trace, checks) {
  let offset = 0;
  for (const pattern of checks) {
    const match = pattern.exec(trace.slice(offset));
    assert.ok(match, "Missing or out-of-order trace event " + pattern);
    offset += match.index + match[0].length;
  }
}

const framed = load(framedPath);
ordered(framed, [
  /\[T2SecurityProbe\] trigger native camera alert=1586/,
  /CameraAlert 1586 TurnOn/,
  /\[T2SecurityProbe\] level=3 model=camnew3/,
]);
for (const turret of [1588, 1589]) {
  assert.match(framed, new RegExp("TurretAlert " + turret + " enabled by 1586 cap=3 mode=3"));
}

const later = load(bankSoulforgePath);
ordered(later, [
  /camera setup difficulty=0 omitted=6/,
  /work_kill_ difficulty=0 omitted=2/,
  /long_kill_ difficulty=0 omitted=3/,
  /\[T2SecurityProbe\] trigger native camera alert=935/,
  /CameraAlert 935 TurnOn/,
  /\[T2Compat miss7\] guard \d+ responding to (?:1390|1174|1176|219)/,
]);
const soulforgeStarted = later.indexOf("[T2SecurityProbe] sim camera=64");
assert.ok(soulforgeStarted >= 0, "Missing the Soulforge run");
const soulforge = later.slice(soulforgeStarted);
const prologue = [...soulforge.matchAll(/intercom (kar1601[A-D]) speakers=[1-9]\d*/g)].map((match) => match[1]);
assert.deepEqual(prologue, ["kar1601A", "kar1601B", "kar1601C", "kar1601D"]);
ordered(soulforge, [
  /CameraAlert 828 TurnOn/,
  /intercom kar1601A speakers=[1-9]\d*/,
  /intercom finished kar1601D/,
  /\[T2SecurityProbe\] trigger native camera alert=64/,
  /CameraAlert 64 TurnOn/,
  /intercom (kar1603[A-K]) speakers=[1-9]\d*/,
  /CameraAlert 64 TurnOff/,
  /\[T2SecurityProbe\] released level=0 model=camnew1/,
]);
assert.match(soulforge, /station 821 door=822 bots=2/);
assert.match(soulforge, /bot 1056 route=1062 started=true/);
assert.match(soulforge, /bot 1058 route=1061 started=true/);
const attack = soulforge.match(/intercom (kar1603[A-K]) speakers=[1-9]\d*/)[1];
assert.ok(soulforge.includes("intercom finished " + attack), "Missing attack schema completion");

console.log("Verified Framed turret wake, bank alarm dispatch, and Soulforge intercom and camera reset.");
