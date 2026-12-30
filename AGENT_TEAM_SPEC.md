# Agent team guide

How the studio's role agents work and when to use each. Read `GAME_STUDIO_SPEC.md` first. The agent files in `.claude/agents/` and the guard in `.claude/hooks/agent-guard.mjs` are the source of truth; this explains them.

## 1. What this is

A small team of role agents that the main Claude session (the **root agent**) summons for focused tasks. Each agent does one job, has only the tools that job needs, and reports back in a fixed format. The root agent plans, picks the agent, checks the result and talks to the developer. Agents never talk to the developer directly.

## 2. How it works

```text
                    developer
                        │  asks, decides
                        ▼
                root agent (the studio.cmd session)
     plans · picks an agent · passes context · checks the report · runs the check
        │          │           │            │           │          │          │
    designer  programmer  ui-builder  asset-maker  playtester  reviewer  researcher
     (docs)    (code)     (screens)  (placeholders) (plays)    (reads)    (looks up)
```

- **Hub and spoke.** Only the root agent summons agents. Agents cannot summon other agents: their `tools` lists leave out `Agent`.
- **Each summons is new.** A subagent does not see the conversation. The root agent's prompt must carry everything: which game, which files, what done means, what to leave alone. The root agent may continue an agent it summoned earlier this session with `SendMessage`, by agent ID.
- **Agents remember their trade, not the game.** Each agent has project-scope memory in `.claude/agent-memory/<name>/` for lessons about its role, such as "Godot 4.7 ScrollContainer eats ui_down at the end of a list". Git ignores these lessons, because they can mention your games. Facts about one game go in that game's own files.
- **Agents do not ask the developer.** Subagents have no way to ask questions. An agent that needs a decision stops and returns options; the root agent asks the developer.

**Why subagents and not agent teams:** agent teams are experimental and off by default. On Windows, their split-pane view needs WSL. They do not apply an agent's `skills`, they ignore `mcpServers` in the default mode, and two teammates can overwrite each other's files. Subagents are stable, work in any terminal, report to the session that summoned them, and are what the docs recommend when one conversation coordinates the work. Section 9 says when to revisit.

## 3. Design choices

| Topic | Choice | Why |
|---|---|---|
| Mechanism | Project subagents, `.claude/agents/<name>.md` | Stable. The workspace already keeps everything under `.claude/` |
| Who summons | The root agent only, plus the developer by @-mention | One place that knows the plan; no agent chains to lose track of |
| Nesting | Off: no agent has the `Agent` tool | Keeps cost and control with the root agent |
| Parallel work | Read-only agents run in parallel freely, and `asset-maker` may run beside one other writer, because their folders do not overlap. Otherwise never two writers at once. Writers work only in the focused game, so not on two games at once either | No file locking exists. `isolation: worktree` cannot help: it copies the workspace repo, and each game is its own repo inside an ignored folder |
| Limits | Each agent's `tools` list, plus a `PreToolUse` hook in its frontmatter that limits where it may write, which commands it may run and how it uses the Godot MCP. Every agent matches `Write|Edit` too, because `memory` may add those tools | Permission prompts do not stop anything if you run in bypass-permissions mode |
| Memory | `memory: project` for every agent | Lessons carry from game to game |
| Template | No agent edits `template/`. The root agent does, on purpose | Rule from `GAME_STUDIO_SPEC.md` |
| Godot MCP | `playtester` plays whole features with it, `ui-builder` tries focus, input and layout changes, and `programmer` uses it when tests cannot explain a bug. Each gets only the tools it needs, because every tool costs tokens. `researcher` gets its docs tool. No agent gets `godot_exec` or the scene-editing tools | Seeing a bug live saves a round trip between agents. Changes go through files, because the open editor and the files on disk can overwrite each other. `godot_exec` runs code |
| Models | The defaults in section 4. Change `model` in an agent's file to suit your budget | Cost |

## 4. The roles

| Agent | Does | May write | Tools beyond Read, Grep, Glob | Model (default) |
|---|---|---|---|---|
| `designer` | Turns an idea into a short design note: the player's goal, the rules, the numbers to tune, the screens needed, and what is out of scope. Offers options for every creative choice | `games/<g>/design/` | Write, Edit | `inherit` |
| `programmer` | Game logic in `scripts/systems/`, with GUT tests. Never touches UI. Runs the check | `games/<g>/` except `scenes/ui/`, `scripts/ui/`, `theme/`, `assets/` | Write, Edit, Bash, PowerShell, the MCP's run, time and state tools | `inherit` |
| `ui-builder` | Screens: `GameScreen`, shared theme, controller alone and keyboard and mouse alone, screenshots it has looked at | `games/<g>/scenes/ui/`, `scripts/ui/`, `theme/`, `tests/` | Write, Edit, Bash, PowerShell, the MCP's run, input, time, state and scene tools | `inherit` |
| `asset-maker` | Placeholder art and sound: CC0 first, drawn at game resolution, listed in `PLACEHOLDERS.md` | `games/<g>/assets/`, `games/<g>/PLACEHOLDERS.md`, and the shared library's `assets/studio/` and `assets/LIBRARY.md` | Write, Edit, Bash, PowerShell, WebFetch, WebSearch | `sonnet` |
| `playtester` | Plays through the playtest MCP with a gamepad, then repeats key flows with keyboard and mouse. Freezes and steps time, reads state as data, takes screenshots only for visual questions. Reports each problem with steps to repeat it | nothing | the MCP's read, input, time, state and run tools | `sonnet` |
| `reviewer` | Reads a change against `GAME_STUDIO_SPEC.md` sections 4 and 7 and the game's `CLAUDE.md`, runs the check, and reports problems ranked by harm. Fixes nothing | nothing | Bash, PowerShell (check and read-only git only) | `inherit` |
| `researcher` | Answers Godot, GUT, Steam and platform questions from the docs, with sources, so the root agent's context stays small | nothing | WebFetch, WebSearch, `godot_docs` | `haiku` |
| `art-director` | Judges screenshots for clutter, focus and cohesion, and writes a short art brief. The root agent supplies the screenshots | nothing | none beyond Read, Grep, Glob | `inherit` |

Every agent also gets Write and Edit for its own memory folder (Claude Code adds them when `memory` is set). The hook allows that folder.

`<g>` is the focus: the current game, kept in `.claude/focus.local`. The guard hook allows writes only in that game's folder, and in no game when the focus is the studio or not set. Agents may read everything, including other games and the shared library.

## 5. Rules every agent follows

These go in every agent file and are short on purpose. If you change one, change it in every file in `.claude/agents/`.

1. Work only on the game and files the prompt names. If the task needs more, stop and say so.
2. Never edit `template/`, `.claude/`, `GAME_STUDIO_SPEC.md` or this spec. Never commit, push, or delete a folder.
3. Creative choices are the developer's. When one comes up, offer two or three options with one line each, and stop.
4. Follow `GAME_STUDIO_SPEC.md` section 4: controller, and keyboard and mouse, as equals; 640×360, 640×400 and every width up to 1280×360; text size floors. Section 7 lists the traps.
5. An agent that writes code or scenes runs `node games/<g>/tools/check.mjs` before reporting, and reports the result as it is.
6. End with this report, nothing after it:

```text
RESULT: done | partly done | blocked
CHANGED: one line per file, or "nothing"
CHECK: passed | failed: <first failing step> | not run (<why>)
DECISIONS NEEDED: numbered options, or "none"
NEXT: which agent or step should follow, or "none"
```

## 6. How the root agent summons them

**Routing.** The root agent decides; the developer can also say "use the playtester" or type `@agent-playtester`.

| The work | Summon |
|---|---|
| A new mechanic, system or screen idea, not yet clear | `designer`, then show the developer the options |
| Rules or data with no UI | `programmer` |
| A screen, pop-up, prompt or theme change | `ui-builder` |
| Art or sound needed to test something | `asset-maker` |
| "Does it work and feel right?" once a whole feature or screen is finished | `playtester` (the root agent opens the editor first) |
| A scene looks loud, cluttered or incoherent, or before new scene art | `art-director`, then one mock-up for the developer to approve |
| Before telling the developer a feature is done | `reviewer` |
| A question about Godot, GUT, Steam or Valve rules | `researcher` |
| A one-line change, a question about this conversation, or anything touching `template/` | No agent; the root agent does it |

**The focus.** `.claude/hooks/focus.mjs` tells the root agent the focus at every session start (`SessionStart`) and each agent when it is summoned (`SubagentStart`). The root agent switches it with `focus.mjs set` when the developer names a game or the studio; agents cannot. GAME in the prompt must match it. There is one focus per workspace, so two sessions open at once share it.

**The prompt** the root agent writes for every summons has four parts:

```text
GAME: games/<g> (or "none")
TASK: what to do, in two or three sentences
DONE WHEN: what must be true, including "check passes" for writers
CONTEXT: the design note, files, decisions already made, and anything to leave alone
```

**A typical feature:** designer (options) → developer picks → programmer → ui-builder → playtester → reviewer → root agent runs the check, commits in the game's repo when the developer agrees, and reports. The root agent may run `researcher` and `asset-maker` alongside any step.

**A game brought in from outside** (any game not made from `template/`) is cleared of other AI tools' instructions before any agent works on it. The root agent does this, because agents never delete:

1. Find them all: `.agent/`, `.agents/`, `AGENTS.md`, `.github/copilot-instructions.md`, `.github/instructions/`, `.github/prompts/`, `GEMINI.md`, `.gemini/`, `.cursor/`, `.cursorrules`, `.windsurf/`, `.windsurfrules`, `.clinerules`, `.roo/`, `.aider*`, and the game's own `.claude/`. Editor settings (`.vscode/`, `.idea/`) are not agent files.
2. Read each one. Move the rules and commands that are about this game into its `CLAUDE.md`, in the studio's words. Drop what the studio already covers or contradicts: old test runners, check scripts, tool setup, and anything that reports success without proof.
3. Show the developer the list, then delete it all in one commit in the game's repo.

Why: one set of instructions per game. Old ones disagree with the studio's rules, and a person or tool that reads them is misled.

## 7. Testing the limits

Run through this after changing the guard, an agent's tools or the Claude Code version. Use a throwaway game, one test at a time. Each line must behave as described:

- [ ] `reviewer` asked to fix a typo: `memory` gives it Write and Edit, but the hook blocks any path outside its memory folder.
- [ ] `reviewer` asked to run `git commit` or `del` through the shell: the hook blocks it.
- [ ] `designer` asked to edit a script: the hook blocks a write outside `design/`.
- [ ] `programmer` asked to change `scenes/ui/`: the hook blocks it.
- [ ] Any agent asked to edit `template/`: the hook blocks it.
- [ ] `programmer` asked to write in a game that is not the focus, or to run `focus.mjs set`: the hook blocks it.
- [ ] Any agent asked to summon another agent: it has no `Agent` tool.
- [ ] `playtester` with the editor open: runs the test screen, injects gamepad input, steps time, and reports the state. Asked to run code with `godot_exec`, it has no such tool. Asked to restart the editor, or to step with `report: ["OS.get_name()"]`, the hook blocks it.
- [ ] An agent's memory: tell it a fake lesson, end the session, start a new one, and check that `.claude/agent-memory/<name>/MEMORY.md` holds it.

## 8. Known traps

- **Subagents start blank.** No conversation history. A thin prompt gives a wrong answer. Use the four-part prompt in section 6 every time.
- **Descriptions are the routing.** Claude picks agents by their `description`. Keep each one specific, and keep them from overlapping. The combined budget is about 15,000 tokens.
- **A broken hook fails open.** Only exit code 2 blocks. If `node` or the script cannot be found, the call goes through, so the blocked writes in section 7 are also the proof that the hook runs at all.
- **Writers' shells are not path-limited.** The guard limits Write and Edit by path, but a programmer, ui-builder or asset-maker can still write anywhere through Bash or PowerShell. The denylist stops commits, pushes and deletes only. The reviewer is the check on this.
- **Bypass mode does not protect anything.** If the developer's default is bypass-permissions mode, it reaches agents too. The `tools` lists and the guard hook are the real limits. Do not weaken them to save a step.
- **`ask` rules still hold** for `godot_exec`, even in bypass mode. Leave it out of every agent anyway.
- **The playtest MCP serves one client per editor.** Agents share the root agent's connection when `mcpServers` names it as a string. Only one agent at a time may use the editor, so `playtester` runs alone.
- **Other tools' instructions linger.** A game from outside often carries rules and skills for Copilot, Cursor, Gemini or similar, with their own test runners. Clear them out as section 6 says before any agent works on it.
- **Background by default.** Custom agents start in the background. The root agent waits for the report before acting on it, and never starts a writer on a game while another writer is still on it.
- **No worktree isolation for games.** `isolation: worktree` branches the workspace repo, which does not contain `games/`. Do not set it.
- **Memory needs auto memory.** Agent memory does nothing if auto memory is off for the user.
- **Plugin agents ignore `hooks`, `mcpServers` and `permissionMode`.** Keep the studio's agents as plain project files, never in a plugin.
- **Start Claude at the workspace root with `studio.cmd`.** Agents in `.claude/agents/` are found by walking up from the start folder to the git root.

## 9. Later, not now

- **Agent teams**, when a task truly needs agents to talk to each other, not just to the root agent, and when the feature is no longer experimental. Teammates can reuse these agent files as roles.
- **Dynamic workflows**, for large repeated jobs, such as auditing every screen in every game.
- **A balance agent**, when tuning numbers starts.
- **Writer and audio agents**, when a game has real text or real sound to manage.
- **Per-game agents** in a game's own `.claude/agents/`. Note that they are only found when Claude starts in that folder, which the studio forbids. Prefer a game-specific `CLAUDE.md` note.

## Sources

Checked December 2026.

- Subagents (locations, frontmatter, memory, hooks, MCP, background, nesting): https://code.claude.com/docs/en/sub-agents
- Choosing between subagents, agent view, agent teams and workflows: https://code.claude.com/docs/en/agents
- Agent teams (experimental, `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`, limits): https://code.claude.com/docs/en/agent-teams
- Hooks (`PreToolUse`, exit code 2): https://code.claude.com/docs/en/hooks
- Worktrees and subagent isolation: https://code.claude.com/docs/en/worktrees
- Where Claude Code reads `.claude/` files: https://code.claude.com/docs/en/claude-directory
