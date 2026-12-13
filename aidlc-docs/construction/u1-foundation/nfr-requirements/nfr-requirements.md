# U1 Foundation: NFR Requirements

**Unit**: U1 Foundation (application shell, simulation loop, input, settings, save, determinism, scaling, debug overlay)
**Sources**: `requirements.md` (NFR-PLAT, NFR-PRF, NFR-INP, NFR-TST, NFR-MNT, NFR-THS), U1 functional design, `u1-foundation-nfr-requirements-plan.md` (Q1 to Q8)

U1 sets the project-wide budgets and quality gates. Later units inherit everything here. They only add budgets for what they own, such as entity counts in U2 and U4 or art memory in U3.

Each requirement has an ID (`U1-NFR-<area>-NN`), a target and how it is checked. "Deck" means a Steam Deck (LCD or OLED) running the Linux export in handheld mode at 1280x800.

---

## 1. Performance

| ID | Requirement | Target | How it is checked | Traces |
|---|---|---|---|---|
| U1-NFR-PRF-01 | Frame pacing ("locked 60 fps", Q5 answer B) | During the **worst-case run**, at least **99%** of frames are within **16.7 ms** and **no** frame is over **33.3 ms** | Frame-time capture from the playtest-build overlay, run on a Deck; result logged to a CSV file and summarised in the unit's code summary | NFR-PRF-01 |
| U1-NFR-PRF-02 | Simulation tick cost | One sim tick takes **under 4 ms** at worst on Deck (about a quarter of the frame) | Timing per tick in the debug overlay; a headless benchmark test that fails if the median tick of a scripted heavy scene is over **2 ms** on the CI runner | NFR-PRF-02 |
| U1-NFR-PRF-03 | Fixed tick | Simulation runs at exactly 60 ticks per second of game time, with at most 4 catch-up ticks per frame (BR-LOOP) | Unit tests on the tick accumulator; P-series property tests | NFR-PRF-02 |
| U1-NFR-PRF-04 | Input latency | An input read in frame N is applied in the sim tick of frame N. No extra frame of buffering beyond the engine's own | Test: InputFrame produced and consumed in the same frame; manual check with the overlay's input display | NFR-PRF-03 |
| U1-NFR-PRF-05 | Launch time | From launch to an interactive title screen in **5 s or less** on Deck (warm cache) | Timed from the process start time to the first title-screen frame; logged by the playtest build | Q6 |
| U1-NFR-PRF-06 | Memory | Resident memory **1.5 GB or less** during the worst-case run on Deck | Godot performance monitors (static and video memory) logged with the frame times; `ps` resident memory check | Q6 |
| U1-NFR-PRF-07 | Download size | Exported slice build (Linux, packed) **under 500 MB** | CI step fails the export job if the artefact is 500 MB or larger | Q6 |
| U1-NFR-PRF-08 | Battery | At least **3 hours** of handheld play on a full Deck battery (LCD model), with the 60 fps cap and vsync on | Manual test at slice end (battery percentage over a 30-minute session, extrapolated) | Q6 |
| U1-NFR-PRF-09 | Save cost | A save write (temp file, flush, rename) finishes in **under 50 ms** and never on a frame that is running sim ticks for combat; saves happen only at checkpoints, in menus and on exit | Timed test on CI; rule review | BR-SAVE |

**Worst-case run (definition used by PRF-01, 02 and 06):** 5 minutes covering 4 players (3 pads and 1 keyboard), the largest enemy wave in the slice, and the boss fight with all effects at their highest settings. Until U4 to U6 exist, U1 uses a **synthetic stress scene**: 4 placeholder players and 40 placeholder actors with hitboxes moving every tick. It is replaced by the real scene when U6 is done.

**Frame cap:** vsync on by default with a 60 fps cap. The sim never runs faster than 60 Hz whatever the display refresh rate (BR-LOOP).

---

## 2. Determinism (required for tests now and online co-op later)

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U1-NFR-DET-01 | Fixed-point numbers (Q3) | All positions, speeds, distances and timers in `sim/` are **integers**. Positions use **1/256 of a pixel** (8 fractional bits). No `float`, `Vector2`, `sin`, `cos`, `sqrt` or engine physics inside `sim/` | CI lint script fails on banned types and calls in `sim/**/*.gd`; code review |
| U1-NFR-DET-02 | Same inputs give the same result | Replaying a recorded input stream from the same seed gives an identical `state_hash` at every tick | Property test: random input streams are run twice and compared (P-series); a replay test on CI |
| U1-NFR-DET-03 | Same result across platforms | The golden replay hash matches on Linux x86-64 (CI) and on Deck; Windows matches when it is built | Golden replay file plus expected hash, checked on CI on every push; manual Deck run at each unit end |
| U1-NFR-DET-04 | Randomness | Only the seeded PCG32 in the sim; no `randi()`, `randf()` or wall-clock time | CI lint script |
| U1-NFR-DET-05 | Ordered iteration | Sim never relies on Dictionary order of unknown keys, or on node order from the scene tree; entities are processed in ID order | Code review; DET-02 property test |

---

## 3. Reliability

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U1-NFR-REL-01 | Crash-safe save | A crash or power loss at any point during a save leaves either the old or the new save, never a broken one | Test of the temp-file-and-rename sequence with a failure injected at each step |
| U1-NFR-REL-02 | Damaged save recovery | A damaged or unreadable save never crashes the game: a copy is kept, defaults are loaded and a notice is shown (BR-SAVE) | Property test: random byte damage to valid saves never raises an error and always gives a valid profile |
| U1-NFR-REL-03 | Controller disconnect | Unplugging a controller mid-play pauses the game and shows a prompt; reconnecting resumes. No crash or lost input slot | Unit tests on the join and disconnect state machine; manual Deck test |
| U1-NFR-REL-04 | No errors in normal play | The worst-case run prints no Godot errors or warnings | Headless smoke run on CI fails on any `ERROR`/`WARNING` line in the log |
| U1-NFR-REL-05 | Save format versions | Saves record `format_version`; older versions are upgraded by migration functions, and newer unknown versions are treated as damaged (kept, not overwritten) | Round-trip and migration tests |

---

## 4. Maintainability and code quality (Q8: strict)

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U1-NFR-MNT-01 | Static typing | Every variable, parameter and return value is typed. Godot's untyped-declaration and unsafe warnings are set to **Error** in `project.godot` | Project settings checked by a CI script; any warning fails the headless import |
| U1-NFR-MNT-02 | Formatting and lint | `gdformat --check` and `gdlint` pass with zero findings | CI step |
| U1-NFR-MNT-03 | Layers | `sim/` code never references `view/`, `ui/`, `Node` or engine singletons other than allowed pure helpers (BR-DET) | CI lint script on imports and class names |
| U1-NFR-MNT-04 | Text-only sources | Scenes and resources are saved as `.tscn`/`.tres`, never binary | CI check that no `.scn`/`.res` files are committed |
| U1-NFR-MNT-05 | Data apart from code | Tunable values (dead zone, mash interval, scaling, defaults) live in `.tres` data or a constants file, not scattered literals | Code review |

---

## 5. Testing

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U1-NFR-TST-01 | Headless tests on every push | The full gdUnit4 suite runs headless in GitHub Actions on every push and pull request | CI workflow |
| U1-NFR-TST-02 | Suite speed | The full U1 suite finishes in **under 2 minutes** on CI, not counting the Godot download (which is cached) | CI timing |
| U1-NFR-TST-03 | Property-based tests (PBT-02, 03, 07, 08) | U1 properties P1 to P11 from the functional design each have a property test with a domain generator; failures print the seed and the shrunk input; CI logs the seed of every run | PbtLib output; CI log |
| U1-NFR-TST-04 | Example tests alongside (PBT-10, advisory) | Key scenarios (default bindings, a known save file, the 3x scale on Deck) also have example tests with fixed expected values | Test files mirror the feature folders (`tests/core/...`); property tests are named `test_prop_*` and kept in their own files, apart from example tests |
| U1-NFR-TST-05 | Playtest build | The end of each unit produces a downloadable Linux playtest build from CI | CI artefact |

---

## 6. Usability (U1's share)

| ID | Requirement | Target | How it is checked |
|---|---|---|---|
| U1-NFR-USE-01 | Deck works with no setup | Steam Deck built-in controls are player 1 with the default layout on first launch | Manual Deck test |
| U1-NFR-USE-02 | Pixel-perfect output | Whole-number scaling, no smoothing, decorative frame fills the rest (3x on Deck) | Screenshot test of the scale calculation at 1280x800, 1920x1080 and 2560x1440 |
| U1-NFR-USE-03 | Text stays readable | All shell text (menus, notices, debug overlay) is drawn on the native-resolution text layer, never smaller than the 3x-scaled pixel font on Deck | Review of the scene tree; manual check |
| U1-NFR-USE-04 | Translatable text | All player-facing text in U1 goes through translation keys | CI script that flags string literals passed to Label text in `ui/` |

---

## 7. Security (Q7: checksum only)

| ID | Requirement | Target |
|---|---|---|
| U1-NFR-SEC-01 | Save integrity | SHA-256 checksum detects accidental damage only. Players may edit their own saves; there is no signing, obscuring or anti-cheat |
| U1-NFR-SEC-02 | Safe save parsing | Save loading reads JSON data only. It never loads Godot resources or objects from save files (no `str_to_var` with objects, no `.tres` from the user folder), so a crafted save cannot run code |
| U1-NFR-SEC-03 | Writes stay in the user folder | The game writes only inside `user://` |

The Security extension is disabled for this project. These three items are basic engineering hygiene, not extension rules.

---

## 8. Categories that do not apply

| Category | Why not |
|---|---|
| Scalability | One local machine with at most 4 players; there is no server or shared load. Entity-count budgets come with U2 and U4 under the performance budget above |
| Availability | Offline game with no service to keep running. Recovery from crashes and damaged saves is covered under Reliability |
| Compliance and privacy | No accounts, network or personal data in the slice. Steam integration is out of the slice's scope |

---

## 9. Extension compliance (this stage)

| Rule | Status | Notes |
|---|---|---|
| PBT-09 Framework selection (blocking) | Compliant | In-house PbtLib on gdUnit4, documented in `tech-stack-decisions.md` §3. Custom generators, shrinking, seeds and runner integration are required features; added to the repo as project code in U1 code generation |
| PBT-08 Shrinking and reproducibility (blocking) | Compliant (requirement set) | U1-NFR-TST-03: shrinking on, seed on failure, seed logged on CI, PBT in CI. Verified in code generation |
| PBT-07 Generator quality (blocking) | Compliant (requirement set) | Domain generators (InputFrame, ProfileData, SettingsModel, byte damage) are required and kept in `tests/tools/pbt/generators/`. Verified in code generation |
| PBT-02, PBT-03 (blocking) | N/A at this stage | Properties were identified in functional design; tests are written in code generation |
| Other PBT rules (advisory) | Noted | PBT-10 is reflected in U1-NFR-TST-04 |
| Security, Resiliency extensions | Disabled | Skipped as configured |
