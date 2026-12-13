# U2 Movement and Combat Core: NFR Design Patterns

**Sources**: U2 NFR requirements, U2 functional design, `u2-combat-core-nfr-design-plan.md` (Q1 to Q4), U1 NFR design (all U1 patterns still apply)

Each pattern says what it is, how it works, and which requirements it serves. U1 patterns used unchanged: PAT-PRF-01 (fixed-step loop), PAT-PRF-02 (draw the latest state, snapped), PAT-PRF-03 (fixed-size pools), PAT-PRF-04 (hash on request), PAT-PRF-06 (measure in playtest builds), PAT-DET-01 to 05, PAT-RES-04 and 05, PAT-MNT-01 and 02, PAT-TST-01 and 02.

---

## 1. Performance Patterns

### PAT-PRF-07 Sort-and-sweep hit search (Q1 A)
- Each tick, after movement, the simulation builds a list of fighter ids sorted by the left edge of their widest box (hurtbox, or active hitbox if wider). The sort is an insertion sort on the previous tick's order, which is nearly sorted already, so it costs close to one pass.
- It sweeps the list keeping an "open" set of fighters whose x range is still current, and records candidate pairs only where x ranges overlap. Depth (±8 px) and height are then checked only for candidates.
- Candidates are put in the fixed order from BR-HIT-06 (attacker id, hitbox index, target id) **before** any hit is applied, so the sweep never changes the result. The brute-force all-pairs search is kept in the tests as the oracle for P14.
- Lists and the open set are fixed-capacity arrays made once; the sweep allocates nothing.
- **Serves**: U2-NFR-PRF-02, PRF-04; BR-HIT-01, 02, 06.

### PAT-PRF-08 Moves compiled to integer tables (Q2 A)
- At stage load, `MoveCompiler` turns every `MoveDef` and `FighterKit` resource into a `MoveTable`: one `PackedInt32Array` per move holding its frame data, flags as bits, cancel windows, and hitbox rows (from, to, x, y, w, h). Moves and kits get small integer ids in a fixed order (sorted by resource id), so the numbering is identical on every machine.
- Fighters store only `move_id`, `move_tick` and `move_instance`. Snapshots and the state hash therefore contain only integers, and copying a fighter copies no references.
- The compiler runs the data validation (PAT-RES-06) at the same time. The sim reads only the tables, never the resources.
- **Serves**: U2-NFR-PRF-02, DET-01, MNT-01.

### PAT-PRF-09 One drawing node per layer (Q3 A)
- Each view layer (floor marks, shadows, fighters, effects, hitbox overlay) is a single `Node2D` that draws all its objects in `_draw()` once per frame.
- Fighters are drawn after one sort by depth, then id (BR-MOV-04); shadows and floor marks need no sort.
- Effects (sparks, blood drops, floor marks) are plain records in fixed arrays inside FxView: spawn takes a free slot or the oldest, lowest-priority one (U1 PAT-PRF-03 priority rule); expired records are only marked free.
- The node count during a fight is fixed (about 10 view nodes plus the 12 sound players), whatever happens on screen.
- When sprites arrive (U3), fighters move to U1's `NodePool` of sprite nodes; effects can stay as drawn layers.
- **Serves**: U2-NFR-PRF-01, PRF-04.

### PAT-PRF-10 Sound pool with priority
- AudioView owns 12 `AudioStreamPlayer`s made at load. Each sound has a priority (super and team attack > heavy hit, parry, throw > block, light hit > whiff, thud). A new sound takes a free player, or else the oldest player at a lower or equal priority; if none, the new sound is dropped.
- At most 3 copies of the same sound may start in one frame; extra ones are dropped, which keeps big multi-hits from clipping.
- **Serves**: U2-NFR-PRF-04, PRF-06; BR-FX-04.

### PAT-PRF-11 Measure the view separately
- The playtest overlay and the F9 CSV gain a **view time** column (time spent in the U2 view layers' update and draw) beside U1's frame and tick times, so the 3 ms budget can be checked on its own.
- **Serves**: U2-NFR-PRF-01; extends U1 PAT-PRF-06.

---

## 2. Determinism Patterns

### PAT-DET-06 All combat state is plain integers in the snapshot
- `Fighter` records (in U1's fixed-capacity array), input buffers (ring arrays), hit registries (fixed arrays of target ids per fighter), grab links, meter, dummy modes and the camera x are written to the snapshot and to `append_canonical` for the hash, in id order.
- Nothing in the combat state is a reference to a resource or node (PAT-PRF-08).
- **Serves**: U2-NFR-DET-01; P18.

### PAT-DET-07 Re-recorded U1 golden replay and a new combat golden replay (Q4 A)
- `tests/golden/u1_boxes.replay.json` keeps its inputs and is recorded again once with the U2 simulation (`tools/update_golden.sh`); the boxes become stand-in fighters walking. The commit message gives the reason, as the README requires.
- `tests/golden/u2_combat.replay.json` is made by a scripted input file covering every move, the grab and throws, a juggle to the cap, a parry, a super and a team attack (2 players, 2 dummies, at least 1200 ticks).
- Both run on every CI push; both are run on the Deck at the playtest gate.
- **Serves**: U2-NFR-DET-02.

### PAT-DET-08 Rule changes are replay inputs
- Changes to `rules.friendly_fire`, `rules.hitstop_pct` and player assists are recorded in the replay as timed entries ("from tick N"), just like inputs. The replay format version goes up by one; the U1 reader rejects the new format cleanly, and the new reader still reads U1-format files (they simply have no rule entries).
- **Serves**: U2-NFR-DET-05.

### PAT-DET-09 Seeded view randomness
- FxView owns one `SimRng` (separate from `WorldState.rng`). For each effect it is seeded from a hash of the event's tick, attacker id, target id and hit index, then used for that effect only.
- Two runs of the same replay produce the same effect spawns (tested by recording spawn lists).
- **Serves**: U2-NFR-DET-03.

### PAT-DET-10 The view only reads
- View and audio components get `WorldState` and the tick's events as read-only inputs. A test runs the combat replay with every effect setting at 0 and at 100 and compares hashes.
- **Serves**: U2-NFR-DET-04, MNT-03; BR-FX-06.

---

## 3. Resilience Patterns

### PAT-RES-06 Validate move data when it is compiled
- `MoveCompiler` checks every move (start-up at least 1; cancel and invulnerable windows inside the move; hitbox rows inside the active frames; sizes above zero; string links without loops; throw and super moves present in every kit).
- In tests, every file in `data/` is compiled, and any finding fails the suite with the file and field named.
- In a playtest build, a finding is a loud error at load (U1 PAT-RES-05). In a release build the game would refuse the bad move and log it, never crash; CI makes that case unreachable.
- **Serves**: U2-NFR-REL-01.

### PAT-RES-07 Time limits on every temporary state
- Every state other than `IDLE`, `WALK`, `BLOCK` (held) and `GRABBING` (90-tick limit) has a maximum length in ticks, taken from its move or `SimConfig`. Airborne states always land, because gravity is constant and the juggle cap removes the hurtbox.
- A debug check in playtest builds logs an error if any fighter stays in one state longer than 600 ticks without input.
- **Serves**: U2-NFR-REL-02; P13, P20, P23.

---

## 4. Maintainability and Test Patterns

### PAT-MNT-03 Combat systems as small pure classes
- Each combat system (`InputBuffer`, `ActionStateMachine`, `Movement`, `HitSearch`, `CombatResolver`, `GrabSystem`, `MeterSystem`, `CameraRig`, `DummyBrain`) is a `RefCounted` class with static or instance methods that take the world and return results; `GameSimulation.tick` calls them in the order from the business logic model §1.
- Each can be tested alone with the U1 headless harness.
- **Serves**: U2-NFR-MNT-01, MNT-02.

### PAT-TST-03 Combat generators
- New PbtLib generators in `tests/tools/pbt/generators/`: `fighter_state_gen` (any reachable fighter state, built by playing a random input stream from idle rather than by setting fields, so states are always valid), `input_stream_gen` (weighted towards attack buttons and chords), `hit_sequence_gen`, `meter_op_gen`, `assist_ff_gen`.
- Generating states by playing inputs keeps every generated state reachable, which keeps P20 honest.
- **Serves**: U2-NFR-TST-01; PBT-07.

### PAT-TST-04 Run counts per property, plus a nightly deep run
- Each property declares its default runs: 30 for P13, P15, P16, P18, P20, P23 (whole fights); 100 for the rest. `PBT_RUNS` overrides every default.
- `.github/workflows/nightly.yml` runs the property tests with `PBT_RUNS=1000` on a daily schedule and by hand, printing every seed.
- **Serves**: U2-NFR-TST-02, TST-03; PBT-08.

---

## 5. Patterns Not Applied, and Why

| Pattern | Why not |
|---|---|
| Spatial grid or tree for hit search | The sweep is enough for tens of fighters on a narrow belt; a grid adds code for no gain at this size |
| Threads for the simulation or effects | U1 decided main thread only (U1 NFR Design Q4); the budgets fit without threads |
| `GPUParticles2D` | Not seeded or replayable (U2-NFR-DET-03) |
| Retry, circuit breaker, queue | No network or services |
| Security patterns | Security extension disabled; U2 adds no files, saves or network use |

---

## 6. Extension Compliance (this stage)

| Rule | Status | Notes |
|---|---|---|
| PBT-07 Generator quality (blocking) | Compliant at design level | PAT-TST-03: domain generators, with states generated by playing inputs so they are always reachable |
| PBT-08 Shrinking and reproducibility (blocking) | Compliant at design level | PAT-TST-04: seeds printed on every run, including the nightly job; PbtLib shrinking unchanged |
| PBT-09 Framework selection (blocking) | Compliant | PbtLib on gdUnit4, unchanged |
| PBT-02, PBT-03 (blocking) | N/A at this stage | Written in code generation for P12 to P23 |
| Security, Resiliency extensions | Disabled | Skipped as configured |
