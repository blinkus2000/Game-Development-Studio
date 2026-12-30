// The one gate. Usage: node tools/check.mjs (works from any folder)
// GODOT must point to the Godot 4.7.2 console executable; studio.cmd sets it.
import { spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import path from "node:path";

const root = path.resolve(fileURLToPath(new URL("..", import.meta.url)));
const godot = process.env.GODOT;
if (!godot) {
  console.log("FAIL setup: GODOT is not set. Start Claude with studio.cmd, or set it to the Godot 4.7.2 console executable.");
  process.exit(1);
}
const BAD = /SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Nothing was run/i;

const steps = [
  // fatal: a wrong Godot must not import or run the project (it could rewrite files or that version's settings)
  { name: "godot version", args: ["--version"], need: /^4\.7\.2\./m, fatal: true },
  { name: "import", args: ["--import"] },
  { name: "compile", args: ["res://tools/compile_all.tscn"], need: /COMPILE_ALL DONE/ },
  { name: "tests", args: ["-s", "addons/gut/gut_cmdln.gd", "-gdir=res://tests", "-ginclude_subdirs", "-gexit"], need: /All tests passed/i },
  { name: "ui audit", args: ["--script", "res://tools/ui_audit.gd", "--", "res://scenes/ui"], need: /UI_AUDIT DONE .*problems=0/ },
];

let failed = false;
for (const { name, args, need, fatal } of steps) {
  // On a fresh copy the theme can load before its font is imported. One unjudged import first; the next one counts.
  if (name === "import" && !existsSync(path.join(root, ".godot", "imported"))) {
    spawnSync(godot, ["--headless", "--path", root, "--import"], {
      cwd: root, stdio: "ignore", timeout: 180_000, env: { ...process.env, GODOT_MCP_DISABLE_SERVER: "1" },
    });
  }
  const run = spawnSync(godot, ["--headless", "--path", root, ...args], {
    cwd: root,
    encoding: "utf8",
    timeout: 180_000,
    maxBuffer: 64 * 1024 * 1024,
    env: { ...process.env, GODOT_MCP_DISABLE_SERVER: "1" }, // keeps the MCP addon quiet during checks
  });
  const out = `${run.stdout ?? ""}${run.stderr ?? ""}`;
  const why = run.error ? run.error.message
    : run.status !== 0 ? `exit code ${run.status}`
    : BAD.test(out) ? "errors in the log despite exit code 0"
    : need && !need.test(out) ? "success line missing"
    : "";
  console.log(`${why ? "FAIL" : "ok  "} ${name}${why ? `: ${why}` : ""}`);
  if (why) {
    failed = true;
    const lines = out.split("\n").filter((l) => BAD.test(l) || /UI_AUDIT FAIL|\[Failed\]/.test(l));
    console.log((lines.length ? lines.slice(0, 30) : out.split("\n").slice(-15)).join("\n"));
    if (fatal) break;
  }
}
process.exit(failed ? 1 : 0);
