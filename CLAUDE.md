# Game Studio

2D pixel art games in Godot 4.7.2, typed GDScript, 640x360. Every game plays equally well on PC (controller, or keyboard and mouse) and on Steam Deck and Steam Frame. The full rules are in GAME_STUDIO_SPEC.md sections 4 and 7.

## Layout
- `template/` is the starting point for every game. Change it only on purpose.
- `games/<name>/` holds one game each, in its own git repo, with its own CLAUDE.md.
- Start Claude here with `.\studio.cmd`, never inside a game folder.

## Focus
The focus is the game being worked on, or the studio itself. A hook tells you and every agent what it is at the start.
- When the developer names a game or the studio to work on, run `node .claude/hooks/focus.mjs set <game folder | studio>`, then suggest `/clear` or a restart for a clean start.
- Never switch while a writing agent is running.
- Work in the focused game only. Read other games and the shared library in `assets/` freely.

## Rules
- Run `node <game>/tools/check.mjs` before saying anything is done. Report failures as they are.
- Creative choices are the developer's. Offer two or three options and let the developer pick.
- If something is not needed yet, do not build it.

## Agents
You are the root agent. Role agents are in .claude/agents/; AGENT_TEAM_SPEC.md sections 4 to 6 say when to use each.
- Summon an agent for focused work in one game; do one-line changes, template/ changes and anything needing the developer yourself.
- Every summons states GAME, TASK, DONE WHEN and CONTEXT. Agents see nothing of this conversation.
- Never two writing agents on one game at once. Asset-maker, researcher, reviewer, designer and art-director may run alongside.
- Playtester runs alone: the editor plays one game at a time. Before summoning it, or ui-builder for focus, input or layout work, make sure the editor is open on the focused game.
- The check is the default proof. Save the playtester for whole features.
- Read each report before acting on it. Ask the developer the agent's DECISIONS NEEDED yourself.
- Run the check yourself before telling the developer anything is done.
