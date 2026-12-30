# Game Studio guide

How the studio is set up, the rules every game follows, and how to use the template. `AGENT_TEAM_SPEC.md` covers the agents. "The developer" is whoever is using the studio.

## 1. What this is

A small, reusable setup for making 2D pixel art games in Godot, with Claude Code, that play equally well on a PC (controller, or keyboard and mouse) and on Steam Deck and Steam Frame. Players often switch between them, so neither side is second-class.

**The workspace** is the folder this file is in. Everything the studio needs lives inside it. Nothing is installed for the whole user account, and no path outside the workspace is assumed. It has three parts:

1. **Workspace setup for Claude Code**: role agents, settings, hooks and a launcher.
2. **A game template**: a Godot project with display settings, input handling and automatic checks already working.
3. **A `games/` folder**, where each game lives in its own git repo.

**How to work**

- The developer makes every creative and money decision.
- Do not push, create a GitHub repo or publish anything without asking.
- Never delete or change the developer's existing tools, configs or projects without showing the exact list first.
- Never ask for API keys in chat or commit them.
- If a fact here turns out to be wrong or out of date, say so and fix it here.
- Add a tool, agent or system only when a real problem calls for it.

## 2. Setting up on a new PC

The studio runs on Windows. You need:

- **Claude Code**, and **Node.js 20 or later**.
- **Git for Windows**. Its Git Bash runs the studio's hooks. Without it the hooks fail, and the agents lose their limits.
- **Godot 4.7.2**, standard Windows 64-bit build. Unzip both executables into `.tools/godot-4.7.2/` and create an empty file named `._sc_` beside them. That keeps this copy's settings and export templates in that folder, away from other Godot installs.

Then run `.\studio.cmd`. It points `GODOT` at the workspace's own copy for that session, so any user-wide `GODOT` is ignored. Check the setup with `node template/tools/check.mjs`. In a new session, `/mcp` should list `godot-mcp`.

To export builds, install the 4.7.2 export templates from the editor (Editor, Manage Export Templates).

## 3. Technical choices

| Topic | Choice | Why |
|---|---|---|
| Engine | Godot **4.7.2**, standard build, kept in the workspace | 4.8 is newer (stable 10 Dec 2026), but GUT's latest release, 9.7.1, targets 4.7.x and there is no GUT for 4.8 yet |
| Language | Typed GDScript | Best tool support |
| Renderer | Compatibility | Lightest option, plenty for 2D |
| Base resolution | **640×360**, whole-number scaling, `expand` | See the table below |
| Tests | GUT **9.7.1** | Targets Godot 4.7.x |
| Playtest MCP | `@satelliteoflove/godot-mcp` **4.4.0** | Freezes and steps game time, reads state as data, and injects gamepad buttons and axes. Released 27 Dec 2026; fall back to 4.3.0 if it misbehaves |
| Steam library | GodotSteam GDExtension **4.24 or later**, in every game from the start | Now hosted on Codeberg (the GitHub repo was archived 12 Dec 2026). 4.24 ships a Linux ARM64 build, not yet tried on a Frame. The template does not include it yet; add it to each game |
| Input | Godot's own input, controller and keyboard and mouse as equals, with Steam Input from the start | Every game targets Steam and Deck Verified. Valve's test app ID 480 until the game has its own; controls stay on Godot's InputMap over Steam's virtual Xbox pad, and prompts use Steam's button art once GodotSteam is in; full Steam Input actions are a later option that changes no screens |

**Why 640×360:** it scales by a whole number on common screens, so pixels stay square with no blur. With `expand`, the game sees more space when the screen's shape differs. Godot picks the game size from the screen's shape first and then rounds the scale down, so a screen that is not a whole multiple gets a thin black border. Starred rows were measured:

| Screen | Scale | What the game sees |
|---|---|---|
| Frame test size and 720p, 1280×720 | 2× | 640×360 |
| Deck, 1280×800 | 2× | 640×400 |
| 1080p | 3× | 640×360 |
| 1920×1200 | 3× | 640×400 |
| 1440p | 4× | 640×360 |
| 4K | 6× | 640×360 |
| \* 1366×768 | 2× | 640×360, with a 43 px border at the sides and 24 px at the top and bottom |
| \* Ultrawide 3440×1440 | 4× | 860×360 |
| Super ultrawide 5120×1440 | 4× | 1280×360 |

Every screen must therefore work at 640×360, 640×400 and every width up to 1280×360 (32:9 super ultrawide; ultrawide support is a must). Anchor things to edges; never assume a fixed width or height.

## 4. What the platforms demand

### Valve's requirements (Deck and Frame Verified)

- All content is reachable with the default controller setup. No settings changes needed.
- On-screen glyphs match the input in use. Deck, Steam Controller or Xbox glyphs are accepted on Deck; Frame or Xbox button names on Frame. "Mouse and keyboard glyphs should not be shown if they are not the active input."
- Smallest text is at least **9 px tall at 1280×800**; 12 px is recommended. (This is a Deck rule. Frame only says text must be legible; we use the Deck numbers for both.)
- At least 30 fps: at 800p on Deck, and at 1280×720 for 2D games on Frame.
- Any text entry works from a controller alone, or opens Steam's on-screen keyboard (which needs GodotSteam). Prefer to have none.
- No warnings about unsupported hardware or operating system, and no launcher.

**Text sizes that follow from this.** At 2×, a letter needs 5 game pixels to reach 10 px on screen, and 6 to reach 12 px:

- Smallest font allowed: size 8, with lowercase letters at least **5** game pixels tall.
- Body font: lowercase letters at least **6** game pixels tall.
- Font size is not letter height. Measure the real letters of any font before adopting it.

### What PC players expect

- **Moving the mouse switches to mouse and keyboard at once.** Prompts change, the cursor appears and hover works. Touching the controller switches back just as fast. No setting, no menu.
- Everything can be clicked. The mouse wheel scrolls lists and changes quantities.
- Keyboard controls follow key position, not letter, so WASD works on AZERTY and other layouts, and prompts show the letter actually printed on that key.
- Controller prompts match the controller: Xbox by default, PlayStation and Nintendo when detected.
- Exported builds start in borderless fullscreen. Alt+Enter and F11 toggle windowed mode, and the choice is remembered. Any window size works.
- Smooth motion on 120 and 144 Hz monitors (and the 90 Hz Deck OLED), not just 60 Hz.
- Alt-tab, the Steam overlay and unplugging a controller never leave a key stuck, a hold half-done or focus lost.
- A way to quit from inside the game.

### Where these two conflict, and the rule

On Deck and Frame a trackpad or touchscreen can move the mouse, but Valve forbids keyboard and mouse glyphs unless that is the active input. So:

- **On a PC:** mouse movement past a small threshold, a click or a key press switches to keyboard and mouse.
- **On Steam hardware (Deck, Frame):** the trackpad and touchscreen still work, and the cursor still shows, but the prompts stay on controller. Only a real key press switches the prompts.

Steam hardware is detected in one function, `InputMode.is_steam_hardware()`. For now it uses the `SteamDeck=1` environment variable, a Linux arm64 build, or a `STUDIO_STEAM_HARDWARE=1` override for testing on the PC. What each device really reports still has to be confirmed (section 9). With GodotSteam, `isRunningOnSteamHardware()` replaces it.

### Studio rules for feel

These go beyond Verified and apply on every device:

1. Something always has focus. Mouse hover moves focus, so there is only one highlight. Closing a screen returns focus to where it was.
2. Controls never change meaning. Controller: A confirms, B goes back, bumpers change section, triggers change tab. Keyboard and mouse: see the input table in section 8.
3. Nothing needs the mouse and nothing needs the controller. Every action works with a controller alone and with keyboard and mouse. Hover never shows information that focus does not also show. Drag and drop is only ever a shortcut for something buttons can do.
4. Costly actions are hold-to-confirm, with the button, key or mouse button. Holding a direction or arrow key speeds up long lists and quantities.
5. Common actions take three presses or fewer.
6. Trackpads, touch and the mouse wheel may speed things up. Nothing requires them.
7. Screens are opaque and always show how to leave, as a prompt and as something to click.

## 5. Workspace layout

```text
<workspace>/                     the folder this file is in
  GAME_STUDIO_SPEC.md            this guide
  AGENT_TEAM_SPEC.md             the role agents and how to use them
  README.md
  CLAUDE.md                      rules for every session in the workspace
  studio.cmd                     starts Claude here with only the studio's MCP servers
  .mcp.json                      the Godot MCP
  .claude/
    settings.json                permissions, connectors off, focus hooks
    agents/<role>.md             the role agents
    agent-memory/<role>/         lessons each agent saves (not committed)
    hooks/agent-guard.mjs        write, command and MCP limits for agents
    hooks/focus.mjs              sets the focus and tells sessions and agents
    focus.local                  the current game, or "studio" (not committed)
  .tools/godot-4.7.2/            Godot in self-contained mode (not committed)
  assets/                        shared asset library (not committed)
    studio/                      the studio's own reusable work
    LIBRARY.md                   what is in the library, with sources and licences
  template/                      the Godot project every game starts from
  games/                         one folder and git repo per game (not committed here)
    <g>/design/                  designer's notes, one file per feature
    <g>/assets/                  art and sound; placeholders listed in PLACEHOLDERS.md
```

The workspace is one git repo for the studio files. Each game is its own repo. Empty folders are kept with `.gitkeep` files.

`assets/` is ignored because bought packs usually may not be shared. Back it up yourself.

**Always start Claude at the workspace root, with `studio.cmd`.** Claude Code reads `.claude/settings.json` only from the folder it starts in, and stops looking for agents at the nearest git root. A session started inside a game folder would lose the studio's settings and agents. A game's own `CLAUDE.md` still loads once Claude works on files in that game.

## 6. Working on games

**Starting a new game** (the root agent does this):

1. Copy `template/` to `games/<name>/`, skipping `.godot/`, `build/` and `shots/`.
2. Rename the project, start a new git repo there, and run the check.
3. Ask the developer for one line on what the player should feel, and put it at the top of the new `CLAUDE.md`.
4. Set the focus to it.

**Bringing in an existing Godot game:**

1. Put it in `games/<name>/` as its own repo, and work on a branch.
2. Clear out other AI tools' instructions, as `AGENT_TEAM_SPEC.md` section 6 says.
3. Run its tests and record the result, then upgrade it to the studio's Godot version with matching addons.
4. Bring in the template's check script, input handling, display handling and base screen. Match its folder names to the check, and point the UI audit at a new folder for rebuilt screens, because old mouse-only screens will fail it.
5. Rebuild its screens one at a time. If it was made for a larger layout, plan fewer things per screen instead of shrinking the old ones.

## 7. Known traps

- **Exit codes lie.** GUT can exit 0 when a test file fails to parse or when no tests run. Godot can exit 0 after script errors. `check.mjs` reads the log as well; never replace it with a bare exit code.
- **GUT's success line is capitalised** ("All Tests Passed!"), so `check.mjs` matches it without regard to case.
- **`--check-only` is not enough.** It can wrongly report autoloads as missing. `compile_all.tscn` runs as a scene to avoid that.
- **Screenshots hang in headless mode.** `shot.gd` needs a real window. Never add `--headless` to it.
- **The UI audit sees a screen as it opens.** It does not open pop-ups or tabs. The playtester covers those.
- **The MCP can run code** through `godot_exec`. The `ask` rule in `.claude/settings.json` makes it ask first, and `ask` rules hold even in bypass-permissions mode.
- **Start Claude at the workspace root with `studio.cmd`, not plain `claude` and not inside a game folder.** See section 5. Keep `--strict-mcp-config` after `--mcp-config .mcp.json`, or a prompt typed on the same line is read as another config file.
- **The playtest MCP needs the Godot editor open,** and serves one client per editor; a second Claude session is refused. Two editors open at once need different ports (`--mcp-port`).
- **The MCP's virtual pad is not listed in `Input.get_connected_joypads()`.** Code that only enters gamepad mode when a pad is listed cannot be tested through it.
- **Steam owns Shift+Tab and F12.** Never bind them.

## 8. The template

**Input actions.** The studio standard. Nothing fancy: every game should feel natural to a player the moment they pick it up.

| Action | Controller | Keyboard (physical keys) | Mouse |
|---|---|---|---|
| `ui_accept` | A | Enter, Space | left click |
| `ui_cancel` | B | Esc, Backspace | back side button |
| `ui_up/down/left/right` (menus) | D-pad, left stick | arrow keys, WASD | wheel scrolls lists |
| `tab_prev/next` | LB / RB | Q / E | click the tab |
| `subtab_prev/next` (tabs inside a tab) | LT / RT | Z / C | click the tab |
| `move_*` (walking a character) | left stick and D-pad | WASD, arrow keys | none |

Moving between sections of a screen is plain D-pad or stick navigation; no button is set aside for it.

Never bind Shift+Tab or F12: Steam uses them for the overlay and screenshots.

| File | What it does |
|---|---|
| `scripts/input_mode.gd` (autoload `InputMode`) | Tracks `GAMEPAD` or `KEYBOARD_MOUSE` and signals on change. Starts as gamepad if one is connected. Switches to gamepad on any gamepad button, or a stick or trigger past the deadzone. Switches to keyboard and mouse on a real key press (not an echo), a mouse click, or mouse movement of at least 8 screen pixels within 0.2 s, except that on Steam hardware mouse and touch never switch it (section 4). Reacts to input **events**, never to the list of connected pads, because the playtest MCP's virtual pad does not show in that list. Shows the cursor in keyboard and mouse mode and hides it in gamepad mode (on Steam hardware, pointer movement shows it without changing mode). Has `is_steam_hardware()`, the single place to change device detection. |
| `scripts/display.gd` (autoload `Display`) | Exported builds start borderless fullscreen; runs from the editor (`editor_runtime` feature) stay windowed. Alt+Enter and F11 toggle, and the choice is saved in `user://settings.cfg`. Emits `focus_lost` when the window loses focus. |
| `scripts/ui/screen.gd` (`class_name GameScreen`) | Base for every screen: exported `first_focus`, focus on open, `ui_cancel` to close, restores the previous focus on close. Mouse hover over a focusable control gives it focus. On switching back to gamepad, focus stays where the mouse left it, or goes to `first_focus` if nothing has focus. |
| `scripts/ui/nav_repeat.gd` | Repeat for held directions and keys, getting faster the longer they are held. Godot does not repeat held gamepad input on its own. Used by every list and quantity picker. Stops on `Display.focus_lost`. |
| `scripts/ui/prompt.gd` | Shows the right glyph for an action. Controller glyph family from the pad's vendor: PlayStation (Sony) and Nintendo when detected, Xbox otherwise, and Xbox for pads behind Steam Input (`get_joy_info` has `steam_input_index`). Keyboard prompts show the label on the bound physical key for the current layout; mouse prompts show the button. Leave one obvious function to replace with GodotSteam's Steam Input glyphs later. |
| `scripts/ui/hold_button.gd` | Hold-to-confirm with visible progress, by `ui_accept` or holding the left mouse button on it. Letting go, the mouse leaving it, or `Display.focus_lost` cancels. |
| `theme/studio_theme.tres` | The one theme. Hover and focus look the same. No style overrides in scenes or code. |
| `fonts/` | One pixel font that meets section 4 and allows commercial use, licence file beside it. Import with antialiasing off, hinting off and subpixel positioning disabled, and use it only at whole multiples of the size it was drawn at. |

Tools, in `template/tools/`:

- `check.mjs` is the one gate: Godot version, import, compile, tests and UI audit.
- `shot.gd` saves a picture of a scene at game resolution.

**The test screen is still a stub.** `scenes/ui/input_lab.tscn` has one button and one label. It is meant to settle how controls and text feel on every device before any real screen is made. Built out, it would have:

- sections changed with the bumpers, tabs with the triggers, each also clickable and on the keyboard
- a list of 200 rows that speeds up while a direction or arrow key is held, and scrolls with the wheel
- a quantity picker from 1 to 999 that speeds up when held, with click and wheel support
- a hold-to-confirm button
- a pop-up that opens over the list and returns focus to the same row, by controller or mouse
- live prompts, the current input mode, the glyph family, whether Steam hardware was detected and why, the window size, the game size and the frame rate
- text samples in the smallest and body fonts

Helper scenes (rows, the pop-up) go in `scenes/ui/parts/`. The UI audit opens every scene directly in `scenes/ui` as a screen, and a part opened on its own has nothing to focus.


## 9. Testing on real devices

The template has no export presets yet. Create them for three builds: Windows x86_64, Linux x86_64 and Linux arm64, into `build/windows`, `build/linux-x64` and `build/linux-arm64` (one folder per upload). The developer does the hands-on part.

**PC pass first:**

- [ ] Run the Windows build from `build/windows`. It starts fullscreen; Alt+Enter and F11 toggle; the choice survives a restart.
- [ ] Switch between controller and keyboard and mouse repeatedly; prompts and cursor follow at once.
- [ ] Try an Xbox-style pad, a PlayStation pad if available, and the Steam Controller.
- [ ] Add the build to Steam as a non-Steam game and launch it from Steam: no doubled input, and the glyphs still make sense with Steam Input on.
- [ ] Alt-tab and open the Steam overlay mid-hold and mid-scroll: nothing sticks.
- [ ] Movement looks smooth on a high refresh rate monitor, if available.

**Pair once per device.** On the PC, install the **SteamOS Devkit Client** from Steam (`steam://install/943760`; it appears under Software).

- Deck: Settings, System, Enable Developer Mode. Then Settings, Developer, Pair new host.
- Frame: Settings, System, Developer Mode. Then Settings, Developer, Pair new host.
- In the Devkit Client, Devkits tab, click Register next to the device and approve on the device. If it does not appear, use Add by IP; both must be on the same network.

**Upload** with Title Upload. The fields differ by device:

| Build | Deck | Frame |
|---|---|---|
| Windows (`build/windows`) | Local Folder, Start Command (the `.exe` path inside the folder), tick **Steam Play** | Name, Local Folder, Start Command, Runtime **Steam Play (Proton)** |
| Linux x86_64 (`build/linux-x64`) | Local Folder, Start Command, Steam Play unticked | — |
| Linux arm64 (`build/linux-arm64`) | — | Name, Local Folder, Start Command, Runtime **Steam Linux Runtime 3.0 ARM64 (Sniper)** |

Run any Proton game on the device once first so Proton is installed. The game then appears in the library as "Devkit Game: <name>" (on Frame, under Non-Steam).

**Check on each device:**

- [ ] Every control on the test screen works without touching a setting
- [ ] Prompts never show a keyboard key or mouse button, including after using a trackpad or the touchscreen
- [ ] The test screen shows Steam hardware detected; write down why (which variable or build)
- [ ] Both fonts read comfortably at normal distance
- [ ] The frame rate stays at the display's refresh rate (Valve's minimum is 30)
- [ ] Sleep and wake, and opening and closing the Steam menu, do not break input or focus
- [ ] Nothing feels slow, sticky or surprising

Record results in `DEVICES.md` at the workspace root, including which Frame build ran better and how Steam hardware was detected on each device.

Update the template and the `ui-builder` agent with what was learned.

**Not confirmed yet:** the `SteamDeck=1` variable, how a Frame identifies itself, and GodotSteam's Linux arm64 build on a Frame.

---

## Sources

Checked December 2026.

- Godot 4.7.2 (released 18 Aug 2026): https://godotengine.itch.io/godot/devlog/1633092/maintenance-release-godot-472
- Godot 4.8 stable (10 Dec 2026): https://github.com/godotengine/godot-builds/releases
- Godot docs (feature tags, command line, InputEventKey, Input): https://docs.godotengine.org/en/stable/
- GUT (9.7.1 targets 4.7.x): https://github.com/bitwes/Gut
- Playtest MCP (4.4.0, joypad input, `GODOT_MCP_DISABLE_SERVER`): https://github.com/satelliteoflove/godot-mcp
- GodotSteam (4.24; GitHub archived, now on Codeberg; `isRunningOnSteamHardware()` since 4.21): https://godotsteam.com
- Valve, Deck and Machine review: https://partner.steamgames.com/doc/steamhardware/compat
- Valve, Frame review: https://partner.steamgames.com/doc/steamhardware/steamframe/compat
- Valve, loading games on Deck: https://partner.steamgames.com/doc/steamhardware/loadgames
- Valve, loading games on Frame: https://partner.steamgames.com/doc/steamhardware/steamframe/loadgames
- Claude Code settings, subagents, permissions, plugins: https://code.claude.com/docs/en/settings
