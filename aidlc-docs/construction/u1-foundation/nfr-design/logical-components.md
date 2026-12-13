# U1 Foundation: Logical Components

**Sources**: `nfr-design-patterns.md`, Application Design components (U1 owns SIM-01, SIM-02, SIM-14, DATA-01 base types, SVC-01 to SVC-05, VIEW-03 scaling, TOOL-01 to TOOL-03), U1 frontend components.

This lists the components that carry the NFR patterns. The application-design components are kept; the new ones are helpers inside them or tools around them. There is no infrastructure (servers, queues or caches): the game is one local process.

---

## 1. Components

### 1.1 In the game

| Component | Kind | Folder | Part of | Patterns | Notes |
|---|---|---|---|---|---|
| `Fx` | static helper | `core/sim/fixed.gd` | SIM core | PAT-DET-02 | Fixed-point constants and maths; `div` floors |
| `SimRng` | RefCounted | `core/sim/sim_rng.gd` | SIM-02 | PAT-DET-03 | PCG32; state saved in snapshots |
| `WorldState` | RefCounted | `core/sim/world_state.gd` | SIM-02 | PAT-PRF-03, PAT-DET-04 | Fixed-capacity entity arrays; ID-ordered |
| `StateHasher` | static helper | `core/sim/state_hasher.gd` | SIM-01 | PAT-PRF-04 | FNV-1a 64 over WorldState; called on request only |
| `GameSimulation` | RefCounted | `core/sim/game_simulation.gd` | SIM-01 | PAT-DET-01 | `tick(inputs) -> events`, `snapshot`, `restore`, `state_hash` |
| `SimEvents` | RefCounted | `core/sim/sim_events.gd` | SIM-14 | PAT-PRF-05 | Reused list per tick |
| `GameSession` | Node (autoload) | `services/game_session.gd` | SVC-01 | PAT-PRF-01 | Runs one tick per Godot physics step (at most 4 per frame), then asks the view to draw |
| `InputService` | Node (autoload) | `services/input_service.gd` | SVC-02 | PAT-RES-03 | Builds InputFrames; slot join and disconnect state machine |
| `SettingsService` | Node (autoload) | `services/settings_service.gd` | SVC-03 | PAT-RES-05 | Validates every value |
| `SaveService` | Node (autoload) | `services/save_service.gd` | SVC-04 | PAT-RES-01, PAT-RES-02 | Uses `SaveWriter` and `SaveCodec` |
| `SaveCodec` | static helper | `services/save/save_codec.gd` | SVC-04 | PAT-RES-02 | Pure encode, decode, check and migrate; no file access, so it is easy to test |
| `SaveWriter` | RefCounted | `services/save/save_writer.gd` | SVC-04 | PAT-RES-01 | Temp file, flush, backup, rename |
| `LocalisationService` | Node (autoload) | `services/localisation_service.gd` | SVC-05 | (USE-04) | Translation keys |
| `NodePool` | RefCounted | `core/view/node_pool.gd` | view helper | PAT-PRF-03 | Pre-made nodes, priority take-back for effects; used from U2 |
| `ScreenScaler` | script on ScreenRoot | `core/view/screen_scaler.gd` | VIEW-03 | PAT-PRF-02 | Whole-number scale and frame layout |
| `FrameStats` | RefCounted | `core/debug/frame_stats.gd` | debug | PAT-PRF-06 | 5-minute ring buffer; CSV export; playtest only |
| `DebugOverlay` | CanvasLayer | `core/debug/debug_overlay.tscn` | debug | PAT-PRF-06, PAT-PRF-04 | Playtest only; hash once per second |
| `ReplayRecorder` | RefCounted | `core/debug/replay_recorder.gd` | debug | PAT-RES-04 | 10-minute input ring buffer plus a snapshot every minute; playtest only |
| `BugReporter` | Node | `core/debug/bug_reporter.gd` | debug | PAT-RES-04 | F8 or Back+LB for 1 s; writes the report folder; unclean-exit check |

### 1.2 Tests and tools

| Component | Folder | Patterns | Notes |
|---|---|---|---|
| `SimTestHarness` (TOOL-01) | `tests/tools/sim_test_harness.gd` | PAT-TST-02 | Headless sim runner |
| `PbtLib` (TOOL-02) | `tests/tools/pbt/` | PAT-TST-01 | `Gen`, `Pbt.check`, shrinking, seeds |
| Domain generators | `tests/tools/pbt/generators/` | PAT-TST-01 | InputFrame streams, ProfileData, settings changes, rebind sequences, window sizes, byte damage |
| Golden replays | `tests/golden/` | PAT-DET-05 | Replay JSON plus expected hashes |
| Check scripts | `tools/check_*.py` | PAT-MNT-02, PAT-DET-01 | Sim purity, player text, binary resources, warning settings, export size, asset manifest (TOOL-03) |
| `ci_local.sh`, `replay.sh`, `update_golden.sh` | `tools/` | PAT-MNT-02, PAT-RES-04, PAT-DET-05 | Same commands locally and on CI |
| CI workflow | `.github/workflows/ci.yml` | all | Jobs `checks`, `test`, `export` |

`core/view/` and `core/debug/` are new subfolders of the `core/` folder that U1 already creates. They are recorded here so the code organisation table stays accurate.

---

## 2. How they connect (one frame)

```mermaid
flowchart LR
    Clock["Engine clock"] --> Session["GameSession"]
    Pads["Pads and keyboard"] --> Input["InputService"]
    Input -->|"InputFrames"| Session
    Session -->|"tick, up to 4 per frame"| Sim["GameSimulation"]
    Sim --> World["WorldState and SimRng"]
    Sim -->|"SimEvents"| Session
    Session -->|"draw latest state"| View["View nodes from NodePool"]
    Session -->|"InputFrames"| Recorder["ReplayRecorder (playtest)"]
    Session -->|"times"| Stats["FrameStats (playtest)"]
    Overlay["DebugOverlay (playtest)"] -->|"once a second"| Hasher["StateHasher"]
    Hasher --> World
    Session -->|"safe moments"| Save["SaveService"]
    Save --> Codec["SaveCodec"]
    Save --> Writer["SaveWriter"]
    Writer --> Disk["user folder"]
    Reporter["BugReporter (playtest)"] --> Recorder
    Reporter --> Disk
```

**Text alternative.** Each frame, Godot's physics step (the engine clock) drives `GameSession`, which reads the `InputFrame`s from `InputService` and runs up to four `GameSimulation` ticks; each tick updates `WorldState` (including `SimRng`) and returns `SimEvents`. `GameSession` then has the view draw the latest state using nodes from `NodePool`. In playtest builds, `GameSession` also passes the InputFrames to `ReplayRecorder` and the timings to `FrameStats`, and the `DebugOverlay` asks `StateHasher` for a hash of `WorldState` once a second. At safe moments `GameSession` asks `SaveService` to save; `SaveService` uses `SaveCodec` to build the file and `SaveWriter` to write it to the user folder. `BugReporter` takes the replay from `ReplayRecorder` and writes a report folder to the user folder.

---

## 3. Build-type switches

| Component | Debug (editor) | Playtest export | Release export |
|---|---|---|---|
| DebugOverlay, FrameStats | On | On | Not created |
| ReplayRecorder, BugReporter | On | On | Not created |
| StateHasher | Tests and overlay | Overlay once a second | Not called |
| Invariant failures | `push_error`, fail tests | Logged error, safe fallback | Logged, safe fallback |

The switch is the `playtest` feature tag (BR-DBG-01) plus `OS.is_debug_build()` for the editor.

---

## 4. Budgets carried by components

| Component | Budget | Checked by |
|---|---|---|
| GameSimulation tick | Under 4 ms on Deck; median under 2 ms in the CI benchmark | `FrameStats`; benchmark test |
| ReplayRecorder memory | About 1.2 MB for 10 minutes of 4-player input (each InputFrame packed into one 64-bit integer in a PackedInt64Array), plus up to 10 snapshots | Unit test on buffer size |
| SaveWriter | Under 50 ms per save | Timed test |
| NodePool | No node created or freed during combat | Debug-build counter checked in the stress scene test |
| Export | Under 500 MB | `tools/check_export_size.py` |
