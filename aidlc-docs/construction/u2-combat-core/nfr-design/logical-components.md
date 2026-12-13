# U2 Movement and Combat Core: Logical Components

**Sources**: U2 functional design, U2 NFR requirements, `nfr-design-patterns.md`, U1 logical components (all still in place)

U1's components stay as they are. U2 replaces `SimEntity` with `Fighter`, adds the combat systems under a new `core/sim/combat/` folder, adds move data under `data/`, and adds view layers and audio under `core/view/` and a new `core/audio/` folder.

---

## 1. Components

### 1.1 Simulation (`core/sim/`, pure: integers only, no nodes)

| Component | Kind | Folder | Part of | Patterns | Notes |
|---|---|---|---|---|---|
| `Fighter` | RefCounted record | `core/sim/combat/fighter.gd` | SIM-03 | PAT-DET-06 | Replaces `SimEntity` in `WorldState`'s fixed array; `append_canonical` writes every field |
| `FighterState` | enum constants | `core/sim/combat/fighter_state.gd` | SIM-04 | | The 22 states |
| `MoveTable` | RefCounted | `core/sim/combat/move_table.gd` | SIM-04 | PAT-PRF-08 | Compiled moves and kits as `PackedInt32Array`s; read-only during play |
| `InputBuffer` | RefCounted | `core/sim/combat/input_buffer.gd` | SIM-05 | PAT-DET-06 | 16-frame ring per player; chord check; simplified-combo queue |
| `ActionStateMachine` | RefCounted | `core/sim/combat/action_state_machine.gd` | SIM-04 | PAT-MNT-03, PAT-RES-07 | Priority order, cancels, capability flags, state time limits |
| `Movement` | RefCounted | `core/sim/combat/movement.gd` | SIM-03 | PAT-MNT-03 | Walk, jump arc, knockback and friction, floor and camera clamps |
| `HitSearch` | RefCounted | `core/sim/combat/hit_search.gd` | SIM-06 | PAT-PRF-07 | Insertion-sorted sweep; candidate pairs in fixed order |
| `CombatResolver` | RefCounted | `core/sim/combat/combat_resolver.gd` | SIM-06 | PAT-MNT-03 | Teams, defences, damage, reactions, hit-stop, juggle, hit registry |
| `GrabSystem` | RefCounted | `core/sim/combat/grab_system.gd` | SIM-06 | PAT-RES-07 | Grab start and whiff, hold limit, strikes, throws, thrown-body hits |
| `MeterSystem` | RefCounted | `core/sim/combat/meter_system.gd` | SIM-07 | | Gains, supers, team attack participants |
| `CameraRig` | RefCounted | `core/sim/combat/camera_rig.gd` | SIM (camera) | | Follow midpoint, stage clamp; camera x is sim state |
| `DummyBrain` | RefCounted | `core/sim/combat/dummy_brain.gd` | playtest | | Stand, block, attack modes; refill rules |
| `GameSimulation` (changed) | RefCounted | `core/sim/game_simulation.gd` | SIM-01 | | `tick` calls the systems in the order of the business logic model §1 |
| `SimConfig` (extended) | Resource | `core/sim/sim_config.gd` | | | New combat numbers (speeds, gravity, buffer, chord, tolerances, meter, knockdown times) |

### 1.2 Data (`data/`)

| Component | Folder | Notes |
|---|---|---|
| `MoveDef`, `HitboxDef`, `FighterKit` resource classes | `data/defs/` | Edited as `.tres`; only `MoveCompiler` reads them |
| `MoveCompiler` | `data/defs/move_compiler.gd` | Validates and compiles kits into a `MoveTable` at stage load (PAT-PRF-08, PAT-RES-06) |
| Stand-in kit and moves | `data/fighters/standin/` | One `.tres` per move, plus `kit.tres` |
| Dummy kit | `data/fighters/dummy/` | The dummy's strike |
| U2 stress stage | `data/stages/u2_stress.tres` | 4 scripted stand-ins, 40 attacking dummies (U2-NFR-PRF-03) |

### 1.3 View, audio and UI (read only)

| Component | Kind | Folder | Part of | Patterns | Notes |
|---|---|---|---|---|---|
| `CameraView` | Node2D | `core/view/camera_view.gd` | VIEW-03 | PAT-PRF-02 | Whole-pixel offset from sim camera x, plus shake |
| `FloorLayer` | Node2D | `core/view/floor_layer.gd` | VIEW-01 | PAT-PRF-09 | Floor band and blood floor-mark records |
| `ShadowLayer` | Node2D | `core/view/shadow_layer.gd` | VIEW-01 | PAT-PRF-09 | One ellipse per fighter |
| `FighterLayer` | Node2D | `core/view/fighter_layer.gd` | VIEW-01 | PAT-PRF-09 | Depth-sorted shapes, labels, hit-stop shiver |
| `FxView` | Node2D | `core/view/fx_view.gd` | VIEW-02 | PAT-PRF-09, PAT-DET-09 | Spark and blood records in fixed arrays; view-only `SimRng` |
| `FlashLayer` | CanvasLayer | `core/view/flash_layer.gd` | VIEW-02 | | Flash setting |
| `HitboxOverlay` | Node2D | `core/debug/hitbox_overlay.gd` | debug | | Playtest only; F4 |
| `AudioView` | Node | `core/audio/audio_view.gd` | VIEW-04 | PAT-PRF-10 | 12 players, priorities, 3-per-frame limit |
| `PlayerGauges` | Control | `core/ui/player_gauges.gd` | UI-01 (placeholder) | | Health and 3-segment meter; not-ready shake |
| `CombatDebugKeys` | Node | `core/debug/combat_debug_keys.gd` | debug | | Playtest only; F5 to F7 and pad combos, sent to the sim as debug commands recorded in the replay |
| `FrameStats` (extended) | RefCounted | `core/debug/frame_stats.gd` | debug | PAT-PRF-11 | Adds the view-time column |
| `ReplayRecorder` (extended) | RefCounted | `core/debug/replay_recorder.gd` | debug | PAT-DET-08 | Format version +1: rule changes and debug commands as timed entries |

`core/view/test_floor.gd` is replaced by the layers above.

### 1.4 Tests and tools

| Component | Folder | Patterns | Notes |
|---|---|---|---|
| Combat generators | `tests/tools/pbt/generators/` | PAT-TST-03 | `fighter_state_gen`, `input_stream_gen`, `hit_sequence_gen`, `meter_op_gen`, `assist_ff_gen` |
| Brute-force hit oracle | `tests/tools/hit_oracle.gd` | PAT-PRF-07 | All-pairs search used by P14 |
| Combat suites | `tests/core/sim/combat/`, `tests/core/view/`, `tests/core/audio/` | PAT-TST-04 | Example tests per rule; `test_prop_*` files for P12 to P23 |
| Data validation suite | `tests/data/` | PAT-RES-06 | Compiles every kit in `data/` |
| Golden replays | `tests/golden/` | PAT-DET-07 | `u1_boxes` re-recorded once; new `u2_combat` |
| Combat replay script | `tests/golden/u2_combat.inputs.json` | PAT-DET-07 | Scripted inputs that produce the golden replay |
| Nightly workflow | `.github/workflows/nightly.yml` | PAT-TST-04 | `PBT_RUNS=1000`, daily and by hand |

---

## 2. How They Connect (one tick, then one frame)

```mermaid
flowchart LR
    Session["GameSession"] -->|"InputFrames"| Buffer["InputBuffer"]
    Buffer --> ASM["ActionStateMachine"]
    Table["MoveTable"] --> ASM
    ASM --> Move["Movement"]
    Move --> Search["HitSearch"]
    Search --> Resolver["CombatResolver"]
    Resolver --> Grab["GrabSystem"]
    Resolver --> Meter["MeterSystem"]
    Meter --> Cam["CameraRig"]
    Cam --> World["WorldState"]
    World -->|"SimEvents and state"| Views["View layers and AudioView"]
    Views --> Screen["GameViewport"]
```

**Text alternative.** In each tick, `GameSession` passes each player's `InputFrame` to their `InputBuffer`. The `ActionStateMachine` reads the buffer and the compiled `MoveTable` to change states and start moves. `Movement` then moves every fighter. `HitSearch` finds candidate pairs, which `CombatResolver` turns into hits, passing grabs and throws to `GrabSystem` and meter gains to `MeterSystem`. `CameraRig` updates the camera, and everything is stored in `WorldState`. After the ticks of a frame, the view layers and `AudioView` read the state and the tick's events and draw to the game viewport.

---

## 3. Build-Type Switches (additions to U1)

| Component | Debug (editor) | Playtest export | Release export |
|---|---|---|---|
| HitboxOverlay, CombatDebugKeys | On | On | Not created |
| Stuck-state check (PAT-RES-07) | Error, fails tests | Logged error | Not run |
| Move data findings (PAT-RES-06) | Fail tests | Loud error at load | Bad move refused and logged |
| Training dummies and the stress stage | On | On | Not included |

---

## 4. Budgets Carried by Components

| Component | Budget | Checked by |
|---|---|---|
| `GameSimulation` tick (with combat) | Under 4 ms on Deck; median under 2 ms in the CI benchmark on the U2 stress stage | `FrameStats`; benchmark test |
| View layers, FxView, AudioView, gauges together | 3 ms or less per frame on Deck | View-time column (PAT-PRF-11) |
| FxView arrays | 32 sparks, 128 blood drops, 16 floor marks | Unit tests; node count test |
| AudioView | 12 players; at most 3 copies of one sound per frame | Unit test |
| `HitSearch` | No allocation per tick | Review; benchmark |
| Placeholder sounds and pools | 50 MB or less added memory | Memory monitor at the gate |
| Test suite | Under 2 minutes per push | CI timing |
