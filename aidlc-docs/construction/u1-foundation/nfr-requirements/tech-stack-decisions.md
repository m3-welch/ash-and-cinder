# U1 Foundation: Tech Stack Decisions

**Sources**: `u1-foundation-nfr-requirements-plan.md` (Q1 to Q8), Application Design Q1 to Q8, `requirements.md` NFR-PLAT, NFR-TST, NFR-MNT
**Versions checked**: 2026-12-13

These decisions apply to the whole project. Later units may add tools, but changing anything here goes back through an NFR stage with your approval.

---

## 1. Summary

| Area | Decision | Version | Plan answer |
|---|---|---|---|
| Engine | Godot (standard build, not .NET) | **4.8-stable**, locked to 4.8.x patches | Q1 A |
| Language | GDScript, fully typed, warnings as errors | ships with the engine | Q8 A |
| Test runner | gdUnit4, run headless | **v6.2.3**, kept in `addons/gdUnit4/` | Q2 A |
| Property-based testing | In-house **PbtLib** (TOOL-02) on gdUnit4 | project code | Q2 A |
| Sim numbers | Fixed-point integers, 1/256 pixel | n/a | Q3 A |
| Random numbers | Seeded PCG32 in GDScript (SimRng) | n/a | Application Design |
| CI | GitHub Actions on `ubuntu-latest` | pinned action versions | Q4 A |
| Format and lint | gdtoolkit (`gdformat`, `gdlint`) | 4.x line, pinned in `tools/requirements-ci.txt` | Q8 A |
| Save format | JSON envelope with SHA-256 checksum, no signing | n/a | Q7 A, U1 FD |
| Export | Linux x86-64 (Deck is Linux); Windows later as a bonus | 4.8-stable export templates | NFR-PLAT-01 |

---

## 2. Engine: Godot 4.8

- **Why**: NFR-PLAT-02 asks for the latest stable 4.x when Construction starts, which is 4.8-stable. It has native Linux export, and Deck runs the Linux build directly.
- **Lock**: The version is recorded in `project.godot` (`config/features`), in the CI workflow and in `tools/godot-version.txt`. Patch updates (4.8.x) are taken after the CI suite passes. A minor upgrade (4.9) is a decision for you.
- **Renderer**: **Compatibility** renderer (OpenGL ES 3 / WebGL 2 level). A 384x216 pixel-art game does not need Forward+, Compatibility starts faster and uses less power on Deck (U1-NFR-PRF-05 and PRF-08), and it works on more Windows machines. It can be changed later if lighting effects need it; that would be decided in U3.
- **Alternative considered**: 4.7.2, which has had more patch releases. Rejected because 4.8 is stable and the slice will take months, by which time 4.8 will have had patch releases too.
- **Not used**: Godot .NET/C#. Typed GDScript was chosen in Application Design. It needs no extra runtime, exports more simply to Deck, and keeps every source file reviewable (NFR-MNT-03).

## 3. Testing: gdUnit4 plus PbtLib

### 3.1 gdUnit4 v6.2.3

- **Why** (Q2 A): typed assertions, a scene runner with input simulation for the input and menu tests, a headless command-line runner and JUnit XML reports, which GitHub Actions shows.
- **How it is included**: the addon is copied into `addons/gdUnit4/` at the pinned tag and committed, so a checkout has everything needed to run the tests. Its licence (MIT) is recorded in the asset manifest.
- **Alternative considered**: GUT v9.7.1. It is simpler but has weaker scene and input simulation and reporting.

### 3.2 PbtLib (TOOL-02): meets rule PBT-09

No GDScript framework offers property-based testing with shrinking, so the project builds a small one. It is project code, kept in `tests/tools/pbt/` and versioned with the repo, which counts as the dependency PBT-09 requires.

| PBT-09 requirement | How PbtLib meets it |
|---|---|
| Custom generators for domain types | A `Gen` type made from parts: integer ranges, choices, arrays, records, `map` and `filter`. Domain generators live in `tests/tools/pbt/generators/` (InputFrame streams, ProfileData, SettingsModel change sequences, rebind sequences, window sizes, save-damage operations) |
| Automatic shrinking | Each generated value keeps the random choices that made it. On failure, PbtLib shrinks those choices (remove pieces, shrink numbers towards their smallest allowed value) and re-runs the property until no smaller failing case exists. This keeps shrunk values valid for the domain without writing a shrinker for every type |
| Seed reproducibility | Every run uses one 64-bit seed, from the `PBT_SEED` environment variable if set, otherwise a fresh one. The seed is **printed at the start of every run** and again on failure, with the shrunk input. Setting `PBT_SEED` reruns the exact case |
| Runner integration | Properties are written as gdUnit4 test functions calling `Pbt.check(gen, property, runs)`. A failure is a normal gdUnit4 assertion failure, so it appears in the JUnit report and fails CI |

- **Defaults**: 100 cases per property on CI and locally; 1,000 for a nightly or on-demand "deep" run (`PBT_RUNS`). Shrinking is limited to 1,000 steps so a run cannot hang.
- **Testing the tester**: PbtLib has its own example tests (a known failing property must shrink to a known minimal value; the same seed must give the same sequence).
- **Randomness**: PbtLib uses its own PCG32 instance, separate from the game's SimRng, so test generation never affects game determinism.

## 4. Fixed-point numbers in the simulation (Q3 A)

- **Format**: GDScript `int` (64-bit) with 8 fractional bits. One pixel is 256 units. Speeds are units per tick. Timers are whole ticks.
- **Helper**: `core/sim/fixed.gd` (class `Fx`) holds constants and pure functions: `from_px`, `to_px_floor`, `mul`, `div` (rounding towards negative infinity, the same on every platform), `clamp`, and integer `isqrt` if ever needed.
- **Angles and curves**: no trigonometry in the sim. Directions are 8-way, from the input rules. Arcs (jumps, knockback) use per-tick speed and gravity integers. Any curve a move needs is a lookup table in move data.
- **Boundary with the view**: view code reads `Fx.to_px_floor` (or a float for smoothing between ticks) and never writes back to the sim.
- **Why**: identical results on every OS and CPU, which the golden replay hash and later online co-op rely on (U1-NFR-DET-01 to 03).
- **Alternative considered**: float. Simpler, but results can differ between platforms, especially in maths library functions, which would break cross-platform replays and rollback.

## 5. CI: GitHub Actions (Q4 A)

One workflow, `.github/workflows/ci.yml`, on every push and pull request:

| Job | Steps | Fails when |
|---|---|---|
| `checks` | Install gdtoolkit from the pinned requirements file; `gdformat --check .`; `gdlint`; the project's own Python check scripts in `tools/` (sim purity, banned calls, hard-coded strings, binary resources, asset manifest) | Any finding |
| `test` | Download and cache Godot 4.8-stable for Linux (cache key is the version); `godot --headless --import`; run gdUnit4 headless with JUnit output; print `PBT_SEED`; check the golden replay hash; upload the report | Any failing test, any engine error or warning in the log, or a hash mismatch |
| `export` | Only on the unit-end tag or when started by hand: download and cache the export templates (about 1.35 GB); export the Linux build; check its size; upload it as the playtest build | Export error, or size of 500 MB or more |

- **Cost**: the export templates are downloaded only for the export job and cached, so most pushes use only the small editor download.
- **Seeds**: CI uses a fresh seed on every run and logs it (PBT-08 allows either fixed or logged seeds; fresh seeds find more bugs over time). A failing seed is added as an example regression test (PBT-10).
- **Same in the cloud session**: the same commands run in AI-DLC cloud sessions through `tools/ci_local.sh`, so CI and local results match.

## 6. Code quality (Q8 A)

- `project.godot` sets these GDScript warnings to **Error**: `untyped_declaration`, `unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`, `unused_variable`, `unused_parameter`, `shadowed_variable`. These stay at **Warning**: `inferred_declaration`, `return_value_discarded` and `integer_division` (fixed-point maths goes through `Fx.div`). Warnings still fail CI, because CI fails on any warning in the log. The exact list is fixed in code generation.
- gdtoolkit's `gdformat` decides formatting, so there are no style debates; `gdlint` config is in `.gdlintrc` (line length 100, naming rules matching the Godot style guide).
- Project check scripts in `tools/` are Python 3 with no dependencies outside the standard library.

## 7. Save data (Q7 A)

- JSON envelope `{"magic":"ASHC","format_version":N,"checksum":"<sha256 hex of data>","data":{...}}`, written to `user://` with temp-file-flush-rename.
- The checksum detects accidental damage only. There is no signing, encryption or obscuring; players may edit their own saves.
- Parsing uses `JSON.parse` into plain dictionaries and arrays, checked field by field. It never uses `str_to_var` or loads resources from `user://`.

## 8. Export and platforms

| Target | When | Notes |
|---|---|---|
| Linux x86-64 | Every unit end | Also the Deck build. Packed `.pck` embedded in the executable; feature tag `playtest` added for playtest builds (enables the debug overlay, BR-DBG-01) |
| Steam Deck | Every playtest gate | Same Linux build, copied to the Deck and added as a non-Steam game until a Steam page exists |
| Windows x86-64 | Bonus, after the slice works on Linux | Same templates; adds a Windows job to CI then |

## 9. Tools needed by contributors

| Tool | Version | Why |
|---|---|---|
| Godot editor | 4.8-stable (standard) | Development and headless test runs |
| Python | 3.10 or later | gdtoolkit and the check scripts |
| gdtoolkit | Pinned in `tools/requirements-ci.txt` | Format and lint |
| Git | Any recent | Source control |

The setup steps are written down in the repo's README during U1 code generation.
