# Game Development Studio

A reusable workspace for making 2D pixel art games in Godot 4.7.2 with Claude Code. Games play equally well on PC (controller, or keyboard and mouse), Steam Deck and Steam Frame.

## Setup (Windows)

1. Install [Claude Code](https://code.claude.com/docs), [Node.js](https://nodejs.org) 20 or later and [Git for Windows](https://git-scm.com). The studio's hooks run in Git Bash.
2. Clone this repo.
3. Download [Godot 4.7.2](https://godotengine.org/download/archive/) (standard, Windows 64-bit). Unzip both executables into `.tools/godot-4.7.2/` and create an empty file named `._sc_` beside them.
4. Run `.\studio.cmd`. Always start Claude this way, not with plain `claude` or inside a game folder.

## Using it

- Tell Claude which game to work on, or "the studio". It remembers across sessions and shows the focus when a session opens.
- For a new game, ask Claude to start one. It copies `template/` into `games/` with its own git repo.
- Keep the Godot editor open on the current game when agents need to play it.

## What is here

- `template/`: the Godot project every game starts from. Check it with `node template/tools/check.mjs`.
- `games/`: one folder and git repo per game. Not committed here.
- `assets/`: your shared asset library. Not committed, because bought packs usually may not be shared, so back it up yourself.
- `.claude/`: the role agents, their limits and the focus.
- `GAME_STUDIO_SPEC.md`: setup, rules for every game, the template and device testing.
- `AGENT_TEAM_SPEC.md`: what each agent does and when to use it.

The template's test screen is still a stub, and it has no export presets yet.

## Licence

MIT, see `LICENSE`. Games you make with it are yours. The files below keep their own licences.

## Third-party files

The template includes [GUT](https://github.com/bitwes/Gut) (MIT), the [Godot MCP](https://github.com/satelliteoflove/godot-mcp) addon (MIT) and the Departure Mono font (licence in `template/fonts/`).
