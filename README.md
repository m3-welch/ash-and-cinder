# Ash and Cinder

A dark, serious medieval beat 'em up in pixel art for one to four players on one screen,
made with Godot 4.8. It is built with the AI-DLC workflow: the planning documents, every
question and answer, and each approval are in `aidlc-docs/`.

The project is at **U1 Foundation**, the technical base. You can join up to four players,
move a placeholder box each on a test floor, and pause. Combat, art and story arrive in the
later units (see `aidlc-docs/inception/application-design/unit-of-work.md`).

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
| Move | W A S D | D-pad or left stick |
| Pause | Esc | Start |
| Menu up and down | W / S or arrows | D-pad or left stick |

Only one player can use the keyboard. On the join screen, any joined player presses Start or
Enter to begin.

## Tests and checks

```sh
tools/ci_local.sh            # everything CI runs: checks, then tests
tools/ci_local.sh checks     # gdformat, gdlint, repository checks and their unit tests
tools/ci_local.sh test       # script compile check, then the gdUnit4 suite (headless)
tools/run_tests.sh res://tests/core/sim   # one folder or file
```

- Tests use **gdUnit4** (vendored in `addons/gdUnit4/`) and the project's own
  property-based testing library in `tests/tools/pbt/`.
- Each property test prints its seed, for example `PBT P5 determinism seed=123 runs=100`. To
  repeat a failure, set `PBT_SEED=123`. Set `PBT_RUNS=1000` for a deeper run.
- Any engine error or warning in the log fails the run, even if every test passed.
- Reports go to `reports/` (JUnit XML and HTML).
- The golden replay `tests/golden/u1_boxes.replay.json` must reproduce its recorded state
  hashes. If a simulation change is meant to change results, run `tools/update_golden.sh` and
  say why in the commit message.

## Playtest builds and bug reports

Playtest builds (the `Linux Playtest` export, or any run from the editor) include the debug
tools:

| Key | Pad | Action |
|---|---|---|
| F3 | Back + Start for 1 s | Show or hide the overlay: frame and tick times, input per player, state hash |
| F8 | Back + LB for 1 s | Save a bug report |
| F9 | | Save the frame times (with memory use) as CSV |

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

To try a setting without a menu (U1 has none yet), pass it at launch. For example:
`"$GODOT_BIN" --path . -- --set=rules.friendly_fire=true`.

## Export

```sh
tools/ci_local.sh fetch-templates   # once: Godot export templates (about 1.35 GB)
tools/ci_local.sh export            # Linux playtest build in export/linux-playtest/
```

CI exports automatically on `u*-done` tags, or when started by hand with the export option.
The `Linux Release` preset leaves out the playtest tools.

## Layout

| Folder | Contents |
|---|---|
| `core/sim/` | The deterministic simulation: whole numbers only, no engine nodes (checked in CI) |
| `core/view/`, `core/ui/`, `core/app/` | Drawing, the placeholder menus, the main scene |
| `core/debug/` | Playtest tools |
| `input/` | Bindings, input mapping and player slots, independent of devices |
| `services/` | Autoloads: GameSession, InputService, SettingsService, SaveService; Loc |
| `data/` | Game data and tunables as text resources |
| `locale/strings.csv` | All player-facing text |
| `tests/` | Tests, mirroring the folders above |
| `tools/` | Test runners, check scripts, CI helper |
| `assets/manifest.csv` | Source, licence and approval of every asset |
| `aidlc-docs/` | AI-DLC requirements, design, plans and audit log |
