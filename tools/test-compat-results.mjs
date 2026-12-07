import { readFileSync } from "node:fs";
import { join } from "node:path";
import { readDatabase, readNames, readQuest } from "./dark-db.mjs";

const [manifestPath, tracePath, campaign, candidate = null, receipt = null, selectedId] = process.argv.slice(2);
if (!manifestPath || !tracePath || !campaign) {
  throw new Error("Usage: node tools/test-compat-results.mjs <scenarios.json> <darkscript.log> <campaign> [candidate SHA] [receipt] [scenario ID]");
}

const scenarios = JSON.parse(readFileSync(manifestPath, "utf8"))
  .filter(({ id }) => !selectedId || id === selectedId);
if (!scenarios.length) throw new Error("No matching scenarios");

const trace = readFileSync(tracePath, "utf8").split(/\r?\n/);
const scriptError = trace.find(line => /AN ERROR HAS OCCURRED|CALLSTACK|SQUIRREL>.*(?:compile error|failed to compile)/i.test(line));

function readTime(line) {
  const match = /^\d{2}:\d{2}:\d{2}\s+(\d+\.\d+)\s+/.exec(line);
  return match ? Math.round(Number(match[1]) * 1000) : null;
}

function checkFingerprint({ mission, fingerprint }) {
  if (!/^miss\d+\.mis$/i.test(mission)) throw new Error("Invalid scenario mission " + mission);
  const database = readDatabase(join(campaign, mission));
  const names = readNames(database);
  const quest = new Map([...readQuest(database)].map(([name, value]) => [name.toLowerCase(), value]));
  for (const [object, name] of Object.entries(fingerprint.names)) {
    if (names.get(Number(object)) !== name) throw new Error("Unexpected object " + object);
  }
  for (const [variable, value] of Object.entries(fingerprint.quest)) {
    if (quest.get(variable.toLowerCase()) !== value) throw new Error("Unexpected quest variable " + variable);
  }
}

function evaluate(scenario) {
  const { id, mission, difficulty, level, bypasses, timeoutSeconds, steps } = scenario;
  if (!steps.length || new Set(steps.map(({ name }) => name)).size !== steps.length) {
    throw new Error("Missing or duplicate steps in " + id);
  }
  const result = { id, mission, difficulty, level, candidate, receipt, bypasses, trace: tracePath, evidence: [] };
  try {
    checkFingerprint(scenario);
  } catch (error) {
    return { ...result, status: "FAIL", reason: error.message };
  }
  if (scriptError) return { ...result, status: "FAIL", reason: scriptError };

  let offset = 0;
  for (const step of steps) {
    const line = trace.findIndex((message, index) => index >= offset && message.includes(step.contains));
    if (line === -1) {
      return {
        ...result, status: offset ? "FAIL" : "INCONCLUSIVE",
        reason: "Missing ordered observation " + step.name, expected: step.contains,
      };
    }
    const previous = result.evidence.at(-1);
    const currentTime = readTime(trace[line]);
    const previousTime = previous ? readTime(previous.actual) : null;
    const elapsed = currentTime === null || previousTime === null ? null : currentTime - previousTime;
    if (step.minSeconds !== undefined || step.maxSeconds !== undefined) {
      if (elapsed === null) return { ...result, status: "INCONCLUSIVE", reason: "Missing interval for " + step.name };
      if (elapsed < (step.minSeconds ?? 0) * 1000 || elapsed > (step.maxSeconds ?? Infinity) * 1000) {
        return { ...result, status: "FAIL", reason: "Unexpected interval for " + step.name,
          durationMs: elapsed, line: line + 1, actual: trace[line] };
      }
    }
    result.evidence.push({ step: step.name, expected: step.contains, line: line + 1, actual: trace[line] });
    offset = line + 1;
  }

  const start = readTime(result.evidence[0].actual);
  const end = readTime(result.evidence.at(-1).actual);
  result.durationMs = start !== null && end !== null ? end - start : null;
  if (result.durationMs === null) return { ...result, status: "INCONCLUSIVE", reason: "Missing engine timestamps" };
  if (result.durationMs < 0 || result.durationMs > timeoutSeconds * 1000) {
    return { ...result, status: "FAIL", reason: "Observations fell outside the scenario time limit" };
  }
  return { ...result, status: "PASS" };
}

const results = scenarios.map(evaluate);
console.log(JSON.stringify(results, null, 2));
if (results.some(({ status }) => status !== "PASS")) process.exitCode = 1;
