# <Game name>

**The player should feel:** <one line from the developer>

Godot 4.7.2, typed GDScript, 2D pixel art at 640x360. Plays equally well on PC (controller, or keyboard and mouse) and on Steam Deck and Steam Frame.

## Rules
- Run `node tools/check.mjs` before saying anything is done. Report failures as they are.
- Game logic goes in `scripts/systems` and never refers to UI. Screens show state and send requests.
- All randomness goes through one seeded generator. No bare `randi()`, `shuffle()` or `pick_random()`.
- New screens extend `GameScreen` and use the shared theme.
- Every screen works at 640x360, 640x400 and every width up to 1280x360 (super ultrawide), with a controller alone and with keyboard and mouse alone.
- The main menu has a way to quit.
- Temporary art and sound is listed in `PLACEHOLDERS.md`.
- Creative choices are the developer's. Offer two or three options and let the developer pick.
- If something is not needed yet, do not build it.

## Commands (PowerShell, from the workspace root, in a studio.cmd session)
- Check everything: `node games/<name>/tools/check.mjs`
- Open the editor (needed for the playtest MCP): `& $env:GODOT -e --path games/<name>`
- Screenshot: `& $env:GODOT --path games/<name> --resolution 1280x800 --script res://tools/shot.gd -- res://scenes/ui/NAME.tscn res://shots/NAME.png`
