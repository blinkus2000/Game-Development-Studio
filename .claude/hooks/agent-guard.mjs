// Limits where a studio agent may write, which shell commands it may run,
// and how it may use the Godot MCP.
// Usage (from agent frontmatter): node .claude/hooks/agent-guard.mjs <role>
// Exit 0 allows the call; exit 2 blocks it and shows stderr to the agent.
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const role = process.argv[2];
const call = JSON.parse(readFileSync(0, "utf8"));

// The workspace root: CLAUDE_PROJECT_DIR if set, else two folders up from this file.
// Git Bash style paths (/c/Tools/...) are turned into C:/Tools/...
function normal(p) {
  let s = String(p || "").replace(/\\/g, "/");
  const m = /^\/([a-zA-Z])\/(.*)$/.exec(s);
  if (m && process.platform === "win32") s = `${m[1].toUpperCase()}:/${m[2]}`;
  return s;
}
const here = path.dirname(fileURLToPath(import.meta.url));
const root = normal(process.env.CLAUDE_PROJECT_DIR || path.resolve(here, "..", ".."));

// The current game, from .claude/focus.local (written by focus.mjs). With the studio
// as the focus, or none set, GAME matches nothing, so no agent may write to a game.
let focus = "";
try { focus = readFileSync(path.join(root, ".claude", "focus.local"), "utf8").trim(); } catch { /* not set */ }
const GAME = /^[\w-]+$/.test(focus) && focus !== "studio" ? `games/${focus}/` : "(?!)";

// Where each role may write, as regexes on the workspace-relative path.
const WRITE = {
  designer: [`^${GAME}design/`],
  programmer: [`^${GAME}(?!scenes/ui/|scripts/ui/|theme/|assets/)`],
  "ui-builder": [`^${GAME}(scenes/ui/|scripts/ui/|theme/|tests/)`],
  // assets/studio/ is the shared library's own work; the bought packs beside it stay as they are.
  "asset-maker": [`^${GAME}assets/`, `^${GAME}PLACEHOLDERS\\.md$`, "^assets/studio/", "^assets/LIBRARY\\.md$"],
  playtester: [], reviewer: [], researcher: [], "art-director": [],
};
// Shell commands for roles that may only read. Writers may run any command
// except the ones in NEVER.
const READ_ONLY_SHELL = [
  /^node (template|games\/[^/\s]+)\/tools\/check\.mjs$/,
  /^git( -C games\/[^/\s]+)? (status|log|diff|show)\b[^;&|<>`$]*$/,
];
// git with any options before the subcommand (git -C <dir> commit), and rm with -r in any flag group.
const NEVER = /\bgit\b(\s+-\S+(\s+(?!-)[^\s;&|]+)?)*\s+(push|commit|reset|clean|rebase)\b|\brm\s+(-\S+\s+)*(-[a-zA-Z]*[rR]|--recursive)\b|Remove-Item|\bdel\b|\brmdir\b|\brd\b/i;
// Only the root agent switches the focus.
const FOCUS_SWITCH = /focus\.mjs\W+set\b|focus\.local/i;
const SHELL_ONLY_READ = new Set(["reviewer"]);

// Godot MCP: agents run and stop the game. programmer and ui-builder may also
// rescan (imports new files), and ui-builder may open or reload a scene. Nobody may restart (saves the project),
// save a scene, or use the editing tools: changes go through files. Expressions in report/until are evaluated in the
// game, so anything that could change files, the OS or the scene is refused.
const MCP_WRITERS = new Set(["programmer", "ui-builder"]);
const EDITOR_ACTIONS = new Set(MCP_WRITERS.has(role) ? ["run", "stop", "rescan"] : ["run", "stop"]);
const SCENE_ACTIONS = new Set(role === "ui-builder" ? ["open", "reload"] : []);
const RISKY_EXPR = /\b(OS|FileAccess|DirAccess|ResourceSaver|ProjectSettings|ClassDB|JavaScriptBridge|Engine\.get_singleton)\b|\b(queue_free|free|call|callv|call_deferred|set|set_deferred|set_meta|emit_signal|add_child|remove_child|reparent|load|save|execute|shell_open|quit|change_scene\w*|reload_current_scene)\s*\(|(^|[^=!<>])=(?!=)/;

function block(reason) {
  process.stderr.write(`agent-guard (${role}): ${reason}`);
  process.exit(2);
}

const tool = call.tool_name || "";
const input = call.tool_input || {};

if (["Write", "Edit", "NotebookEdit"].includes(tool)) {
  const abs = normal(path.resolve(root, normal(input.file_path || input.notebook_path || "")));
  const rel = normal(path.relative(root, abs));
  if (rel.startsWith(`.claude/agent-memory/${role}/`)) process.exit(0);
  if (rel.startsWith("..") || path.isAbsolute(rel) || rel.startsWith("template/")) block(`may not write ${rel}`);
  const ok = (WRITE[role] || []).some((r) => new RegExp(r).test(rel));
  const where = (WRITE[role] || []).filter((r) => !r.includes("(?!)")).join(", ") || "its memory folder";
  if (!ok) block(`may not write ${rel}; the focus is ${focus || "not set"}, and this role now writes only ${where}`);
} else if (tool === "Bash" || tool === "PowerShell") {
  const cmd = String(input.command || "").trim();
  if (NEVER.test(cmd)) block(`command not allowed for agents: ${cmd}`);
  if (FOCUS_SWITCH.test(cmd)) block("only the root agent may switch the focus");
  if (SHELL_ONLY_READ.has(role) && !READ_ONLY_SHELL.some((r) => r.test(cmd))) {
    block(`only the check and read-only git are allowed: ${cmd}`);
  }
} else if (tool.startsWith("mcp__godot-mcp__")) {
  if (tool.endsWith("__godot_exec")) block("godot_exec runs code; no agent may use it");
  if (tool.endsWith("__godot_editor_edit") && !EDITOR_ACTIONS.has(input.action)) {
    block(`godot_editor_edit may only ${[...EDITOR_ACTIONS].join(", ")} for this role, not ${input.action}`);
  }
  if (/__godot_(node|animation|tilemap|gridmap)_edit$/.test(tool)) block("change the game by editing its files, not through the editor");
  if (tool.endsWith("__godot_scene") && !SCENE_ACTIONS.has(input.action)) {
    block(`godot_scene ${input.action} is not allowed for this role`);
  }
  const exprs = [...(Array.isArray(input.report) ? input.report : []), ...(input.until ? [input.until] : [])];
  for (const e of exprs) {
    if (RISKY_EXPR.test(String(e))) block(`expression may change the game, not just read it: ${e}`);
  }
}
process.exit(0);
