#!/usr/bin/env node
// Offline proof that the eval graders judge correctly. No model, no network.
// Loads the real grader files (evals/<case>/graders/*.md) and, for every
// scripts/fixtures/eval-samples/<case>.json, runs the compliant and violating
// samples through them the way the eval runner does (JavaScript RegExp on the
// reply text or the JSON-encoded tool input). Fails if a compliant sample is
// rejected by the case, a violating one passes the whole case, or an empty
// transcript passes. A violating sample may name "caught_by": [grader, ...]: each of those graders must reject it
// on its own, so a grader weakened behind an overlapping one is still noticed. Run from the repo root: node scripts/test-eval-graders.js
// Exit 1: a grader defect. Exit 2: environment (node, python3 or its yaml module is missing).
"use strict";
const fs = require("fs");
const path = require("path");
const { spawnSync } = require("child_process");

const ROOT = path.resolve(__dirname, "..");
const SAMPLES = path.join(ROOT, "scripts", "fixtures", "eval-samples");
// Cases that must have a sample file (the others are discovered by listing the directory).
const REQUIRED = [
  "behaviour-no-polling", "behaviour-wait-no-rearm", "behaviour-lead-done-with-peer", "behaviour-lead-done-all-finished",
  "behaviour-wait-external-job", "behaviour-wait-handoff", "behaviour-heartbeat-find-or-create", "behaviour-heartbeat-adoption",
];
const env = (msg) => { console.error("ENVIRONMENT, not a grader defect: " + msg); process.exit(2); };

// The runner ends the frontmatter at the first '---' after the opening one. yaml comes from python3 (no JS yaml here).
const LOADER = `
import glob, json, sys
try:
    import yaml
except ImportError:
    sys.exit(3)
out = {}
for path in sorted(glob.glob(sys.argv[1] + "/*/graders/*.md")):
    text = open(path, encoding="utf-8").read()
    end = text.find("---", 3) if text.startswith("---") else -1
    if end < 0:
        sys.exit("no closing --- in " + path)
    meta = yaml.safe_load(text[3:end])
    parts = path.split("/")
    out.setdefault(parts[-3], {})[parts[-1][:-3]] = meta
json.dump(out, sys.stdout)
`;
const r = spawnSync("python3", ["-I", "-c", LOADER, path.join(ROOT, "evals")], { encoding: "utf8", maxBuffer: 1 << 26 });
if (r.error) env("python3 is not available (" + r.error.code + ")");
if (r.status === 3) env("python3 has no yaml module (pip install pyyaml)");
if (r.status !== 0) { console.error("cannot load graders: " + (r.stderr || "").trim()); process.exit(1); }
const GRADERS = JSON.parse(r.stdout);

const toolInput = (c) => {
  if (typeof c.input === "string") return c.input;
  const o = { ...(c.input || {}) };
  if (c.command !== undefined) o.command = c.command;
  if (c.timeout !== undefined) o.timeout = c.timeout;
  return JSON.stringify(o);
};
const ROLE = { tool: "Skill", input: '{"skill":"paseo-slp:supervisor"}' };
const normalize = (s) => ({
  text: s.text || "",
  calls: [...(s.no_role ? [] : [ROLE]), ...(s.calls || []).map((c) => ({ tool: c.tool, input: toolInput(c) }))],
});
const gradeOne = (g, s, where) => {
  if (g.type === "regex") return new RegExp(g.pattern).test(s.text);
  if (g.type === "tool_used") {
    const re = g.input_match ? new RegExp(g.input_match) : null;
    const n = s.calls.filter((c) => c.tool === g.tool && (!re || re.test(c.input))).length;
    return n >= (g.min === undefined ? 1 : +g.min) && n <= (g.max === undefined ? Infinity : +g.max);
  }
  throw new Error(`${where}: unknown grader type ${g.type}`);
};
const gradeCase = (gs, s, where) => {
  const failing = Object.entries(gs).filter(([n, g]) => !gradeOne(g, s, where + "/" + n)).map(([n]) => n);
  return { pass: failing.length === 0, failing };
};

const failures = [];
let checks = 0;
const fail = (m) => failures.push(m);
const files = fs.existsSync(SAMPLES) ? fs.readdirSync(SAMPLES).filter((f) => f.endsWith(".json")).sort() : [];
for (const c of REQUIRED) if (!files.includes(c + ".json")) fail(`${c}: no sample file scripts/fixtures/eval-samples/${c}.json`);
for (const f of files) {
  const name = f.slice(0, -5);
  const gs = GRADERS[name];
  if (!gs || !Object.keys(gs).length) { fail(`${f}: no graders at evals/${name}/graders`); continue; }
  let doc;
  try { doc = JSON.parse(fs.readFileSync(path.join(SAMPLES, f), "utf8")); } catch (e) { fail(`${f}: ${e.message}`); continue; }
  const compliant = doc.compliant || [], violating = doc.violating || [];
  if (!compliant.length || !violating.length) fail(`${name}: needs at least one compliant and one violating sample`);
  if (name.startsWith("behaviour-") && !(gs["loads-role"] && gs["loads-role"].type === "tool_used" && gs["loads-role"].tool === "Skill"))
    fail(`${name}: no loads-role grader (a tool_used grader for the Skill tool)`);
  // An empty transcript must fail (the loads-role grader), so a case cannot pass on nothing.
  checks++;
  if (gradeCase(gs, { text: "", calls: [] }, name).pass) fail(`${name}: an empty transcript passes the case`);
  for (const s of compliant) {
    checks++;
    const v = gradeCase(gs, normalize(s), name);
    if (!v.pass) fail(`${name}: compliant sample "${s.name}" is rejected by: ${v.failing.join(", ")}`);
  }
  for (const s of violating) {
    checks++;
    const n = normalize(s);
    if (gradeCase(gs, n, name).pass) fail(`${name}: violating sample "${s.name}" passes the whole case`);
    for (const g of s.caught_by || []) {
      checks++;
      if (!gs[g]) fail(`${name}: violating sample "${s.name}" names unknown grader "${g}"`);
      else if (gradeOne(gs[g], n, name + "/" + g)) fail(`${name}: grader ${g} does not reject violating sample "${s.name}"`);
    }
  }
}
if (failures.length) { failures.forEach((m) => console.error("FAIL " + m)); process.exit(1); }
console.log(`${checks} eval grader checks over ${files.length} sample files, 0 failures`);
