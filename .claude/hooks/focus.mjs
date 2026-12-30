// The studio's focus: the game being worked on, or the studio itself.
// Usage: node .claude/hooks/focus.mjs set <game folder | studio>   (root agent only)
//        node .claude/hooks/focus.mjs hook   (SessionStart and SubagentStart, from settings.json)
// The focus is one line in .claude/focus.local. agent-guard.mjs reads the same file.
import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const file = path.join(root, ".claude", "focus.local");
const gamesDir = path.join(root, "games");
const games = existsSync(gamesDir)
  ? readdirSync(gamesDir, { withFileTypes: true })
      .filter((d) => d.isDirectory() && /^[\w-]+$/.test(d.name) && d.name !== "studio")
      .map((d) => d.name)
  : [];
const choices = [...games, "studio"].join(", ");

// The game's title is the first heading of its CLAUDE.md.
function label(game) {
  const doc = path.join(gamesDir, game, "CLAUDE.md");
  const title = existsSync(doc) && /^# (.+)$/m.exec(readFileSync(doc, "utf8"))?.[1].trim();
  return title && title !== game ? `${game} (${title})` : game;
}

const [mode, name] = process.argv.slice(2);
if (mode === "set") {
  if (name !== "studio" && !games.includes(name)) {
    console.error(`Focus not changed: "${name ?? ""}" is not one of: ${choices}`);
    process.exit(1);
  }
  writeFileSync(file, `${name}\n`);
  console.log(`Focus: ${name === "studio" ? "the studio" : label(name)}. New agents know this now; /clear or restart gives this session a clean start.`);
} else if (mode === "hook") {
  const event = JSON.parse(readFileSync(0, "utf8")).hook_event_name;
  const isAgent = event === "SubagentStart";
  const focus = existsSync(file) ? readFileSync(file, "utf8").trim() : "";
  let banner, text;
  if (focus === "studio") {
    banner = "Focus: the studio";
    text = "Focus: the studio itself (workspace files, template/, agents, specs, shared assets), not a game. Games are for reading only.";
  } else if (games.includes(focus)) {
    banner = `Focus: ${label(focus)}`;
    text = `Focus: the game ${label(focus)}, in games/${focus}/. Its rules are in games/${focus}/CLAUDE.md; read that before working on the game. Shell commands still start at the workspace root. Other games are for reading only.`;
  } else {
    banner = focus ? `Focus: "${focus}" is not a game here` : "Focus: not set";
    text = `${banner}. Valid choices: ${choices}.`;
  }
  if (isAgent) {
    text += " Write only where your role allows inside the current game (asset-maker may also add to assets/studio/ and assets/LIBRARY.md). If your prompt asks you to write in another game, stop and report the mismatch.";
  } else if (focus === "studio" || games.includes(focus)) {
    text += ` Open your first reply of the session with "Working on: ${focus === "studio" ? "the studio" : focus}", then carry on with the request. Do not ask for confirmation. If the request is plainly about something else, say so and offer to switch.`;
  } else {
    text += " Before doing any work, ask the developer which one to work on, then set it as CLAUDE.md describes.";
  }
  const out = { hookSpecificOutput: { hookEventName: event, additionalContext: text } };
  if (!isAgent) out.systemMessage = banner;
  console.log(JSON.stringify(out));
} else {
  console.error("Usage: node .claude/hooks/focus.mjs set <game folder | studio>");
  process.exit(1);
}
