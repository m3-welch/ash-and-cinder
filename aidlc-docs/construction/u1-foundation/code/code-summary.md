# U1 Foundation: Code Summary

**Plan**: `aidlc-docs/construction/plans/u1-foundation-code-generation-plan.md` (all 18 steps done)
**Branch**: `claude/confident-pasteur-ioj4ii`
**Result in this session**: 131 gdUnit4 tests pass (0 errors, 0 failures, no engine errors or warnings in the log, about 11 s). 17 Python tests for the check scripts pass. Every repository check passes. 87 scripts compile, with warnings treated as errors. The Linux playtest export builds (72.4 MB) and starts cleanly.

---

## 1. Files Created

All files are new (greenfield). Application code is at the repository root; only this summary is in `aidlc-docs/`.

| Area | Files |
|---|---|
| Project | `project.godot`, `export_presets.cfg`, `.gitignore`, `.gdlintrc`, `README.md`, `assets/manifest.csv` |
| Simulation `core/sim/` | `fx.gd`, `u64.gd`, `sim_rng.gd`, `input_frame.gd`, `sim_event.gd`, `tick_result.gd`, `player_assists.gd`, `sim_entity.gd`, `world_state.gd`, `snapshot.gd`, `state_hasher.gd`, `sim_config.gd`, `game_simulation.gd` |
| Data `data/` | `defs/game_defs.gd`, `defs/stage_data.gd`, `config/sim_config.tres`, `config/input_config.tres`, `stages/test_floor.tres`, `stages/stress_floor.tres` |
| Input `input/` | `game_action.gd`, `rebind_result.gd`, `binding_set.gd`, `input_config.gd`, `input_mapper.gd`, `device_ref.gd`, `slot_manager.gd`, `button_names.gd` |
| Services `services/` | `game_session.gd`, `input_service.gd`, `settings_service.gd`, `settings/settings_schema.gd`, `settings/settings_model.gd`, `save_service.gd`, `save/profile_data.gd`, `save/save_load_result.gd`, `save/save_codec.gd`, `save/save_fs.gd`, `save/save_writer.gd`, `loc.gd` |
| App, view and UI | `core/app/app_flow.gd`, `core/app/main.gd`, `core/app/main.tscn`, `core/view/screen_scale.gd`, `core/view/screen_scaler.gd`, `core/view/frame.gd`, `core/view/test_floor.gd`, `core/view/player_tags.gd`, `core/view/node_pool.gd`, `core/ui/shell_ui.gd`, `core/ui/shell_ui.tscn` |
| Playtest tools `core/debug/` | `frame_stats.gd`, `replay_recorder.gd`, `bug_reporter.gd`, `debug_overlay.gd`, `debug_overlay.tscn` |
| Text | `locale/strings.csv` (25 keys, English), `locale/strings.csv.import` (kept as plain text) |
| Test tools `tests/tools/` | `pbt/` (`pbt.gd`, `gen.gd`, `pbt_source.gd`, `pbt_result.gd`, `pbt_test_suite.gd`), `pbt/generators/` (`input_gen`, `window_gen`, `rebind_gen`, `settings_gen`, `profile_gen`, `damage_gen`), `sim_test_harness.gd`, `input_script.gd` |
| Tests | 22 suites under `tests/` mirroring the folders above; `tests/golden/u1_boxes.replay.json`; `tests/services/fake_save_fs.gd` |
| Tools `tools/` | `run_tests.sh`, `ci_local.sh`, `check_scripts.gd` and `check_scripts.tscn`, `make_golden.gd`, `update_golden.sh`, `replay_cli.gd`, `replay.sh`, the check scripts listed in §2.11, `checks_common.py`, `tests/test_checks.py`, `godot-version.txt`, `requirements-ci.txt` |
| CI | `.github/workflows/ci.yml` |
| Vendored | `addons/gdUnit4/` (v6.2.3, MIT) |

---

## 2. How the Rules and Requirements Are Met

### 2.1 Loop and app flow (BR-LOOP, BR-FLOW, U1-NFR-PRF-03, PRF-04)

- `GameSession._physics_process` runs one `GameSimulation.tick` per physics step, only while `AppFlow` is in PLAYING (BR-LOOP-01, BR-FLOW-01).
- `project.godot` sets 60 ticks per second, `max_physics_steps_per_frame = 4` and jitter fix 0 (BR-LOOP-02).
- Input for every active slot is sampled in the same step that uses it (PRF-04).
- Losing focus or a Deck suspend pauses play (BR-FLOW-02). A disconnect pauses too. Resume is refused while any slot is disconnected (BR-FLOW-03).

### 2.2 Input (BR-INP-01 to 10)

- `SlotManager` handles the 4 slots, one keyboard player, the lowest free slot, and reconnecting to the lowest disconnected slot.
- `InputMapper` provides:
  - the radial dead zone (0.3) and 8-way quantising;
  - pressed and released edges;
  - hold-instead-of-mash pulses for LIGHT only, every 8 ticks.
- Pad movement uses the d-pad or the stick, combined.
- `BindingSet` holds the default layouts, rebinding with swap, and the fixed Start/Esc bindings.
- `InputService` reads each slot's own device only (BR-INP-06). It turns key and pad events into the fixed menu actions.

### 2.3 Settings (BR-SET-01 to 05)

- `SettingsSchema` defines the 21 settings, each with a scope, type, default and allowed values.
- `SettingsModel` refuses invalid values.
- Presentation settings apply at once.
- Rule settings reach the simulation only through `set_rules` and `set_player_assists`, from the next tick.
- All player-facing text goes through `Loc.t`. `check_player_text.py` enforces this.

### 2.4 Save (BR-SAVE-01 to 09, U1-NFR-REL-01, REL-02, REL-05, SEC-01 to 03, PRF-09)

- **Format**: an envelope holding magic, version, a SHA-256 checksum and canonical JSON.
- **Writing**: `SaveWriter` writes a temp file, flushes it, keeps a backup, then renames.
- **Load order**: main file, then backup, then defaults. A damaged or too-new file is kept as `.damaged`, with a notice on the title screen.
- **Migrations and repair**: there is a migration table, and bad values are repaired one by one.
- **Parsing**: JSON only, never `str_to_var`. Every path stays under `user://`.
- **When it saves**: at most once per second, plus on quit. The saving indicator stays up for at least 0.5 s.

### 2.5 Determinism (BR-DET-01 to 05, U1-NFR-DET-01 to 05)

- **Numbers and randomness**:
  - fixed-point ints at 1/256 px (`Fx`);
  - PCG32 (`SimRng`) built on 16-bit limb maths, so signed 64-bit overflow never happens;
  - entities in a fixed array in id order.
- **Hashing and snapshots**: `StateHasher` hashes a canonical int sequence. Snapshots are deep copies.
- **Checks**:
  - `check_sim_purity.py` bans floats, float vectors, clocks, OS, Input, nodes and global random functions in every `sim/` folder.
  - The golden replay checks 20 hashes plus the final hash on every CI run.

### 2.6 Scaling and front end (BR-VID-01 to 03, U1-NFR-USE-02, USE-03)

- `ScreenScale` takes the largest whole-number scale that fits, centres the game area, and uses Nearest filtering.
- The game draws into a 384x216 SubViewport, stretched by `stretch_shrink`.
- `ViewFrame` fills the rest of the window at the same scale.
- Text (P1 to P4 tags, menus) is drawn at screen resolution.

Screenshots taken at 1280x800 under a virtual display confirm the following:

- scale 3x, game area 1152x648 at 64/76;
- the title, join, play and pause screens.

### 2.7 Playtest tools (BR-DBG-01, PAT-PRF-06, PAT-RES-04, U1-NFR-PRF-01, PRF-05, PRF-06, TST-05)

`DebugOverlay` is in `main.tscn`. In a build without the `playtest` tag that isn't a debug build, it removes itself at start-up. Otherwise:

- **Wiring**: it owns `FrameStats`, `ReplayRecorder` and `BugReporter`, and registers itself in `GameSession.tick_observers`.
- **Overlay**: F3, or Back+Start held for 1 s, shows the average and worst of the last 120 frames and ticks, each slot's input, and the state hash once a second.
- **Bug report**: F8, or Back+LB held for 1 s, writes the report folder: replay, last 2,000 log lines, settings, screenshot, version and commit.
- **Frame times**: F9 writes the 5-minute frame-time CSV, with static and video memory per frame (PRF-01, PRF-06).
- **Launch time**: the time from launch to the title is logged (PRF-05).
- **Unclean exit**: `session.lock` detects one, and a report including the previous log is offered.

### 2.8 Pools (PAT-PRF-03)

- `WorldState` uses a fixed-capacity entity array; running out emits `pool_full`.
- `NodePool` makes its view nodes up front. When it is full, it takes back the oldest node of the lowest priority. Actor nodes (`NEVER_TAKE`) are never taken back.
- U1 draws its boxes in one `_draw` call, so no nodes are created during play. `NodePool` is used from U2.

### 2.9 Maintainability (U1-NFR-MNT-01 to 05)

- **Typing**: strict typed GDScript with warnings treated as errors (§4 lists the exact levels). `check_warning_settings.py` stops anyone loosening them.
- **Format and lint**: gdformat and gdlint must be clean.
- **Text resources**: scenes and resources are text only (`check_binary_resources.py`).
- **Data**: tunables live in `data/config/*.tres`.

### 2.10 Size and assets (U1-NFR-PRF-07)

- The playtest export is 72.4 MB, under the 500 MB limit (`check_export_size.py`).
- `assets/manifest.csv` lists gdUnit4 and the placeholder art drawn in code. `check_asset_manifest.py` fails on any unlisted or unapproved asset.

### 2.11 Check scripts

| Script | What it checks |
|---|---|
| `check_sim_purity.py` | Simulation code stays pure (BR-DET-01) |
| `check_player_text.py` | No literal player text in UI code or scenes (BR-SET-05) |
| `check_binary_resources.py` | Scenes and resources are text |
| `check_warning_settings.py` | The strict warning levels in `project.godot` |
| `check_export_size.py` | Export under 500 MB |
| `check_asset_manifest.py` | Every asset listed and approved |

---

## 3. Tests

### 3.1 Property tests (PBT extension, Partial: rules 02, 03, 07, 08, 09 are blocking)

| Property | What it states | Suite | Rule |
|---|---|---|---|
| P1 | `decode(encode(p)) == p` | `tests/services/test_save.gd` | PBT-02 round-trip |
| P2 | Any byte damage gives DAMAGED and never crashes or loads changed data | `test_save.gd` | PBT-03 invariant |
| P3 | Migration is idempotent on current files | `test_save.gd` | PBT-03 |
| P4 | Snapshot, restore and replay reproduce the hashes | `tests/core/sim/test_sim_properties.gd` | PBT-02 |
| P5 | Same seed and inputs give equal hashes every tick | `test_sim_properties.gd` | PBT-03 |
| P6 | Settings stay valid after any set sequence | `tests/services/test_settings.gd` | PBT-03 |
| P7 | Rebind invariants after any sequence (stateful) | `tests/input/test_binding_set.gd` | PBT-03 |
| P8 | Edge rules for pressed and released | `tests/input/test_input_mapper.gd` | PBT-03 |
| P9 | Mash pulses only while held, at most one per interval | `test_input_mapper.gd` | PBT-03 |
| P10 | Scaling: at least 1, fits, largest, centred | `tests/core/view/test_screen_scale.gd` | PBT-03 |
| P11 | `range_i` in range; same seed gives same sequence | `test_sim_properties.gd` | PBT-03 |
| Packing | `InputFrame` pack and unpack round-trip | `test_sim_properties.gd` | PBT-02 |

How the blocking PBT rules are met:

- **PBT-07 (generators)**: domain generators live in `tests/tools/pbt/generators/`. Integer generators favour edge values.
- **PBT-08 (shrinking and reproducibility)**:
  - generated choices are recorded, and shrinking deletes chunks and binary-searches values (limit 1,000 steps);
  - every run prints its seed, and `PBT_SEED` repeats a run;
  - CI uses a fresh seed each run and logs it.
- **PBT-09 (framework)**: PbtLib runs inside gdUnit4 test functions. Its self-tests in `tests/tools/pbt/test_pbt.gd` check shrinking to a known minimum and repeatability; those tests print "expected failure" lines on purpose.

### 3.2 Example tests (PBT-10)

Example tests cover the following:

- Fx rounding of negative numbers;
- the PCG32 reference values;
- box movement and clamping;
- default layouts;
- keyboard refusal;
- join, disconnect and reconnect;
- debounce timing;
- the save envelope format;
- each injected write failure;
- save under 50 ms;
- app-flow transitions;
- known screens (Deck 3x at 64/76, 1080p 5x, 1440p 6x, 4K 10x);
- NodePool take-back;
- replay wrap and JSON;
- the session lock;
- bug report contents;
- the scene smoke test (boot, join a keyboard and a pad, move, pause, resume).

The tick benchmark (4 players plus 40 entities, median under 2 ms) and the golden replay run on every CI push.

---

## 4. Deviations From the Plan and Earlier Documents

1. **Warning levels**: tech-stack §6 kept `inferred_declaration`, `return_value_discarded` and `integer_division` at Warning. The project sets:
   - `inferred_declaration` and `return_value_discarded` to **off**, because typed `:=` and ignored return values are normal in Godot and would flood the log;
   - `integer_division` to **Warning**, which still fails CI, because CI fails on any warning in the log.

   Fixed-point division goes through `Fx.floor_div` or shifts.
2. **`input/` folder**: pure input logic sits in a new top-level `input/` folder so it can be tested without devices.
3. **Generators**: each generator is written in the step that creates its classes, not all in Step 5.
4. **Classes added beyond the design**:
   - `SimEntity` (U1 stand-in entity) and `U64` (unsigned 64-bit maths for PCG32);
   - `WorldState.from_canonical`, for replays.
5. **Class names**: the frame class is `ViewFrame` and the floor view is `TestFloorView`, to avoid generic names. P1 to P4 tags are drawn by `PlayerTags` on the text layer, following BR-VID-03.
6. **One replay format**: the golden replay uses the bug-report format, so one player (`ReplayRecorder.play`) serves both. Replays always start from a snapshot (the start state or a periodic one). Rule changes are recorded, and 64-bit values are written as strings because JSON numbers are doubles.
7. **Debug tools in debug builds**: the overlay is also on in debug builds (editor runs and tests), as well as in `playtest` builds. Release exports have neither, so the overlay removes itself there.
8. **Launch setting option**: playtest builds accept `--set=<key>=<value>` at launch, because U1 has no settings menu.
9. **gdUnit4 instruction file removed**: `addons/gdUnit4/src/asserts/CLAUDE.md`, an instructions file shipped with gdUnit4, was removed from the vendored copy. It was third-party AI tooling text, not part of the test runner.
10. **CI action versions**: CI actions are pinned to major versions (`@v4`, `@v5`). Pinning to commit SHAs can be done when the repository's CI is first enabled.
11. **Sim purity scope**: integer vectors (`Vector2i`) are allowed in simulation code; the float types are banned.

---

## 5. Story Status

| Story | U1 status |
|---|---|
| US-30 Gamepad, Steam Deck or keyboard | Done for U1: joining, defaults, one keyboard player, per-device input. Deck check pending (§6) |
| US-39 Crisp pixel art on every screen | Done: 384x216 whole-number scale with a frame |
| US-31 Per-player remapping | Logic done; the menu arrives in U7 |
| US-35 Hold instead of mash | Input side done; simplified combos arrive with combat in U2 |
| US-15 Responsive inputs | Fixed tick and same-frame input done |
| US-38 60 fps on Deck | Tools done (overlay, CSV, benchmark); Deck measurement pending |
| US-41 Progress is saved | Settings persistence done; progression data arrives in later units |

---

## 6. Manual Checks Left for You on a Steam Deck

This cloud session cannot run a Deck. Use the playtest build: `tools/ci_local.sh export`, or the CI artefact from a `u1-done` tag.

| Check | Requirement | How |
|---|---|---|
| Built-in controls are P1 with no setup | U1-NFR-USE-01, BR-INP-10 | Launch, press A at the title, move with the stick and d-pad, pause with Start |
| Disconnect and reconnect | U1-NFR-REL-03 | With a Bluetooth pad as P2: turn it off mid-play (pause and prompt), turn it on, press A, Resume |
| 3x scale and frame | U1-NFR-USE-02, USE-03 | Handheld at 1280x800: crisp pixels, frame visible, text readable |
| Launch time | U1-NFR-PRF-05 | Log line `playtest: launch to title N ms`; target 5,000 ms or less |
| Frame pacing and memory baseline | U1-NFR-PRF-01, PRF-06 | Play 5 minutes with 4 players (or the stress floor), press F9, check that 99% of frames are 16.7 ms or less, none over 33.3 ms, and memory is 1.5 GB or less |
| Battery baseline | U1-NFR-PRF-08 | 30 minutes handheld; note the battery percentage used |
| Golden hash on the Deck | U1-NFR-DET-03 | Copy `tests/golden/u1_boxes.replay.json` to the Deck and run `tools/replay.sh` with a Godot 4.8 binary there; every hash must match |
| Bug report | U1-NFR-TST-05 | Hold Back+LB for 1 s; check the folder and replay it on a PC with `tools/replay.sh` |
