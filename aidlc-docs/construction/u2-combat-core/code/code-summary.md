# U2 Movement and Combat Core: Code Summary

**Plan**: `aidlc-docs/construction/plans/u2-combat-core-code-generation-plan.md` (all 21 steps done)
**Branch**: `claude/confident-pasteur-ioj4ii` (12 U2 commits, not pushed)
**Result on the Steam Deck**:

- **Tests**: 304 gdUnit4 tests pass in about 47 s, with 0 errors and 0 failures, and no engine errors or warnings in the log. Both golden replays reproduce.
- **Checks**: 20 Python tests for the check scripts pass. gdformat, gdlint and every repository check pass.
- **Stress**: the 5-minute headless stress run, with every view layer, the placeholder sounds and effects at maximum, finishes with no engine errors or warnings.
- **Export**: the Linux playtest build is 72.7 MB and starts cleanly. A Linux Release export also starts cleanly and contains neither the debug keys nor the stress stage.

The playtest gate (U2-NFR §8) is not yet done: it needs you on the Deck. See `playtest-gate.md`.

---

## 1. Files

Application code is at the repository root. Only this summary and the gate checklist are in `aidlc-docs/`.

### 1.1 New

| Area | Files |
|---|---|
| Combat simulation `core/sim/combat/` | `fighter.gd`, `fighter_state.gd`, `move_table.gd`, `combat_ctx.gd`, `combat_events.gd`, `input_buffer.gd`, `action_state_machine.gd`, `movement.gd`, `camera_rig.gd`, `hit_search.gd`, `combat_resolver.gd`, `grab_system.gd`, `meter_system.gd`, `dummy_brain.gd` |
| Data definitions `data/defs/` | `move_def.gd`, `hitbox_def.gd`, `fighter_kit.gd`, `move_compiler.gd` |
| Data | `data/fighters/standin/` (kit and 15 moves), `data/fighters/dummy/` (kit and strike), `data/stages/u2_stress.tres`, `default_bus_layout.tres` (Music and SFX buses) |
| View `core/view/` | `camera_view.gd`, `floor_layer.gd`, `shadow_layer.gd`, `fighter_layer.gd`, `fx_view.gd`, `flash_layer.gd` |
| UI, audio and debug | `core/ui/player_gauges.gd`, `core/audio/audio_view.gd`, `core/debug/hitbox_overlay.gd`, `core/debug/combat_debug_keys.gd` |
| Sounds | `assets/audio/placeholder/` (13 sounds from Kenney Impact Sounds and Interface Sounds, CC0) |
| Test tools `tests/tools/` | `combat_fixture.gd`, `hit_oracle.gd`, `pbt/generators/` (`input_stream_gen`, `hit_sequence_gen`, `assist_ff_gen`, `meter_op_gen`, `fighter_state_gen`) |
| Tests | 8 suites in `tests/core/sim/combat/`; `tests/core/view/test_fight_view.gd`, `tests/core/audio/test_audio_view.gd`, `tests/core/ui/test_player_gauges.gd`, `tests/core/app/test_release_build.gd`, `tests/data/test_move_compiler.gd`, `tests/data/test_all_data_valid.gd`; `tests/golden/u2_combat.inputs.json` and `u2_combat.replay.json` |
| Tools | `tools/stress_inputs.gd`, `tools/stress_run.gd` and `stress_run.sh`, `tools/golden_script.gd`, `tools/author_combat_script.gd` |
| CI | `.github/workflows/nightly.yml` |

### 1.2 Changed U1 files

- `core/sim/game_simulation.gd`, `world_state.gd`, `sim_config.gd`, `data/config/sim_config.tres`, `data/defs/game_defs.gd`, `stage_data.gd` and both U1 stages: fighters replace `SimEntity`; the kits are compiled at start; there are debug commands, and rules now include hit-stop.
- `core/app/main.gd` and `main.tscn`: the fight's view layers, the gauges, audio and the flash layer. The debug keys are created at run time in debug builds only.
- `services/game_session.gd`:
  - turns debug on for playtest and editor builds;
  - pushes friendly fire and hit-stop to the simulation;
  - in release builds, starts on a stage with no dummies;
  - measures the view time.
- `core/debug/replay_recorder.gd`: replay format 2 (hit-stop in the rules, debug commands per tick); it still reads format 1.
- `core/debug/frame_stats.gd`, `debug_overlay.gd`:
  - a view-time column and overlay line;
  - a `--stage=<id>` launch option.
- `locale/strings.csv` (dummy modes and debug notices), `assets/manifest.csv`, `export_presets.cfg`, `.github/workflows/ci.yml` (stress step), `tools/ci_local.sh`, `tools/make_golden.gd`, `tools/update_golden.sh`, `tools/check_player_text.py`, `tests/tools/pbt/pbt.gd`, `README.md`.
- Removed: `core/sim/sim_entity.gd` and `core/view/test_floor.gd` (replaced by `Fighter` and the floor layer).

---

## 2. How the Rules Are Met

### 2.1 Tick order and determinism (BR-TICK, U2-NFR-DET-01 to 04)

- **Tick order**: one `GameSimulation.tick` runs these in a fixed order:
  1. debug commands
  2. input buffers
  3. dummy brains
  4. timers (frozen during hit-stop)
  5. the action state machine
  6. movement
  7. grab placement
  8. hit search and resolution
  9. the camera
  10. dummy refills
- **Determinism**: fighters sit in id order. All maths is fixed point (`Fx.ONE = 256`), and the combat code passes the purity check (a unit test now pins that `core/sim/combat/` is covered).
- **Effects**: each event's effects are seeded from the tick and the event's order, so the same replay gives the same sparks and blood (DET-03). Effects never write to the simulation, so the hash is the same with every effect at 0 or 100 (DET-04; tested).
- **Golden replays**: both reproduce on every CI run (§3).

### 2.2 Input and actions (BR-INP, BR-ACT)

- **`InputBuffer`**: keeps the tick of each button's latest press plus a used flag. A press counts within the buffer window (U2 deviation 1). A chord counts unless both of its presses are already used.
- **`ActionStateMachine`**:
  - Inputs in a free state are taken in this priority: team, super, grab chord, dodge, defend, heavy, light, jump, walk.
  - Cancels during an attack: a chord during an opener's start-up becomes a grab; super from start-up onwards; dodge after a hit; then the simplified-combo step, heavy into the launcher, and light into the next light.
  - Also covers air attacks (one per jump), landing lag, dodge (backstep, or sidestep with a direction; cooldown and invulnerability), and the parry window (wider with the WIDE and WIDEST assists).

### 2.3 Movement, depth and camera (BR-MOV, BR-CAM)

- **`Movement`**:
  - walking in x and depth;
  - jumps: gravity with a 32 px apex over 32 ticks (U2 deviation 2);
  - knockback slide with friction;
  - landing: a launched or thrown fighter lands into knockdown;
  - clamps to the floor and to the camera view (`VIEW_HALF` minus the margin).
- **`CameraRig`**: follows the players' midpoint, clamped to the stage.

### 2.4 Hits (BR-HIT, BR-DEF, BR-JUG)

- **`HitSearch`**: a sort-and-sweep over the hurtboxes on x. It checks height and depth tolerance, and the air or ground mask, and allocates nothing per tick (the box is held in fields). An oracle test compares it against a brute-force search (P14).
- **`CombatResolver`**:
  - parry, block and armour;
  - damage, with friendly fire and the damage assist;
  - meter gain, and hit-stop scaled by the hit-stop setting;
  - reactions: hitstun, launch, knockdown, and juggles. Each juggle hit relifts the target by 3 px, 20% less each time, and the target becomes untouchable at the cap of 5;
  - KO;
  - the `HIT_LANDED` event, which carries everything the view and audio need.

### 2.5 Grabs and throws (BR-GRAB)

`GrabSystem` covers:

- the grab from the light and heavy chord, or a whiff;
- holding, with up to three strikes (light);
- the break when the hold time (`grab_hold_ticks`) runs out;
- four throws from heavy with a direction: forward (no direction also throws forward), back, up and down;
- thrown bodies that hit other fighters (`source = body`);
- placement of the held fighter after movement.

### 2.6 Meter, super and team attack (BR-MET)

`MeterSystem` covers:

- meter gain from dealing, taking and blocking damage;
- the super, which needs one segment (`SUPER_NOT_READY` otherwise, which shakes the gauge);
- the team attack, which needs two segments from each of at least two players. Otherwise it is refused with `TEAM_ATTACK_UNAVAILABLE`. Its strike lands at the end of start-up.

Properties P12 and P21 cover the meter bounds and team-attack spending.

### 2.7 Dummies and debug (BR-DBG, PAT-DET-08)

- **`DummyBrain`**: stand, block, or attack every 90 ticks (staggered by id), with health refills.
- **Debug commands**: the F4 to F7 keys and the Back pad combos go to the simulation as debug commands. Replays record them (format 2), and each change is confirmed by a notice.
- **Release builds**: no debug keys (the file is left out of the export and created only when debug is on), no dummies (`GameSession.play_stage`), and no stress stage. `test_release_build.gd` checks all three.

### 2.8 View, effects and audio (BR-FX, BR-AUD, U2-NFR-PRF-04, PRF-10)

- **Layers**: floor marks (16, each lasting 240 frames), shadows, fighters drawn in depth order, effects, the hitbox overlay, then a flash layer above the game.
- **`FxView` limits**: 32 sparks and 128 blood drops. Blood is FULL (12 drops), REDUCED (5) or OFF.
- **Shake and flash**: a heavy hit and a super shake the screen, and a super and a parry flash it. All are scaled by the settings and use whole pixels.
- **Node count**: stays the same over 600 stress ticks (PRF-04).
- **`AudioView`**:
  - 12 players with priorities; a higher-priority sound takes back the oldest lowest-priority player;
  - at most 3 copies of one sound start per frame;
  - one sound per event kind, from 13 Kenney CC0 placeholders. Each is listed in the manifest, and a test checks that each has a file and a manifest row.

### 2.9 Test run counts and CI (PAT-TST-04)

- **Run counts**: `PBT_RUNS` overrides every property's run count; fight properties default to `Pbt.FIGHT_RUNS` (30).
- **CI**: runs the checks, the tests, and the 5-minute stress run.
- **Nightly**: the nightly workflow runs the whole suite with `PBT_RUNS=1000` and prints every seed to the job summary.

---

## 3. Tests

| Area | Property tests | Example tests |
|---|---|---|
| Input buffer | P17 buffered presses and chords | window, chord, used presses |
| Action state machine | | 19 (priorities, cancels, air, dodge, parry assists, simplified combos) |
| Movement and camera | P16 fighters stay on the floor and in view | jump apex, landing, camera follow |
| Hit search | P14 matches the brute-force oracle | heights, depth, masks |
| Combat resolver | P13, P15, P19, P22 | 22 (block, parry, armour, damage assist, friendly fire, juggle cap, KO, hit-stop scale) |
| Grabs | P23 the held fighter stays placed | strikes, all four throws, break, whiff, body hits |
| Meter | P12 bounds; P21 team spending | super ready and not ready; team with 1 and 2 players |
| Full tick and dummies | P18 snapshot/restore round trip with combat; P20 dummies refill | dummy modes, debug commands |
| Data | | move compiler (14), all shipped data valid |
| View, audio, UI | | fight view (13), audio (7), gauges, release build (5) |
| Golden replays | | U1 boxes (re-recorded, §4) and U2 combat, with its coverage checklist |

Test run counts: 30 cases for each fight property in the push suite. Every property also runs 1000 cases nightly.

---

## 4. Measured Budgets (on this Steam Deck)

| Budget | Requirement | Measured |
|---|---|---|
| Tick, CI benchmark on the stress stage | Median under 2 ms | Median about 1.1 ms (benchmark test, 600 ticks) |
| Tick with combat, full stress run | Under 4 ms | Median 1.5 ms, worst 2.4 ms over 18,000 ticks |
| View layers, effects, audio and gauges | 3 ms or less per frame | Median 0.1 ms. The worst single frame was 4.6 ms (headless, sounds and effects at maximum), so it is over budget; to be checked against the real window's `view_ms` at the gate |
| 5-minute headless run (REL-03) | No engine errors | 18,000 ticks, no errors or warnings (also none at exit) |
| Test suite | Under 2 minutes | About 47 s |
| Playtest export | 500 MB or less | 72.7 MB |
| Placeholder sounds | 50 MB or less added memory | 136 KB on disk |
| Frame pacing on the Deck, view time in a real window | U1-NFR-PRF-01, U2-NFR-PRF-01 | To be captured with F9 at the playtest gate |

---

## 5. Deviations from the Design

1. **Input buffer**: it stores one press tick per button and a used flag, not a 16-frame ring. It behaves the same for the window rules, is cheaper, and allocates nothing.
2. **Jump speed** is 992 (it was 1024), which gives an exact 32 px apex over 32 ticks.
3. **Simplified combos**: the queue lives in the action state machine, not in the input buffer.
4. **Text check**: `check_player_text.py` now allows dotted text keys (`dummy.mode.stand`) and `res://` and `user://` paths, which are not player text. Each has a unit test.
5. **Audio buses**: `default_bus_layout.tres` was added, giving the SFX bus that `AudioView` plays on.
6. **U1 golden replay re-recorded**: U2 changes what the same inputs do. LIGHT presses now attack, the jump speed changed, and the state hash covers the new fighter fields. The reason is in the Step 18 commit.
7. **U2 golden replay**: it is recorded from a readable input script (`u2_combat.inputs.json`), authored once by a scripted director tool. It runs 1920 ticks, a whole number of seconds, so the last recorded hash is the final one. Its juggle to the cap uses both players, because one player's lights can't keep a launched target in reach.
8. **Debug keys**: in release builds they are left out of the export and created only at run time, instead of being a node that frees itself.
9. **Playtest launch option**: `-- --stage=<id>` (playtest and editor builds only) plays another stage, so the gate's stress capture can run on the Deck.
10. **Lint fixes**: `HitSearch._scan` reads its box from fields, and `Movement` has a `_slide` helper. Both are needed for gdlint, and behaviour is unchanged (both golden replays still pass).
11. **Audio at exit**: `AudioView.stop_all()` stops every sound and drops its stream when the view leaves the tree. Before this, a sound still playing at quit was reported by the engine as leaked. The stress tool also waits 30 frames after stopping the sounds before it quits.

### Changes from the first playtest (2026-12-13)

12. **Steam keys in Desktop Mode** (feedback items 1 and 3):
    - **Cause:** in SteamOS Desktop Mode, Steam's desktop controller layout sends a keyboard key with each Deck button (A = Enter, B = Escape, Y = Space), about 16 ms before the pad button (traced on the Deck). One A press therefore joined both the keyboard and the pad, and B (dodge) paused the game for the keyboard player.
    - **Fix:** while a Steam Deck controller is connected, `SteamKeyFilter` (`input/steam_key_filter.gd`) holds those menu keys for up to 60 ms and drops each one whose matching Deck button follows. Gameplay keys are not filtered.
    - **Recommended setup:** launch the playtest build through Steam (Add a Non-Steam Game). Steam then gives it a gamepad layout and sends no keys.
13. **Quit to desktop** (feedback item 4): the pause menu is now Resume, Quit to title, Quit to desktop, and the cursor wraps. Quit to desktop saves the settings first. While a controller is missing, Accept does nothing until the player moves to a quit line, as before.
14. **Start closing the pause menu** (feedback item 2): not reproduced. In Desktop Mode no Start press reached the game in the input trace. Retest with the build launched through Steam.
