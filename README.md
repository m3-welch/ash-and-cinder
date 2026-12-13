# Ash and Cinder

A dark, serious medieval beat 'em up in pixel art for one to four players on one screen,
made with Godot 4.8. It is built with the AI-DLC workflow: the planning documents, every
question and answer, and each approval are in `aidlc-docs/`.

The project is at **U2 Movement and Combat Core**. Up to four players each control a
placeholder stand-in fighter on a test floor, with training dummies to hit: walking in depth,
jumping, a light string, heavies and a launcher, air attacks, grabs and four throws, juggles,
dodges, block or parry, a super and a team attack, with hit sparks, blood, screen shake and
placeholder sounds. The champions, art and story arrive in the later units (see
`aidlc-docs/inception/application-design/unit-of-work.md`).

## What you need

- **Godot 4.8-stable**, the standard build (not .NET):
  <https://github.com/godotengine/godot/releases/tag/4.8-stable>. The version is pinned in
  `tools/godot-version.txt`.
- **Python 3.10 or later**, for the check scripts.
- **gdtoolkit**, for formatting and lint: `pip install -r tools/requirements-ci.txt`.

Set `GODOT_BIN` to the Godot binary for the scripts below, for example
`export GODOT_BIN=~/bin/Godot_v4.8-stable_linux.x86_64`. Running `tools/ci_local.sh fetch-godot`
downloads Godot into `.ci/godot/` (ignored by git) instead.

## Run the game

Open the folder in Godot 4.8 and press Play, or run `"$GODOT_BIN" --path .`.

| | Keyboard | Controller or Steam Deck |
|---|---|---|
| Join, confirm | Enter or Space | A |
| Move (left, right, and up and down in depth) | W A S D | D-pad or left stick |
| Light attack (hold to repeat) | J | X |
| Heavy attack | K | Y |
| Jump | Space | A |
| Dodge (with a direction to sidestep) | L | B |
| Defend: block or parry, by the fighter's defence | U | LB |
| Super (needs a full meter segment) | I | RB |
| Team attack (needs a second player and two segments each) | O | RT |
| Pause | Esc | Start |
| Menu up and down | W / S or arrows | D-pad or left stick |

Only one player can use the keyboard. On the join screen, any joined player presses Start or
Enter to begin.

Combat moves:

- **Light string**: light up to three times. Heavy after a light is the **launcher**.
- **Air attacks**: light or heavy while jumping, one per jump.
- **Grab**: light and heavy together, near an enemy. While holding, light strikes, and heavy
  with a direction (or none for forward) throws forward, back, up or down.
- **Juggle**: hit a launched enemy while it is in the air, up to the juggle cap.

## Tests and checks

```sh
tools/ci_local.sh            # checks, then tests (CI also runs the stress step)
tools/ci_local.sh checks     # gdformat, gdlint, repository checks and their unit tests
tools/ci_local.sh test       # script compile check, then the gdUnit4 suite (headless)
tools/run_tests.sh res://tests/core/sim   # one folder or file
```

- Tests use **gdUnit4** (vendored in `addons/gdUnit4/`) and the project's own
  property-based testing library in `tests/tools/pbt/`.
- Each property test prints its seed, for example `PBT P5 determinism seed=123 runs=100`. To
  repeat a failure, set `PBT_SEED=123`. `PBT_RUNS=1000` overrides every property's run count
  for a deeper run (fight properties run 30 cases by default).
- The **nightly** workflow (`.github/workflows/nightly.yml`, daily or by hand) runs the whole
  suite with `PBT_RUNS=1000` and lists every property's seed in the job summary.
- Any engine error or warning in the log fails the run, even if every test passed.
- Reports go to `reports/` (JUnit XML and HTML).
- The golden replays must reproduce their recorded state hashes:
  - `tests/golden/u1_boxes.replay.json`: four players moving on the stress floor;
  - `tests/golden/u2_combat.replay.json`: the combat replay, recorded from the readable input
    script `tests/golden/u2_combat.inputs.json` (two players and two dummies, 1920 ticks:
    every move, a grab and all four throws, a juggle to the cap, a parry, a super and a team
    attack). The test also checks that the script still covers that list.

  If a simulation change is meant to change results, run `tools/update_golden.sh` and say why
  in the commit message. If the move data changes so much that the combat script stops
  covering the list, re-author it with
  `"$GODOT_BIN" --headless --path . -s res://tools/author_combat_script.gd`.
- `tools/ci_local.sh stress` (also in CI) plays the stress stage for 5 minutes headless through
  every view layer and fails on any engine error.

## Playtest builds and bug reports

Playtest builds (the `Linux Playtest` export, or any run from the editor) include the debug
tools:

| Key | Pad | Action |
|---|---|---|
| F3 | Back + Start for 1 s | Show or hide the overlay: frame and tick times, input per player, state hash |
| F8 | Back + LB for 1 s | Save a bug report |
| F9 | | Save the frame times (with memory use and view time) as CSV |
| F4 | Back + Y | Show or hide hitboxes and hurtboxes |
| F5 | Back + X | Cycle that player's defence: block, parry, super armour |
| F6 | Back + B | Cycle the dummies' mode: stand, block, attack |
| F7 | Back + RB | Add a training dummy (at 4, remove them all) |

A bug report is a folder in the user data folder, `bug_reports/<date-time>/`, holding:

- the replay of the last 10 minutes;
- the log;
- the settings;
- a screenshot;
- the build version and commit.

On Linux the user data folder is `~/.local/share/godot/app_userdata/Ash and Cinder/`. To replay
a report headless:

```sh
tools/replay.sh "<path to the report folder>"
```

If the game did not close properly last time, the playtest build offers a report on the next
launch.

The F4-F7 commands are recorded in replays, so a bug report replays them too.

To try a setting without a menu (there is none yet), pass it at launch. For example:
`"$GODOT_BIN" --path . -- --set=rules.friendly_fire=true`. To play another stage, pass
`--stage=<id>`, for example `-- --stage=u2_stress` for the stress stage with 40 attacking
dummies.

## Export

```sh
tools/ci_local.sh fetch-templates   # once: Godot export templates (about 1.35 GB)
tools/ci_local.sh export            # Linux playtest build in export/linux-playtest/
```

CI exports automatically on `u*-done` tags, or when started by hand with the export option.
The `Linux Release` preset leaves out the playtest tools: no debug keys or hitbox view, no
training dummies and no stress stage.

## Layout

| Folder | Contents |
|---|---|
| `core/sim/` | The deterministic simulation: whole numbers only, no engine nodes (checked in CI) |
| `core/sim/combat/` | Fighters, moves, hits, grabs, meter and the camera, inside the simulation |
| `core/view/`, `core/ui/`, `core/app/` | Drawing (fighters, effects, gauges), the placeholder menus, the main scene |
| `core/audio/` | Sounds for simulation events |
| `core/debug/` | Playtest tools |
| `input/` | Bindings, input mapping and player slots, independent of devices |
| `services/` | Autoloads: GameSession, InputService, SettingsService, SaveService; Loc |
| `data/` | Game data and tunables as text resources; moves and kits in `data/fighters/` |
| `locale/strings.csv` | All player-facing text |
| `tests/` | Tests, mirroring the folders above |
| `tools/` | Test runners, check scripts, CI helper |
| `assets/manifest.csv` | Source, licence and approval of every asset |
| `aidlc-docs/` | AI-DLC requirements, design, plans and audit log |
