# U2 Movement and Combat Core: Code Generation Plan

**This plan is the single source of truth for U2 code generation.** Steps run in order. Each step is marked [x] as soon as it is done.

## Unit context

| | |
|---|---|
| **Project type** | Brownfield from here on: U1's Godot 4.8 project at the repository root, organised by feature. Existing files are changed in place; nothing is copied to a "new" version |
| **Workspace root** | `/home/deck/ash-and-cinder` (application code at the root; documentation only in `aidlc-docs/`) |
| **Branch** | `claude/confident-pasteur-ioj4ii` (U1's branch); commits per step group, no push without asking |
| **Components** | SIM-03 Fighter, SIM-04 ActionStateMachine, SIM-05 InputBuffer, SIM-06 CombatResolver (with HitSearch and GrabSystem), SIM-07 MeterSystem, camera follow, training dummies; VIEW-01 (basic), VIEW-02, VIEW-03 (follow), VIEW-04 (basic); placeholder gauges; combat debug tools |
| **Depends on** | U1: `GameSimulation`, `WorldState`, `InputFrame`, `GameAction`, `SimRng`, `Fx`, `StateHasher`, `PlayerAssists`, `SettingsService`, `NodePool`, `FrameStats`, `ReplayRecorder`, the shell UI, PbtLib and the harness |
| **Data owned** | Move and kit data (`data/defs/`, `data/fighters/`), the U2 stress stage, replay format version 2. The save format is unchanged |
| **Playable at end** | **Playtest gate**: 1 to 4 local players with stand-in fighters against training dummies, shapes with a hitbox overlay, every combat rule switchable with debug keys |

### Stories

| Story | Priority | Done in steps |
|---|---|---|
| US-04 Belt-scroller movement in depth | Must | 7, 8, 14 |
| US-05 Jumping | Must | 6, 7, 14 |
| US-07 Basic attack set | Must | 3, 6 |
| US-08 Grab and throw | Should | 5, 10 |
| US-09 Launch and juggle | Should | 9 |
| US-10 Dodge or roll | Must | 6, 9 |
| US-11 Super meter and super moves | Must | 11, 16 |
| US-12 Team attack | Should | 11 |
| US-13 Heavy, bloody hits | Must | 9, 14, 15 |
| US-14 No friendly fire by default | Should | 9, 10 |
| US-15 Responsive, buffered inputs | Must | 5 |
| US-33 Shake, flashes and hit-stop | Must | 4, 9, 14 |
| US-35 Hold instead of mash, simplified combos | Should | 5 |
| US-36 Assists for each player | Should | 9 |
| US-37 Reduce or turn off blood | Should | 14 |

### Interfaces fixed here for U3, U4 and U6
- `MoveDef`, `HitboxDef`, `FighterKit` resource fields (domain-entities §3, §4); `MoveCompiler.compile(kits) -> MoveTable`.
- `Fighter` fields and capability flags (`can_jump`, `can_dodge`, `grabbable`, `launchable`, `defence_mode`).
- `FighterState` values; `ActionStateMachine.step(fighter, intent)`; intents from players and (later) enemy brains use the same `InputFrame` shape.
- `CombatResolver` hit rules and the U2 `SimEvent` kinds (domain-entities §10).

### Reconciliations with earlier documents
- **`SimEntity`**: replaced by `Fighter` in `WorldState` (logical components §1.1); U1's drifters in the old stress scene become dummies.
- **Drawing**: one drawing node per layer (NFR Design Q3) instead of the functional design's first wording (already aligned in `frontend-components.md`).
- **PBT run counts**: today an explicit `runs` argument ignores `PBT_RUNS`. PAT-TST-04 needs `PBT_RUNS` to override every default, so `Pbt.check` changes in Step 19.
- **Workspace root**: moved from `/home/user/ash-and-cinder` to `/home/deck/ash-and-cinder`; `aidlc-state.md` updated.

---

## Folder layout added in U2

```
core/sim/combat/        Fighter, FighterState, MoveTable, InputBuffer, ActionStateMachine, Movement,
                        HitSearch, CombatResolver, GrabSystem, MeterSystem, CameraRig, DummyBrain
core/view/              CameraView, FloorLayer, ShadowLayer, FighterLayer, FxView, FlashLayer
core/audio/             AudioView (new folder)
core/ui/                PlayerGauges
core/debug/             HitboxOverlay, CombatDebugKeys
data/defs/              MoveDef, HitboxDef, FighterKit, MoveCompiler
data/fighters/standin/  stand-in moves and kit (.tres)
data/fighters/dummy/    dummy strike and kit (.tres)
data/stages/            u2_stress.tres
assets/audio/placeholder/  Kenney CC0 sounds used by U2
tests/core/sim/combat/, tests/core/view/, tests/core/audio/, tests/data/, tests/tools/hit_oracle.gd
tests/golden/           u2_combat.inputs.json, u2_combat.replay.json
.github/workflows/nightly.yml
```

`core/audio/` is a new feature folder; it is recorded in the code summary.

---

## Steps

### Step 1: Move data types and combat config
- [x] `data/defs/hitbox_def.gd`, `data/defs/move_def.gd`, `data/defs/fighter_kit.gd` (Resource classes, typed fields per domain-entities §3 and §4).
- [x] Extend `core/sim/sim_config.gd` and `data/config/sim_config.tres` with every combat number from the functional design (speeds, gravity, buffer 8, chord 3, depth tolerance 8 px, grab reach 12 px, hold 90, juggle cap 5 and decay 20 %, knockdown 40/20/10, dodge 2/10/6 and cooldown 15, parry 6/9/12 and recovery 12, stagger 30 and 12, meter constants, dummy timings, camera margin 8 px).

### Step 2: Move compiler, move table and data validation
- [x] `core/sim/combat/move_table.gd` (`MoveTable`: packed integer rows per move and kit, flag bits, read-only accessors).
- [x] `data/defs/move_compiler.gd` (`MoveCompiler`): stable id order (sorted by resource id), compile, and validate per PAT-RES-06 with findings naming file and field.
- [x] Tests: `tests/data/test_move_compiler.gd` (valid kit compiles; each validation rule rejects a bad example) and `tests/data/test_all_data_valid.gd` (compiles every kit in `data/`).

### Step 3: Stand-in and dummy data
- [x] `data/fighters/standin/`: Light 1 to 3, heavy, launcher, air light, air heavy, grab strike, four throws, super, team attack, auto-combo list, `kit.tres`, with the frame data from domain-entities §3.
- [x] `data/fighters/dummy/`: the dummy strike (start-up 14) and `kit.tres`.
- [x] Covered by the Step 2 data tests.

### Step 4: Fighter in the world state
- [x] `core/sim/combat/fighter_state.gd` and `core/sim/combat/fighter.gd` (`Fighter`, every field in domain-entities §1; `reset`, `copy_from`, `append_canonical`).
- [x] Change `core/sim/world_state.gd`, `core/sim/snapshot.gd`, `core/sim/state_hasher.gd` and `core/sim/game_simulation.gd` to hold fighters instead of `SimEntity`; add camera x, move table reference (not hashed; it is fixed data), per-player input buffers and hit registries to the state. Remove `core/sim/sim_entity.gd`.
- [x] `GameSimulation.set_rules` gains `hitstop_pct` (from `access.hitstop`); `GameSession` passes it with `friendly_fire` (U1 BR-SET-04 path).
- [x] Update U1 tests that used `SimEntity`; snapshot and hash example tests for fighters.

### Step 5: Input buffer, chord and assists
- [x] `core/sim/combat/input_buffer.gd`: 16-frame ring, `pressed_within`, `consume_if_pressed`, `chord_within`, simplified-combo queue (BR-BUF-01 to 04, BR-GRB-01, BR-ASST-03, 04).
- [x] Tests: example tests per rule; `tests/core/sim/combat/test_prop_input_buffer.gd` (**P17** against a list model).
- [x] Generator: `tests/tools/pbt/generators/input_stream_gen.gd` (weighted towards attack buttons and chords).

### Step 6: Action state machine
- [x] `core/sim/combat/action_state_machine.gd`: the 22 states, buffered priority order (BR-ACT-01), light string and reset, heavy and launcher, cancels (BR-ACT-03), one air attack per jump and landing recovery, dodge with backstep and cooldown, block, parry and recovery, stagger, sidestep hook, super and team attack entry, capability flags, facing rules, state time limits (PAT-RES-07).
- [x] Tests: example tests for every BR-ACT, BR-DGE and BR-DEF rule that is about state changes.

### Step 7: Movement and camera
- [x] `core/sim/combat/movement.gd` (walking speeds, jump arc, knockback with friction, thrown flight, floor clamp) and `core/sim/combat/camera_rig.gd` (midpoint follow, stage clamp, player edge clamp).
- [x] Tests: BR-MOV-01 to 06 examples; `test_prop_bounds.gd` (**P16**).

### Step 8: Hit search
- [x] `core/sim/combat/hit_search.gd`: insertion-sorted sweep on fixed arrays; candidates in BR-HIT-06 order (PAT-PRF-07).
- [x] `tests/tools/hit_oracle.gd` (brute force); `test_prop_hit_search.gd` (**P14**: sweep and oracle find the same pairs, and every pair meets x, y and ±8 px depth).

### Step 9: Combat resolver
- [x] `core/sim/combat/combat_resolver.gd`: teams and friendly fire (half damage), defences (dodge invulnerability, block, parry with assist windows, super armour and `staggers_armour`, unblockable flags), damage with assists, hitstun and knockback, hit-stop scaled by `hitstop_pct`, launch and juggle decay and cap, knockdown and get-up, jump hits knock down, hit registry, events.
- [x] Tests: examples for BR-HIT, BR-DEF, BR-JUG, BR-FF, BR-ASST-01; property files for **P13** (juggles end), **P15** (no friendly harm with friendly fire off), **P19** (damage bounds and monotonic), **P22** (one hit per target per hit index).
- [x] Generators: `hit_sequence_gen.gd`, `assist_ff_gen.gd`.

### Step 10: Grab and throw
- [x] `core/sim/combat/grab_system.gd`: chord turning start-up into a grab, target choice, whiff (16 ticks), hold limit and break, strikes, four throws, thrown body as a hitbox, no teammate grabs, grab ends when the attacker is hit.
- [x] Tests: BR-GRB-01 to 08 examples; `test_prop_grab.gd` (**P23**: links symmetric, every grab ends within 90 ticks).

### Step 11: Meter, super and team attack
- [x] `core/sim/combat/meter_system.gd`: gains (4, 3, 1, none for teammates), clamp, super spend or `SuperNotReady`, team attack participants and spend or `TeamAttackUnavailable`, team attack hits on all enemies on screen.
- [x] Tests: BR-MTR and BR-TEAM examples; `test_prop_meter.gd` (**P12**, **P21**); generator `meter_op_gen.gd`.

### Step 12: Dummies and the full tick
- [x] `core/sim/combat/dummy_brain.gd` (stand, block, attack every 90 ticks; never die; refill after 120 ticks).
- [x] `GameSimulation.tick` runs the systems in the order of business logic model §1, with hit-stop freezing, and fills `TickResult` with the new events. Players at 0 health are knocked down and refilled (BR-DUM-03).
- [x] Tests: tick-order examples; `test_prop_combat_sim.gd` (**P18**: snapshot round-trip and same-input hashes with combat), `test_prop_no_stuck.gd` (**P20**); generator `fighter_state_gen.gd` (states built by playing inputs, PAT-TST-03).

### Step 13: Replays and debug commands
- [x] Replay format version 2 in `core/debug/replay_recorder.gd` and `tools/replay_cli.gd`: rule changes and debug commands as timed entries (PAT-DET-08); version 1 files still read; the U1 reader's rejection of version 2 is clean.
- [x] Debug commands in the simulation (cycle defence mode for a slot, cycle dummy modes, add or remove a dummy), accepted only when the session allows debug (playtest builds and tests).
- [x] Tests: round-trip of version 2; version 1 still replays; debug commands change only what they should.

### Step 14: View layers
- [x] `core/view/camera_view.gd`, `floor_layer.gd`, `shadow_layer.gd`, `fighter_layer.gd`, `fx_view.gd` (records in fixed arrays: 32 sparks, 128 drops, 16 floor marks; oldest, lowest-priority reuse; seeded view `SimRng` per event), `flash_layer.gd`; `core/debug/hitbox_overlay.gd`. Replace `core/view/test_floor.gd` and update `core/app/main.tscn`.
- [x] Blood (FULL, REDUCED, OFF), shake, flash and hit-stop shiver following the settings at the moment of each effect (BR-FX-01 to 06).
- [x] Tests: depth sort order; blood counts per setting; shake and flash scaled and whole pixels; same replay gives the same effect spawns (U2-NFR-DET-03); hash identical with effects at 0 and 100 (DET-04); node count unchanged over 600 stress ticks (PRF-04).

### Step 15: Placeholder sounds and audio
- [ ] Download Kenney Impact Sounds and Interface Sounds (CC0) into a scratch folder, confirm the licence file and format, copy only the files used into `assets/audio/placeholder/`, and add each to `assets/manifest.csv` (`CC0-1.0`, pack URL). If the download can't be automated, stop and ask you to download the two zips.
- [x] `core/audio/audio_view.gd`: 12 players, priorities, at most 3 copies per frame, a sound per event kind (PAT-PRF-10).
- [ ] Tests: priority take-back; per-frame limit; every U2 event kind maps to a sound; manifest check passes.

### Step 16: Gauges, debug keys and wiring
- [x] `core/ui/player_gauges.gd` (health, 3-segment meter solid or outlined, not-ready shake); new text in `locale/strings.csv` (dummy mode letters, any notices).
- [x] `core/debug/combat_debug_keys.gd`: F4 overlay, F5 defence mode, F6 dummy modes, F7 add or remove a dummy, and the pad combos (Back + Y, X, B, RB); playtest builds only.
- [x] `FrameStats` and the overlay gain the view-time column (PAT-PRF-11). Main scene: test floor with each joined player's stand-in and two dummies.
- [x] Tests: gauges read state only; debug keys absent in release; player-text check passes.

### Step 17: Stress stage and benchmark
- [x] `data/stages/u2_stress.tres` (4 stand-ins on scripted inputs, 40 attacking dummies, effects at maximum) replacing U1's stress scene in the tick benchmark and the headless smoke run.
- [x] Tests: benchmark median under 2 ms on CI (U2-NFR-PRF-02); 5-minute headless run with no errors (REL-03).

### Step 18: Golden replays
- [x] Re-record `tests/golden/u1_boxes.replay.json` once with `tools/update_golden.sh` (same inputs; reason in the commit message).
- [x] `tests/golden/u2_combat.inputs.json` (scripted: every move, grab and throws, a juggle to the cap, a parry, a super, a team attack; 2 players, 2 dummies, 1200+ ticks) and the recorded `u2_combat.replay.json`; the golden test runs both.

### Step 19: Test run counts, CI and checks
- [x] `Pbt.check`: `PBT_RUNS` overrides every default; fight properties default to 30 runs (PAT-TST-04).
- [x] `.github/workflows/nightly.yml` (daily and by hand, `PBT_RUNS=1000`, seeds printed).
- [x] Confirm `tools/check_sim_purity.py` covers `core/sim/combat/`; the export presets leave dummies, the stress stage and debug keys out of `Linux Release`.

### Step 20: Full verification
- [ ] Install gdtoolkit from `tools/requirements-ci.txt` on this machine (not yet installed) and run `tools/ci_local.sh` (format, lint, checks, the whole suite under 2 minutes, both golden replays).
- [ ] Build the Linux playtest export and start it on this Deck.

### Step 21: Documentation and the playtest gate
- [ ] Update `README.md` (U2 controls, debug keys, combat replay, nightly job).
- [ ] `aidlc-docs/construction/u2-combat-core/code/code-summary.md` (files, how each rule is met, test results, measured budgets) and `playtest-gate.md` (the checklist from U2-NFR §8, ready for you to work through on the Deck).

---

## Extension compliance plan

| Rule | Where |
|---|---|
| PBT-02 Round-trip (blocking) | P18 (Step 12); replay format round-trip (Step 13) |
| PBT-03 Invariants (blocking) | P12, P13, P15, P16, P19, P21, P22, P23 (Steps 7 to 11) |
| PBT-07 Generators (blocking) | Steps 5, 9, 11, 12 (domain generators; states built by playing inputs) |
| PBT-08 Shrinking and seeds (blocking) | PbtLib unchanged; `PBT_RUNS` override and nightly seeds (Step 19) |
| PBT-09 Framework (blocking) | PbtLib, unchanged |
| PBT-10 Examples alongside (advisory) | Every rule marked T gets an example test (Steps 2 to 16) |

## Scope

21 steps; about 30 new source files, 15 changed U1 files, about 30 data files, about 20 test suites (12 with property tests), 2 golden replays, 1 new CI workflow. Code generation is long; progress is tracked here step by step, so it can resume in a later session.
