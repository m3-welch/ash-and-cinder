# U2 Next Steps (handoff)

**Written**: 2026-12-13, at the end of the U2 code generation session.
**For**: the next agent (or person) who picks up this project.
**Branch**: `claude/confident-pasteur-ioj4ii`, pushed to PR #1 (<https://github.com/m3-welch/ash-and-cinder/pull/1>).

---

## 1. Where things stand

- **Workflow**: AI-DLC, CONSTRUCTION phase. Read `CLAUDE.md` and `aidlc-docs/aidlc-state.md` first. The audit log is `aidlc-docs/audit.md`: append to it, never overwrite it.
- **U1 Foundation**: done and approved.
- **U2 Movement and Combat Core**: code generation is complete (all 21 plan steps are ticked in `aidlc-docs/construction/plans/u2-combat-core-code-generation-plan.md`). The stage is **waiting for the user's approval**: the standard 2-option message (Request Changes or Continue to Next Stage) has been shown, and the user has not chosen yet.
- **First playtest done**: the user reported four items. Three are fixed and one needs a retest (see §3).
- **Verification at handoff**: on the Steam Deck, every check passes and 304 tests pass. Both golden replays reproduce, the 5-minute headless stress run is clean, and the Linux playtest export is 72.7 MB.

Details are in:

- `code-summary.md`: files, how each rule is met, measured budgets, and every deviation (§5, items 1 to 14).
- `playtest-gate.md`: the U2 gate checklist (U2-NFR §8).

---

## 2. What has to happen next, in order

1. **The user finishes the playtest gate** on the Deck by working through `playtest-gate.md`:
   - every combat rule;
   - the stress capture with F9;
   - every effect setting at 0 and at 100;
   - their sign-off on the feel.

   They should launch the build **through Steam** (see §3). Record the results in `code-summary.md` §4 and tick the checklist.
2. **Retest feedback item 2** (Start closing the pause menu) with the Steam launch. If it still happens, see §3.
3. **Check one budget**: in the headless stress run, the view's worst single frame was 4.6 ms, over the 3 ms budget (U2-NFR-PRF-01); the median is 0.1 ms. Compare it with the `view_ms` column of the F9 capture on the Deck. If real frames go over 3 ms, profile `FxView`, `AudioView` and `FighterLayer` on the stress stage.
4. **Retune numbers** if the user asks. Change data only (`data/fighters/standin/*.tres`, `data/config/sim_config.tres`) and log each change in the audit log. A change to the simulation's results needs `tools/update_golden.sh` and the reason in the commit message. If the change is large, re-author the combat script first with `tools/author_combat_script.gd` (see README).
5. **Get the stage approval**. When the user chooses "Continue to Next Stage", log it in the audit, mark U2 Code Generation approved in `aidlc-state.md`, and start **U3 The Four Champions** with Functional Design. The rules are in `.aidlc-rule-details/construction/functional-design.md`.

---

## 3. Open feedback from the first playtest

| # | User's report | Status |
|---|---|---|
| 1 | Pressing A on the Deck joined as P2; the keyboard became P1 without being touched | **Fixed** (`SteamKeyFilter`) |
| 2 | P2 (Deck) presses Start to pause, and the pause screen closes at once | **Not reproduced; retest** |
| 3 | P2 presses B to dodge, and the pause menu opens and closes | **Fixed** (`SteamKeyFilter`) |
| 4 | Wants a Quit to desktop option in the pause menu | **Done** |

**Cause of 1 and 3.** In SteamOS Desktop Mode, outside a Steam launch, Steam applies its desktop controller layout (`~/.steam/steam/controller_base/desktop_neptune.vdf`):

- A sends Enter, B sends Escape, and Y sends Space;
- X opens the on-screen keyboard;
- the ☰ button sends Tab.

An input trace on the Deck showed each key arriving from keyboard device 16, about 16 ms before the pad button.

`input/steam_key_filter.gd` handles this in the menus. While a controller named "Steam Deck" is connected, it holds Enter, Escape and Space for up to 60 ms, and drops each one whose matching pad button follows. Gameplay keys are read by polling, so they are **not** filtered: with a keyboard player joined, the Deck's Y still makes that player jump in a plain desktop launch.

**The recommended setup** is to add the playtest build to Steam (Games, then Add a Non-Steam Game, then pick `export/linux-playtest/ash-and-cinder.x86_64`) and launch it from the library. Steam then gives the Deck a gamepad layout and sends no keys. Launch options such as `-- --stage=u2_stress` go in the shortcut's Properties.

**Item 2.** In the trace, no Start press reached the game at all in Desktop Mode. The pause screen only resumes on Start, B or Accept from a joined player (`GameSession._on_pause_screen`). If it still closes instantly under a Steam launch:

1. Run an input trace while pressing Start once. The scratch tool used before was a Godot script logging `InputEventKey` and `InputEventJoypadButton` with times and device ids; it is easy to rewrite.
2. Look for a second Start, or a B or Escape, arriving with it.
3. A likely suspect is Steam sending both a virtual pad's Start and the raw Deck's Start, from two device ids.

---

## 4. Environment notes (this Steam Deck)

- **Godot**: `/home/deck/ash-and-cinder/.ci/godot/Godot_v4.8-stable_linux.x86_64`. Set `GODOT_BIN` to it. The export templates are installed under `~/.local/share/godot/export_templates/4.8.stable/`.
- **gdtoolkit 4.5.0**: in a venv at `.ci/venv` (git-ignored). Use `export PATH=$PWD/.ci/venv/bin:$PATH` before running `tools/ci_local.sh checks`.
- **Commands**:
  - everything: `tools/ci_local.sh checks test`
  - the 5-minute run: `tools/ci_local.sh stress`
  - the playtest build: `tools/ci_local.sh export`
- **`gh`**: runs inside a distrobox (`dev-zone`) that has no git, so always pass `-R m3-welch/ash-and-cinder`.
- **Placeholder sounds**: `assets/audio/placeholder/`, from Kenney Impact Sounds and Interface Sounds (CC0; the zips are in `~/Downloads`). Each file is listed in `assets/manifest.csv`.
- **GDScript gotchas** (warnings are errors here):
  - a `class_name` can't be aliased in a const;
  - pass Variants to typed arguments through typed locals;
  - don't shadow `name` or `before` in test suites;
  - gdUnit colours its diffs, so strip ANSI codes before reading a failure.
- **User preferences**:
  - ask one question at a time with AskUserQuestion;
  - don't push without asking;
  - end commit messages with the co-author line from the session's attribution rules.
