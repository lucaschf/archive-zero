# Archive Zero (Arquivo Zero)

2D side-scrolling action/stealth game. Protagonist Kaia Voss infiltrates the ruined city of Halden to reach Archive Zero and expose the Concord. Full design: `docs/game_plan.md`.

## Working with Lucas

- Talk to Lucas in **Brazilian Portuguese**, short and direct. He does not want step-by-step narration, only results, blockers and decisions he needs to make.
- Work autonomously. Only stop for: a destructive or irreversible action, a design decision not covered in `docs/game_plan.md`, or something only he can do (install software, log in, generate art in Gemini).
- He generates all art in Gemini. Never generate or paint sprites yourself; if art is missing or broken, write the exact Gemini prompt for him (see "Art requests").

## Language rules

| What | Language |
| --- | --- |
| Code, identifiers, file and folder names, asset names, node names, signals | English |
| Comments, docstrings, commit messages, PR descriptions, `CLAUDE.md`, `docs/` | English |
| Player-facing text | **Never hard-coded.** Translation keys in `locale/strings.csv`, columns `en` and `pt_BR` |
| Conversation with Lucas | Portuguese |

Every new player-facing string gets a key (UPPER_SNAKE_CASE, prefixed by area: `MENU_`, `HUD_`, `DLG_<SPEAKER>_<SCENE>_<NN>`, `LOG_`, `ACTn_`) with both `en` and `pt_BR` filled in. English is the source text; Portuguese is a natural translation, not literal.

## Glossary (use these names everywhere)

| Concept | English (code + en) | Portuguese (pt_BR) |
| --- | --- | --- |
| Game | Archive Zero | Arquivo Zero |
| Protagonist | Kaia Voss | Kaia Voss |
| Regime | the Concord | a Concordata |
| Region | the Iron Belt | a Faixa de Ferro |
| Ruined city | Halden | Halden |
| Secret archive | Archive Zero | Arquivo Zero |
| Radio contact | Echo | Eco |
| The disaster | the Collapse | o Colapso |
| Bosses | Hauler, Swarm, Enforcer, Warden | Carregador, Enxame, Executor, Guardião |

## Tech stack

- **Godot 4.x**, 2D, GDScript with static typing (`var speed: float = 200.0`, typed function signatures).
- Base resolution **1920×1080**, stretch mode `canvas_items`, aspect `expand`. Kaia standing = 256 px.
- Localization: Godot CSV import of `locale/strings.csv` (`en`, `pt_BR`), language switch in Settings, saved in `user://settings.cfg`. Default locale = OS locale if `pt*`, else `en`.
- Python 3.11+ for the art pipeline (`requirements.txt`).

## Repository layout

```
art/
  manifest.json            # every Gemini sheet -> named animations, pivots, status
  source/characters/<char>/ # untouched Gemini images (never edit, never commit derived files here)
assets/                    # generated + imported game assets (res://assets)
  sprites/characters/<char>/<sheet>/<sheet>_sheet.png + <sheet>.anims.json
locale/strings.csv
scenes/                    # .tscn (player/, enemies/, levels/, ui/)
scripts/                   # .gd mirrored by feature
tools/                     # sprite_pack.py, pack_all.py, Godot import tools, capture tools
docs/game_plan.md
```

Naming: `snake_case` for files and folders, `PascalCase` for node names and `class_name`, `snake_case` for functions and variables, `UPPER_SNAKE_CASE` for constants and translation keys.

## Art pipeline

1. Lucas drops a Gemini image into `art/source/characters/<char>/` with an English name (`<char>_<action>.png`).
2. Add or update its entry in `art/manifest.json` (expected frame count, animations with frame indexes, fps, loop, pivot, status).
3. Run `python tools/pack_all.py` (or `--only <sheet>`). It keys out the green, crops each figure by its own mask, scales by head size so the character matches across sheets, aligns feet on a shared baseline, and writes the sheet + `.anims.json`. Any WARNING must be looked at: open the `_preview.png` and the `.gif`.
4. The Godot importer (`tools/build_spriteframes.gd`) turns every `.anims.json` into one `SpriteFrames` resource per character (`assets/sprites/characters/<char>/<char>_frames.tres`). Animations with `"pivot": "hands"` get an offset so the hands, not the feet, stay fixed. `"pivot": "source"` keeps each frame at the height Gemini drew it (climbs), and an optional `"y_adjust"` list (px, negative = up) fixes frames Gemini placed at the wrong height.
5. Environments (`art/source/environments/<env>/`, manifest `"environments"`): `tools/env_pack.py` slices tile sheets into a 128 px atlas (seamless where asked) and turns parallax images into keyed, horizontally seamless layers; `tools/build_tileset.gd` builds the TileSet (opaque tiles = full collision, platform tiles = one-way strip on top). Level geometry is made of whole hand-painted pieces, not generic tiles: `"type": "sprites"` sheets (platform slabs, wall sections, props) are cut into one PNG per piece; walkable pieces record their drawn top surface, and `tools/env_scenes.py` turns each into `scenes/levels/<env>/<piece>.tscn` (+ `_solid`) with the collider on that surface. `_solid` pieces carry a `ledge` Marker2D at each top corner (Kaia hangs and climbs up there); ladders are `Area2D` nodes in group `ladder` with a `Shape` child.
6. Sound effects: raw takes go in `art/source/audio/`, the chosen one in `assets/audio/sfx/`; play them through the `Sfx` autoload (`Sfx.play_at(stream, position, pitch)`).
7. Sheets with `"status": "redo"` are used as placeholders and listed in the session report.

### Level geometry rule: whole pieces, never tiles

Levels are built from whole hand-painted pieces placed as scenes, **not** from a tile grid. This applies even when a Gemini sheet is named `*_tiles`:

- Every new environment sheet goes in the manifest as `"type": "sprites"` (one PNG per piece, cut by its own mask), never `"type": "tiles"`. Do not slice art into 128 px cells, make it seamless, or add it to a TileSet.
- Platforms, floors, walls, columns and ladders are placed in the level as instances of `scenes/levels/<env>/<piece>.tscn` (`_solid` for blocking ones). Long floors are several pieces side by side or overlapping, not repeated tiles.
- The old `ruins_tiles` TileSet (`build_tileset.gd`) is legacy: do not extend it or use it in new levels.
- Interior slabs are drawn in front of the walls and are 372 px deep, so a storey (`STOREY` = 660) shows only 288 px of wall. Walls with doors or windows go in one row per storey, scaled to that headroom, with a pillar between rooms so different wallpapers never meet: `Level.apartment` (see `tools/levels/act1_level2.py`). Check with `capture_overview.gd`.

## Art requests (when something must be regenerated)

Write the prompt in English for Lucas to paste into Gemini. Every prompt ends with this block, unchanged:

```
STYLE LOCK: 2D side-scrolling action game sprite, hand-drawn cel-shaded comic art matching the attached reference exactly, realistic adult proportions (about 7.5 heads tall), clean dark brown outlines of uniform weight, 3-tone cel shading, light from top-left. Strict side view facing RIGHT, orthographic, no perspective. Background: solid flat pure green #00FF00, completely uniform, no texture, no gradient, no floor, no cast shadow, no glow or halo around the outline. No text, no labels, no grid lines, no frame numbers. Crisp edges.
```

Rules: one animation per image, at most 8 frames, wide gaps between figures, always facing right (mirroring happens in game), no green on any character, attach the character's model sheet. Common Gemini errors to check: mechanical arm switching sides (Kaia's mechanical arm is her LEFT), holster disappearing, front leg swapping between frames, scarf length changing, props/walls drawn when told not to.

## Verification loop (do this, don't ask Lucas to check)

- After code changes: run Godot headless (`godot --headless --path . --import` then the test/capture scene) and fix every error and warning.
- For anything visual: render captures with the capture tool into `captures/` and look at them yourself before reporting. Compare against the previews in `assets/sprites/...`.
- Commit at each working milestone. Never commit `captures/` or pipeline debug output.

## Git workflow

- Never commit straight to `main`. Each change starts on a feature branch from an up-to-date `main` (`feat/<topic>`, `fix/<topic>`, `chore/<topic>`, `docs/<topic>`, `ci/<topic>`), and ends with a pull request to `main` (`gh pr create`). Merge only after Lucas approves; release tags `vX.Y.Z` go on `main` after the merge.
- Commit messages follow Conventional Commits: `<type>(<optional scope>): <summary>` in English, imperative, lower case, no final period. Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`; `!` or a `BREAKING CHANGE:` footer for breaking changes. Scopes used here: `player`, `enemies`, `levels`, `art`, `ui`, `audio`, `build`, `site`. The body explains why.
- Commit identity for this repo is `Lucas Cristovam <15016387+lucaschf@users.noreply.github.com>` (set in the repo's local git config). The global git email belongs to another GitHub account: never commit with it here.

### Commands (Windows)

Godot 4.8 lives at `C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe` (`$G` below); Python at `.venv\Scripts\python`.

```
.venv/Scripts/python tools/pack_all.py                                   # sheets + .anims.json
$G --headless --path . --import                                          # import assets / translations
$G --headless --path . --script res://tools/build_spriteframes.gd        # <char>_frames.tres (deterministic)
.venv/Scripts/python tools/env_pack.py                                   # environment tiles + parallax layers (manifest "environments")
.venv/Scripts/python tools/env_scenes.py                                # platform piece scenes from environment.json
.venv/Scripts/python tools/vfx_pack.py                                  # VFX sheets (manifest "vfx") -> assets/vfx/<item>.png
.venv/Scripts/python tools/radio_sfx.py                                 # synthesized radio SFX -> art/source/audio/radio + assets/audio/sfx
.venv/Scripts/python tools/pickup_sfx.py                                # synthesized ammo/medkit pickup SFX -> art/source/audio/sfx + assets/audio/sfx
.venv/Scripts/python tools/grenade_sfx.py                               # synthesized grenade SFX (pin, throw, bounce, explosion, pickup) -> assets/audio/sfx
.venv/Scripts/python tools/boss_sfx.py                                  # synthesized Hauler fight SFX (container crash, slam, steps, ricochet, core hit) -> assets/audio/sfx
.venv/Scripts/python tools/music_synth.py                               # synthesized music (intro theme, Act I ambient) -> assets/audio/music
$G --headless --path . --script res://tools/build_tileset.gd             # <env>_tileset.tres with collision (deterministic)
$G --headless --path . --export-release "Windows Desktop" build/windows/ArchiveZero.exe   # Windows build (templates in %APPDATA%\Godot\export_templates)
$G --headless --path . --export-release "Web" build/web/index.html                       # browser build (single-threaded: works on GitHub Pages, no special headers)
$G --headless --path . --export-debug "Android" build/android/ArchiveZero.apk             # debug-signed APK; JDK 17 in C:\Tools\jdk-17, SDK in C:\Tools\android-sdk (build-tools 36.1.0, platform 36), set in Godot editor settings
$G --headless --path . --script res://tools/test_kaia.gd                 # state machine test, exit 1 on failure
$G --headless --path . --script res://tools/test_soldier.gd              # soldier AI test (patrol, alarm, takedown...)
$G --headless --path . --script res://tools/test_level.gd                # Act I level 1: route, pickups, checkpoints, respawn, exit
$G --headless --path . --script res://tools/test_grenade.gd              # grenades: aim, meter, range, throw, blast, noise, pickup, carry-over
$G --headless --path . --script res://tools/test_boss.gd                 # Act I level 3 and the Hauler fight (cranes, core, phases, win)
$G --path . --script res://tools/capture.gd --position -4000,0 --resolution 1920x1080   # captures + metrics
$G --path . --script res://tools/capture_level.gd --position -4000,0 --resolution 1920x1080   # screenshots along Act I levels 1-3 and the Hauler fight (`-- 3` = level 3 only, `-- grenade` = grenade throw)
$G --path . --script res://tools/capture_overview.gd --position -4000,0 --resolution 1920x1080   # zoomed-out shots of every Act I level, no HUD, to check how the pieces line up (`-- 2` = level 2 only)
$G --headless --path . --script res://tools/setup_input_map.gd           # rewrite input actions in project.godot
```

Publishing: the repo is `lucaschf/archive-zero` (remote via the `github-lucaschf` SSH host alias). Every push to `main` rebuilds the web version and publishes https://lucaschf.github.io/archive-zero/ (landing page in `site/`, game under `/play`). Pushing a tag `vX.Y.Z` also builds the .exe and .apk into a GitHub release, which the site's download buttons point to.

Tool scripts in `tools/*.gd` are thin bootstraps that load `tools/runners/*`: game scripts use autoload names (`Alarm`, `Settings`) that the `--script` main loop cannot compile against.
The capture tool cannot run with `--headless` (the dummy renderer draws nothing), so it opens an off-screen window instead.

## Game rules already decided

- Ammo-limited pistol; unlimited melee with the mechanical arm; up to 3 grenades (hold to aim, release to throw; see `docs/game_plan.md`).
- Dark niches (open doorways, alcoves): up hides Kaia from every soldier while she keeps still, unless one sees her step in (see `docs/game_plan.md`).
- Hybrid stealth: if a soldier sees Kaia he enters combat and, unless taken down within ~5 s, raises the alarm and calls reinforcements. Breaking line of sight -> enemy searches, then returns to patrol. Silent takedown from behind.
- Story delivered through radio dialogue with portraits, terminals/logs, wall graffiti, and 6 still illustrations between acts. No new animations just for story.
