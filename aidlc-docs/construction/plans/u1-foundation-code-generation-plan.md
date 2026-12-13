# U1 Foundation: Code Generation Plan

**This plan is the single source of truth for U1 code generation.** Steps run in order. Each step is marked [x] as soon as it is done.

## Unit context

| | |
|---|---|
| **Project type** | Greenfield, one Godot 4.8 project at the repository root, organised by feature (Application Design Q8) |
| **Workspace root** | `/home/user/ash-and-cinder` (application code at the root; documentation only in `aidlc-docs/`) |
| **Components** | SIM-01 GameSimulation, SIM-02 WorldState, SIM-14 SimEvents, DATA-01 base types, SVC-01 GameSession (loop and flow skeleton), SVC-02 InputService, SVC-03 SettingsService, SVC-04 SaveService (settings), SVC-05 Loc, VIEW-03 scaling, TOOL-01 SimTestHarness, TOOL-02 PbtLib, TOOL-03 AssetManifestCheck, plus the NFR design helpers (Fx, StateHasher, SaveCodec, SaveWriter, NodePool, FrameStats, DebugOverlay, ReplayRecorder, BugReporter) |
| **Depends on** | Nothing (first unit). Later units build on all of it |
| **Data owned** | Profile save file (`user://profile.save`, format version 1): settings only; `progression` empty |
| **Playable at end** | A box per joined player moving on a test floor, driven by a Deck, gamepad or keyboard, with green CI (no playtest gate) |

### Stories

| Story | Role in U1 | Done when |
|---|---|---|
| US-30 Gamepad, Steam Deck or keyboard | **Primary** | Steps 7, 12 (default layouts, device join, keyboard player) |
| US-39 Crisp pixel art on every screen | **Primary** | Step 12 (384x216, whole-number scale, frame) |
| US-31 Per-player remapping | Contributes (logic) | Step 7 (rebind with swap, fixed bindings, per-slot sets) |
| US-35 Hold instead of mash | Contributes (input side) | Step 7 |
| US-15 Responsive inputs | Contributes (fixed tick, same-frame input) | Steps 2, 11 |
| US-38 60 fps on Deck | Contributes (frame-time readout, tick benchmark) | Steps 13, 3 |
| US-41 Progress is saved | Contributes (settings persistence) | Step 9 |

### Interfaces fixed here for later units
- `GameSimulation.tick(inputs: Dictionary) -> TickResult` (inputs keyed by slot index 0 to 3), `get_state`, `snapshot`, `restore`, `state_hash`, `set_rules`, `set_player_assists`.
- `InputFrame` fields and bit layout; `GameAction` list; `Fx` fixed-point helper.
- `SettingsService.get_value / set_value / setting_changed`; `SaveService` envelope format v1 and the migration hook.
- `Loc.t(key, args)`; translation file `locale/strings.csv`.

### Reconciliations with earlier documents
- **Positions**: component-methods shows `Vector3`/`Rect2` in the sim; NFR Q3 chose fixed-point, so the sim uses `int` fields (`x`, `z`, `y` in 1/256 px) through `Fx`.
- **WorldState storage**: fighters are kept in a fixed-capacity array ordered by id (NFR Q3 pools) instead of a Dictionary; `players()` keeps the same meaning.
- **Tick loop and save file names**: NFR design was aligned with the functional design (one tick per physics step with `max_physics_steps_per_frame = 4`; `profile.save`, `.tmp`, `.bak`, `.damaged`).
- **Pbt API**: component-methods shows `Pbt.for_all(gens, property, runs, seed)`. Kept, with `PBT_SEED` and `PBT_RUNS` environment overrides (tech-stack §3.2).

---

## Folder layout created in U1

```
project.godot  export_presets.cfg  README.md  .gdlintrc  .gitignore
addons/gdUnit4/                 vendored test runner (v6.2.3)
assets/manifest.csv             asset list (TOOL-03)
core/app/                       main scene, AppFlow
core/sim/                       Fx, SimRng, InputFrame, SimEvent, TickResult, WorldState, GameSimulation, StateHasher, ...
core/view/                      ScreenScaler, Frame, TestFloor, NodePool
core/debug/                     FrameStats, DebugOverlay, ReplayRecorder, BugReporter
core/ui/                        U1 shell (title, join, pause)
data/                           base resource types; data/config/ tunables
input/                          GameAction, BindingSet, InputMapper, SlotManager (pure)
services/                       GameSession, InputService, SettingsService, SaveService, Loc; services/save/
locale/strings.csv              English text
tests/...                       mirrors the folders above; tests/tools/ (harness, PbtLib, generators); tests/golden/
tools/                          check scripts, ci_local.sh, replay.sh, update_golden.sh, godot-version.txt, requirements-ci.txt
.github/workflows/ci.yml
```

`input/` is a new feature folder (pure input logic, so it can be tested without devices); recorded in the code summary.

---

## Steps

### Step 1: Project structure setup
- [x] `project.godot`: name, main scene, Compatibility renderer, physics 60 ticks/s, `max_physics_steps_per_frame = 4`, jitter fix 0, default window 1280x800 resizable, stretch mode disabled (scaling is our own), default texture filter Nearest, vsync on, 60 fps cap, autoloads (Loc is a static class; autoloads: SettingsService, SaveService, InputService, GameSession), GDScript warnings per tech-stack §6, input map cleared of gameplay actions (built in code from bindings).
- [x] `.gitignore` additions (`.godot/`, `*.import` caches that Godot rebuilds, `export/`), `.gdlintrc`, `tools/godot-version.txt` (`4.8-stable`), `tools/requirements-ci.txt` (pinned gdtoolkit).
- [x] Vendor gdUnit4 v6.2.3 into `addons/gdUnit4/` and enable the plugin.
- [x] `export_presets.cfg`: `Linux Release` and `Linux Playtest` (adds the `playtest` feature tag), x86-64, embedded pck, export to `export/` (ignored by git).

### Step 2: Simulation core (SIM-01, SIM-02, SIM-14)
- [x] `core/sim/fx.gd` (`Fx`): `ONE = 256`, `from_px`, `to_px_floor`, `mul`, `div` (floor), `clampi`.
- [x] `core/sim/sim_rng.gd` (`SimRng`): PCG32 on 64-bit ints with explicit masking; `next_u32`, `range_i`, `get_state`/`set_state`.
- [x] `core/sim/input_frame.gd` (`InputFrame`): `dir_x`, `dir_z`, `held`, `pressed`, `released`; `to_packed() -> int` / `from_packed(int)`; button bit constants from `GameAction`.
- [x] `core/sim/sim_event.gd`, `core/sim/tick_result.gd`, `core/sim/player_assists.gd` (stub fields for U2/U3).
- [x] `core/sim/sim_entity.gd` (U1 stand-in entity: player test box or stress-scene drifter; id, slot, x, z, vx, vz), `core/sim/u64.gd` (unsigned 64-bit maths for PCG32 without signed overflow), `core/sim/world_state.gd` (tick, rng, fixed-capacity entity array, bounds in fixed point, `players()`, `duplicate_deep()`), `core/sim/snapshot.gd`.
- [x] `core/sim/sim_config.gd` (Resource: box speed, floor bounds in px, capacities), `data/config/sim_config.tres`.
- [x] `core/sim/state_hasher.gd` (FNV-1a 64 over a canonical int sequence).
- [x] `core/sim/game_simulation.gd`: spawns one box per joined slot, moves by `dir_x`/`dir_z` at the configured speed (diagonals move at full speed on both axes, as is usual in the genre; tuned in U2), clamps to bounds, emits `box_moved`-style events only when a box hits a bound; `snapshot`, `restore`, `state_hash`, `set_rules`, `set_player_assists`, `add_player`/`remove_player`.

### Step 3: Simulation tests
- [x] Example tests: Fx rounding of negatives, known PCG32 sequence for a fixed seed, box movement and clamping, snapshot independence (BR-DET-05).
- [x] Property tests (PbtLib): **P4** snapshot/restore round-trip, **P5** same seed and inputs give equal hashes every tick, **P11** SimRng range and repeatability; packed InputFrame round-trip.
- [x] Benchmark test: median tick of the synthetic stress setup (4 players plus 40 stand-in entities) under 2 ms on CI (U1-NFR-PRF-02).

### Step 4: Data base types (DATA-01)
- [x] `data/defs/game_defs.gd`, `data/defs/stage_data.gd` (minimal fields: id, floor bounds, capacities), base `Resource` scripts that later units extend; `data/stages/test_floor.tres`.

### Step 5: PbtLib (TOOL-02)
- [x] `tests/tools/pbt/pbt.gd` (`Pbt.for_all`), `gen.gd` (choice-recording generators: `int_range`, `bool`, `one_of`, `array_of`, `record`, `map`, `filter`), `pbt_random.gd` (own PCG32), `shrinker.gd` (shrinks the recorded choices: delete runs, reduce values towards their minimum), result printing with seed and shrunk input; `PBT_SEED`, `PBT_RUNS` env overrides; shrink limit 1 000 steps.
- [x] `tests/tools/pbt/generators/`: `input_gen.gd` (InputFrame streams) and `window_gen.gd` here; `rebind_gen.gd` in Step 7, `settings_gen.gd` (set_value sequences, valid and invalid) in Step 8, `profile_gen.gd` and `damage_gen.gd` (byte changes) in Step 9, because each needs the classes its step creates.
- [x] Self-tests: a known false property shrinks to its known minimum; the same seed gives the same cases; seed is printed.

### Step 6: SimTestHarness (TOOL-01)
- [x] `tests/tools/sim_test_harness.gd`: `run(sim, script, ticks)`, `assert_deterministic(make_sim, script, ticks)`; `tests/tools/input_script.gd` (scripted inputs per slot).

### Step 7: Input (SVC-02, US-30, US-31, US-35)
- [x] `input/game_action.gd`: actions, bit flags, fixed bindings, menu actions.
- [x] `input/rebind_result.gd`, `input/device_ref.gd`, `input/button_names.gd` (prompt labels per pad family), `input/input_config.gd` + `data/config/input_config.tres`; `input/binding_set.gd`: defaults for keyboard and pad (domain-entities §4), `rebind` with swap (BR-INP-05), fixed bindings protected (BR-INP-07), to/from save data.
- [x] `input/input_mapper.gd` (pure): radial dead zone 0.3 and 8-way quantise (BR-INP-03), edge detection (BR-INP-04), hold-instead-of-mash pulses every 8 ticks for LIGHT only (BR-INP-08); tunables in `data/config/input_config.tres`.
- [x] `input/slot_manager.gd` (pure): 4 slots, join (one keyboard only, lowest empty slot), disconnect, reconnect to lowest disconnected slot (BR-INP-01, 02).
- [x] `services/input_service.gd` (autoload): reads Godot `Input` for each slot's device only (BR-INP-06), handles `joy_connection_changed`, emits `device_joined`, `slot_disconnected`; `sample(slot) -> InputFrame`; `rebind`; glyph family from the pad's model (prompt textures arrive with art in U3; U1 returns a translated button name).
- [x] Tests: default layouts (example), keyboard refusal, per-device isolation, **P7** rebind invariants (stateful sequence), **P8** edge rules, **P9** mash pulses, dead-zone and 8-way examples, join/disconnect/reconnect sequences.

### Step 8: Settings (SVC-03)
- [x] `services/settings/settings_schema.gd`: the 21 keys with scope, type, default, allowed values (domain-entities §2).
- [x] `services/settings/settings_model.gd` (pure): `get_value`, `set_value` validation (BR-SET-01), per-slot keys (BR-SET-02), to/from save data, `player_assists(slot)`.
- [x] `services/settings_service.gd` (autoload): wraps the model, `setting_changed`, applies presentation settings at once (audio bus volumes, fullscreen, vsync; BR-SET-03), passes rule settings to the sim through GameSession (BR-SET-04), debounced save at most once per second plus on quit (BR-SAVE-05).
- [x] Tests: **P6** values always valid, per-slot isolation, rule settings flagged for the sim (delivery to the sim next tick is tested with GameSession in Step 11), debounce timing (with an injected clock in the test); `settings_gen.gd` generator.

### Step 9: Save (SVC-04, US-41)
- [x] `services/save/save_codec.gd` (pure): `encode(profile) -> PackedByteArray` (canonical JSON, sorted keys, SHA-256), `decode(bytes) -> SaveLoadResult` (magic, JSON, checksum, version, migrations, value repair; JSON only, never `str_to_var`), migration table (v1 has none; hook tested with a fake v0).
- [x] `services/save/save_writer.gd`: temp, flush, backup, rename; `services/save/save_fs.gd` is the injectable file-system seam so failure at each step can be tested (`tests/services/fake_save_fs.gd`).
- [x] `services/save/profile_data.gd`, `services/save/save_load_result.gd`.
- [x] `services/save_service.gd` (autoload): load order main, bak, defaults; damaged copy (BR-SAVE-07, 08); notice key; saving indicator signal (shown at least 0.5 s); write failure keeps the old file and raises a notice.
- [x] Tests: **P1** round-trip, **P2** random byte damage gives `DAMAGED` and never crashes, **P3** migration idempotence; examples for missing, too new, damaged-with-good-backup, failure injected at each write step (U1-NFR-REL-01), save under 50 ms.

### Step 10: Localisation (SVC-05)
- [x] `locale/strings.csv` (keys plus `en`), kept as plain text (import mode "keep") and loaded into Godot's TranslationServer by Loc at boot; `services/loc.gd` (`Loc.t`). All U1 shell text uses keys (BR-SET-05).

### Step 11: GameSession and app flow (SVC-01)
- [x] `core/app/app_flow.gd` (pure state machine: BOOT, TITLE, JOIN, PLAYING, PAUSED with reasons; BR-FLOW-01 to 03).
- [x] `services/game_session.gd` (autoload): one sim tick per `_physics_process` while PLAYING (BR-LOOP-01); samples input for active slots in the same frame (U1-NFR-PRF-04); focus loss and Deck suspend pause (BR-FLOW-02); disconnect pause; signals `flow_changed`, `sim_events`; hands rules and assists to the sim; feeds ReplayRecorder and FrameStats when present.
- [x] Tests: flow transitions, no ticks outside PLAYING, resume only when no slot is disconnected, catch-up cap set in project settings.

### Step 12: Front end (VIEW-03 scaling, US-39, US-30)
- [x] `core/view/screen_scale.gd` (pure: scale and layout from window size, BR-VID-01) and `core/view/screen_scaler.gd` (on ScreenRoot).
- [x] `core/view/frame.gd` (class `ViewFrame`): placeholder decorative frame drawn in code at the same scale (BR-VID-02).
- [x] `core/view/test_floor.gd` (class `TestFloorView`): floor band and one box per active slot, each labelled P1 to P4 as well as coloured (tags drawn at screen resolution by `core/view/player_tags.gd` on TextLayer, BR-VID-03); positions from `Fx.to_px_floor` (PAT-PRF-02).
- [x] `core/view/node_pool.gd` (pool with priority take-back; used from U2, tested now).
- [x] `core/ui/shell_ui.tscn` + scripts: Title (with save notice), Join (P1 to P4 panels, keyboard refused message), Pause (player and disconnect variants).
- [x] `core/app/main.tscn` and `main.gd`: the scene tree from frontend-components.md.
- [x] Tests: **P10** scaling property, table examples (Deck 3x with 64/76 margins, 1080p 5x, 1440p 6x, 4K 10x), NodePool take-back, scene smoke test (boot to title, join a simulated keyboard and pad, move, pause).

### Step 13: Debug and playtest tools
- [x] `core/debug/frame_stats.gd` (5-minute ring buffer, CSV export with memory monitors).
- [x] `core/debug/debug_overlay.tscn`/`.gd`: F3 or Back+Start for 1 s; frame and tick times, input per slot, hash once a second; removed unless `playtest` tag or debug build (BR-DBG-01).
- [x] `core/debug/replay_recorder.gd`: 10-minute packed input ring buffer, snapshot every 60 s; rule changes recorded; replay JSON writes 64-bit values as strings; `WorldState.from_canonical` added to rebuild snapshots.
- [x] `core/debug/bug_reporter.gd`: F8 or Back+LB for 1 s writes the bug-report folder (the overlay owns FrameStats, ReplayRecorder and BugReporter and registers with `GameSession.tick_observers`; F9 writes the frame-time CSV); `session.lock` unclean-exit check.
- [x] Tests: ring buffer sizes and wrap, replay from a report reproduces the hash, overlay absent without the tag.

### Step 14: Golden replay
- [x] `tests/golden/u1_boxes.replay.json` (seed, inputs) and expected hashes every 60 ticks; `tests/core/sim/test_golden_replay.gd` prints the first differing tick; `tools/update_golden.sh`; `tools/replay.sh`. The golden file uses the bug-report replay format (one format for both), generated by `tools/make_golden.gd`; `tools/replay_cli.gd` backs `replay.sh`.

### Step 15: Check scripts and asset manifest (TOOL-03)
- [x] `tools/check_sim_purity.py` (banned words in `*/sim/**`), `tools/check_player_text.py` (literal player text in `core/ui/` and scenes), `tools/check_binary_resources.py`, `tools/check_warning_settings.py`, `tools/check_export_size.py`, `tools/check_asset_manifest.py`; Python `unittest` tests in `tools/tests/`; shared helpers in `tools/checks_common.py`. The purity check allows integer vectors (`Vector2i`) and bans the float ones.
- [x] `assets/manifest.csv` with columns path, source, licence, approval status, approved on; first entries for gdUnit4 and the code-drawn placeholders.

### Step 16: CI
- [x] `.github/workflows/ci.yml` with jobs `checks`, `test` (cached Godot, headless import, gdUnit4 with JUnit report, seed logged, any engine error or warning fails), `export` (on `u*-done` tags or manual run; cached templates; size check; artefact upload).
- [x] `tools/ci_local.sh` running the same commands (steps `checks`, `test`, `export`, `fetch-godot`, `fetch-templates`; CI calls it, so CI and local runs match).

### Step 17: Run everything here
- [x] Download Godot 4.8-stable (and export templates) into this session's tool cache (not the repo), run `tools/ci_local.sh`, fix every failure and warning, export the Linux playtest build once to check the presets and size.

### Step 18: Documentation
- [ ] `README.md`: what the project is, how to install Godot 4.8 and the tools, run the game, run tests (`PBT_SEED`), make a bug report, export.
- [ ] `aidlc-docs/construction/u1-foundation/code/code-summary.md`: files created, how each business rule and NFR is met, test list (example vs property), story status, manual checks left for you on the Deck (U1-NFR-USE-01, REL-03, PRF-05/06/08 baselines).

---

## Scope estimate
About 70 source files (around 45 GDScript in the game, 25 tests and tools), plus the vendored gdUnit4. Manual checks on a real Steam Deck are listed in the code summary for you; this cloud session cannot run a Deck.
