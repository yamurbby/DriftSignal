# CLAUDE.md — DRIFT//SIGNAL (Godot port)

Instructions for AI coding assistants working in this repo. Read this file first, every session.

## What this project is
DRIFT//SIGNAL is a small night-time arcade drift game. Tagline: "Every turn leaves a signal."
This repo is the **Godot 4 port** of the original Unreal Engine 5 project.

**Current direction (owner decision 2026-12-06): side-view 2D.** The game is rebuilt as a side-scrolling pixel street (ansimuz Cyberpunk Street, CC0). Drift is removed; Signal Lock frequency = **speed band** (LOW / MID / HIGH), Clarity = unbroken time in the band. The plan with the new steps is `Documentation/GODOT_PORT_PLAN.md` (its top section is the one in force). The top-down drift work below (DSCar, drift bot) stays in the repo but is not the base of the game; do not delete it. Side-view work: `scenes/side_view/`, `scripts/side_view/`, `resources/side_view/`. The goal is a light **portfolio game that also runs in the browser** (Web export) as well as on Windows.

Core mechanic — **Signal Lock**: hidden radio transmissions sit around the city. Near one, the radio plays static and the HUD shows a target drift band (SHALLOW / MID / DEEP). Holding a clean drift inside that band raises **Clarity**; at 100% the signal locks → a voice fragment plays, the spot stays marked, and a music layer is added. There is no points score. When the four regular signals are locked, the LAST TRANSMISSION opens; locking it starts the ending.

- Engine: **Godot 4.7.2 stable** (`C:\Users\oztur\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`; the `_console.exe` next to it is for command-line runs).
- Language: **GDScript only** (no C#, no GDExtension) — C# does not export to Web.
- Renderer: **Compatibility** (`gl_compatibility`) on desktop and mobile. Default FPS cap 60, VSync on.
- Input: keyboard first (gamepad is a later nice-to-have).
- Old Unreal project: `D:\DriftSignal`. **Read only. Never change any file there.** Port notes with the old logic and numbers: `Documentation/PORT_NOTES.md`.

## Scope (do not expand without the owner's OK)
In:
- One RWD car with arcade drift from the tire physics (no drift assist, see Architecture).
- One compact district (port/industrial loop + hillside road).
- Signal Lock with **5 signals** (4 regular + LAST TRANSMISSION), Clarity, adaptive music stems, radio static, voice fragments.
- HUD (radio panel, dial, minimap), menus (title, pause, frequencies, credits, ending).
- Exports: **Web (HTML5)** and **Windows**.

Out (for now): garage, customization/modding, multiple cars, multiplayer, points/combo scoring, replay, highway, characters.

## Rules (owner's rules — follow every session)
1. **Small steps.** Do one small step, then stop: tell the owner exactly how to test it, and wait for their OK before the next step. Never start the next step on your own.
2. **Do not invent Godot API.** If unsure whether a class, method, property or project setting exists in Godot 4.7, check it against the installed version (e.g. run a small headless script, or `--doctool` output) or say plainly that you are not sure.
3. **Never say something "works" unless it was run or tested.** Say what was checked (e.g. "parses headless with no errors") and what was not (e.g. "driving feel not tested").
4. **No magic numbers in code.** Tuning numbers live in Resource files (`.tres`, under `resources/`) backed by a `class_name` Resource script with `@export` fields. Code reads them; code may hold only fallback defaults that match the `.tres`.
5. **Commit messages carry no Claude signature.** No `Co-Authored-By`, no "Generated with Claude", no line crediting Claude as author or co-author.
6. **After every script change, run Godot headless** and check for parse or script errors before reporting (commands below).

## Headless checks
```
$G = "C:\Users\oztur\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $G --headless --path D:\DriftSignalGodot --import                                  # imports resources, rescans, reports script parse errors
& $G --headless --path D:\DriftSignalGodot --check-only --script res://scripts/x.gd   # parse one script only
& $G --headless --path D:\DriftSignalGodot --quit-after 120                          # runs the main scene ~120 frames (once a main scene exists)
```
(All three flags were confirmed in `--help` of 4.7.2 on 2026-12-05.)
- Look for `SCRIPT ERROR`, `Parse Error`, `ERROR:` lines in the output. Report them honestly.
- A clean headless run means "parses and loads", not "plays correctly". Gameplay and feel still need the owner's test in the editor.

### Speed band bot (side view; run after every side-view speed/tuning change)
```
& $G --headless --path D:\DriftSignalGodot --fixed-fps 60 --script res://tests/speed_band_bot.gd    # ~1 s
```
- Per band, from a standstill: reach the band and hold it, with human key timing; PASS when `required_successes` tries hold `hold_pass_seconds` without a break. Also prints the full-brake distance from 100 km/h. Exit code 0 = all pass.
- Numbers: `resources/side_view/speed_band_bot_settings.tres` (game numbers: `resources/side_view/side_tuning.tres`). Log results in `Documentation/TUNING_NOTES.md`.
- Side-view sandbox scene: `res://scenes/side_view/side_street.tscn` (open, press F6). Base resolution 480×270, integer scaling, nearest filter (project settings).

### Signal lock bot and rule test (side view; run after a Signal Lock or signal data change)
```
& $G --headless --path D:\DriftSignalGodot --fixed-fps 60 --script res://tests/signal_lock_bot.gd    # drives the street, locks all signals
& $G --headless --path D:\DriftSignalGodot --script res://tests/signal_rules_test.gd                  # DSSignalRules checks
```
- Signal data (name, band, position, zone length, text): `resources/side_view/signals.tres` (`DSSignalSet` / `DSSignalData`). Clarity numbers and marker look: `side_tuning.tres`, group "Signal Lock".
- Every lock goes through `DSSignalManager.signal_locked(index, data)`; connect new lock effects there.

### Drift lock bot (old top-down car; run after a change to that car)
```
& $G --headless --path D:\DriftSignalGodot --fixed-fps 60 --script res://tests/drift_lock_bot.gd    # ~30 s
```
- `--fixed-fps 60` makes it run faster than real time with the same 1/60 s physics steps (checked 2026-12-06: identical results to a real-time run).
- Drives the test track with the real input actions like a keyboard player, with human timing (random reaction delay, minimum key press). Per band (SHALLOW / MID / DEEP), several tries each of three tests: **lock** (signal locks under the real Clarity rule within the time limit), **hold** (one drift stays in the band without a break for `hold_pass_seconds`; prints duration with slip mean/min/max and in-band share), **recover** (lift + countersteer, straight again within `recovery_limit_seconds`, no spin). PASS needs `required_successes` tries. Exit code 0 = all pass.
- Numbers: `resources/drift_bot_settings.tres`. Report the bot's lines before and after a tuning change in `Documentation/TUNING_NOTES.md`.
- It measures playability, not feel. Do not tune the car to please the bot alone; the owner's play test decides.

## Folder layout
- `scenes/` — `.tscn` scenes (car, test track, district, menus).
- `scripts/` — GDScript (`snake_case.gd`, `class_name` in PascalCase with `DS` prefix, e.g. `DSDriftDetector`).
- `resources/` — `.tres` tuning/data (vehicle tuning, signal data, music settings, HUD style).
- `audio/` — music stems, voice lines (prefer `.ogg` for Web size).
- `ui/` — HUD and menu scenes/themes.
- `fonts/` — font files (license-clean only; list them in the credits).
- `tests/` — headless test scripts (e.g. the drift lock bot). Not part of the game; exclude from exports when export presets are made.
- `assets/third_party/` — external art, one folder per pack; every pack listed in `ASSET_REGISTRY.md`. `_incoming/` (downloads before unpacking) is git-ignored.
- `Documentation/` — PORT_NOTES, TUNING_NOTES, ART_DIRECTION, AUDIO_PLAN (copied from the Unreal project; some text there still names Unreal assets).

## Architecture guidelines
- Small focused nodes/scripts over one big car script: e.g. car controller, drift detector, drift assist, signal zone, signal manager (autoload), music director, HUD.
- Pure logic (Clarity step, signal rules) in small static functions so it can be tested headless without a scene.
- Physics (decided in step 2, 2026-12-05): `DSCar` is a `CharacterBody3D` with its own planar two-axle tire model (`scripts/ds_car.gd`), not `VehicleBody3D`. Reason: predictable, cheap on Web, and every grip number sits in `resources/vehicle_tuning.tres`.
- **No drift assist / angle controller** (owner decision 2026-12-05): slip angle must come out of the tire physics. The Unreal "v7" controller that pulled the car to 15°/30°/50° is not ported. A light helper may be added later only if the owner asks.
- Web limits: keep draw calls, lights and shadows low; no heavy post-processing; Compatibility renderer features only. Audio on Web starts only after a user input.

## Color rule (from the original project)
- Signals in the world are whitish blue. Locked signals: electric blue ground ring.
- Menus: dark purple and electric blue, orange only as a UI accent (logo "//", selection arrow, ENTER hints).
- City light mostly electric blue with some soft pink/violet neon. HUD SPIN warning is soft pink.
- See `Documentation/ART_DIRECTION.md`.

## Source control
- Git, branch `main`, remote `https://github.com/yamurbby/DriftSignal.git`. No LFS for now.
- Never commit `.godot/` or export builds.
- Licensing: every external asset (audio, fonts, models) gets a line in a credits/asset list with source and license. No ripped game assets; no real car brand logos.
