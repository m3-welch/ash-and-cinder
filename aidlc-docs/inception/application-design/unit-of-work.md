# Units of Work: Ash and Cinder Vertical Slice

**Source**: `unit-of-work-plan.md` (approved): Q1 seven units; Q2 accessibility built inside each unit; Q3 a playtest build at the end of every playable unit; Q4 code-drawn shapes in units 1 and 2, asset packs from unit 3; Q5 resolution decided in unit 1, style references at the start of unit 3.

The game is one Godot application, so each unit is a **module**: a group of stories and components that is designed, built, tested and approved before the next unit starts.

**Expected Construction stages** are a starting point only. Each unit confirms them when it begins. FD is Functional Design, NFR-R is NFR Requirements, NFR-D is NFR Design, CG is Code Generation.

---

## Unit 1: Foundation

| | |
|---|---|
| **Purpose** | The skeleton everything else is built on, with the testing and tooling in place from the first commit |
| **Scope** | The Godot 4 project and settings (60 Hz physics tick, pixel-perfect scaling at the chosen native resolution); the core simulation (GameSimulation, WorldState, SimEvents, seeded RNG, snapshot and restore, state hash); the base data resource types; the GameSession tick loop and minimal app flow; InputService (device assignment, per-player bindings, Steam Deck, gamepad and keyboard defaults, rebinding logic, hold-instead-of-mash); SettingsService core; SaveService core (settings persistence, versioned and crash-safe); Loc; SimTestHarness; PbtLib; CI (headless tests, determinism check, sim purity check, hard-coded string check, asset list check); Linux export |
| **Components** | SIM-01, SIM-02, SIM-14, DATA-01 (base types), SVC-01 (loop and flow skeleton), SVC-02, SVC-03, SVC-04 (settings), SVC-05, VIEW-03 (scaling only), TOOL-01, TOOL-02, TOOL-03 |
| **Accessibility built here** | Per-player remapping logic (US-31) and hold-instead-of-mash (US-35, input side) |
| **Decisions made here** | Native resolution (Q5); Godot 4.x version, test framework, PBT approach (PBT-09), fixed-point or float positions (NFR-R) |
| **Playable at end** | No playtest gate (Q3): a box moving on a test floor, driven by a Deck, gamepad or keyboard, plus green CI |
| **Art** | Shapes drawn in code |
| **Expected stages** | FD (light: input model, settings schema, save format), NFR-R, NFR-D, CG |

## Unit 2: Movement and Combat Core

| | |
|---|---|
| **Purpose** | Get the feel of moving and fighting right, with one stand-in fighter against training dummies |
| **Scope** | Fighter, ActionStateMachine and InputBuffer; belt movement with depth, and jumping; light combos, heavy and air attacks; grab and throw; launch and juggle; dodge; super meter and supers; team attack (tested with 2+ local players through a debug join); hit-stop, knockback, sparks and blood; no friendly fire by default; per-player assists; basic WorldView, FxView, CameraView (follow) and AudioView with shapes and placeholder sounds |
| **Components** | SIM-03, SIM-04, SIM-05, SIM-06, SIM-07, VIEW-01 (basic), VIEW-02, VIEW-03 (follow), VIEW-04 (basic) |
| **Accessibility built here** | Shake, flash and hit-stop strength (US-33); blood setting (US-37); simplified combos (US-35, combat side); per-player assists (US-36) |
| **Playable at end** | **Playtest gate**: a stand-in fighter (one or more local players) against training dummies, using shapes that show hitboxes |
| **Art** | Shapes drawn in code, with an overlay that shows hitboxes and hurtboxes |
| **Expected stages** | FD (all core combat rules and numbers), NFR-R (effects budget), NFR-D (reusing effect objects), CG |

## Unit 3: The Four Champions

| | |
|---|---|
| **Purpose** | Turn the stand-in into four distinct classes, and bring in the first real art |
| **Scope** | ClassDef and MoveDef data for the Knight, Duelist, Brute and Archer; class defences (block, parry, never-flinch and stagger, depth-only sidestep, dodge only); the Archer's projectiles; the Brute's no-jump rule and upward halberd attack; class supers; sprite animation mapping; player markers that don't rely on colour; **2 to 3 style references for you to choose from**, then asset pack selection and the first asset-list entries; asset and prompt specifications for your AI art tool |
| **Components** | DATA-01 (class and move data), SIM-04 and SIM-06 (class defences), VIEW-01 (animation, markers) |
| **Accessibility built here** | Player identification that doesn't rely on colour (US-34, players) |
| **Playable at end** | **Playtest gate**: all four champions, 1 to 4 players, against dummies, with asset-pack art |
| **Art** | Asset packs (Q4), in the art direction you chose |
| **Expected stages** | FD (each class's kit and numbers), NFR-R (sprite and animation budgets, asset specifications), CG |

## Unit 4: Enemies and Group Behaviour

| | |
|---|---|
| **Purpose** | The Act 2 enemies, fighting as a coordinated group |
| **Scope** | EnemyDef data and EnemyBrain state machines for at least 3 possessed-villager types and at least 2 lesser-demon types; EnemyCoordinator (attack turns, spreading pressure across players); scaling waves by player count; readable attack warnings; a test arena with selectable waves |
| **Components** | SIM-08, SIM-09, DATA-01 (enemies and waves), VIEW-01 and VIEW-02 (enemy visuals, warnings) |
| **Accessibility built here** | Enemy warnings that don't rely on colour (US-34, warnings) |
| **Playable at end** | **Playtest gate**: the champions against villager and demon waves in a test arena, 1 to 4 players |
| **Art** | Asset packs |
| **Expected stages** | FD (behaviours, turn rules, scaling), NFR-R (enemy count against the tick budget), NFR-D, CG |

## Unit 5: Co-op Flow and the Plague Village

| | |
|---|---|
| **Purpose** | Turn the parts into a stage you can play from start to finish |
| **Scope** | Join and class select (one class per player); drop-in and drop-out; StageBuilder and the plague village scene (outskirts and pyres, shuttered streets, churchyard, up to the church doors); StageDirector (fight zones, camera locks, waves, checkpoints, story triggers); PartyManager (downed, revive, timeout, wipe and restore from checkpoint); ProgressionSystem (experience, levels, unlocks, Act 2 starting level); HUD; story told through the world, with short subtitled lines during play |
| **Components** | SIM-11, SIM-12, SIM-13, DATA-02, UI-01, UI-02 (join and class select), UI-03, VIEW-03 (zone locks) |
| **Accessibility built here** | Subtitles with adjustable size and background (US-32) |
| **Playable at end** | **Playtest gate**: the plague village from start to the church doors, 1 to 4 players, with checkpoints, revives and levelling up |
| **Art** | Asset packs; environment art for the village |
| **Expected stages** | FD (zones, checkpoints, revive, progression curve, story beats for your approval), CG. NFR-R and NFR-D are expected to be skipped (confirmed at unit start) |

## Unit 6: The Possessed Priest

| | |
|---|---|
| **Purpose** | The stage's climax |
| **Scope** | BossDef and phase data; BossController (phases, patterns, warnings, scaling); the burning-church arena; the boss introduction during play and the change into stage clear |
| **Components** | SIM-10, DATA-01 (boss), VIEW-01 and VIEW-02 (boss visuals) |
| **Accessibility built here** | Boss attack warnings that don't rely on colour, and the boss effects respecting the shake and flash settings |
| **Playable at end** | **Playtest gate**: the full slice, start to boss defeat |
| **Art** | Asset packs, or your approved AI-generated boss art if it is ready |
| **Expected stages** | FD (phases, attacks, numbers), CG. NFR-R and NFR-D are expected to be skipped |

## Unit 7: Front End, Settings, Saving and Performance

| | |
|---|---|
| **Purpose** | Make the slice complete, robust and smooth on Steam Deck |
| **Scope** | Title screen; pause menu (any player, resume after Deck sleep, restart from checkpoint, quit); the full settings menus that expose every option (controls and remapping, audio, video, accessibility, blood, friendly fire, assists); stage-clear screen and summary; saving progression and upgrading old saves; **a performance pass on Steam Deck** (4 players, the worst-case wave, the boss) |
| **Components** | UI-02 (title, pause, settings, stage clear), SVC-01 (full flow), SVC-04 (progression and migration), cross-cutting performance work |
| **Accessibility built here** | The menus that expose every accessibility option built in units 1 to 6 (Q2) |
| **Playable at end** | **Playtest gate**: the complete vertical slice |
| **Art** | Your approved AI-generated assets replace packs wherever they are ready |
| **Expected stages** | FD (menu flows, save format and upgrades), NFR-R (frame-time budget on Deck), NFR-D (optimisations), CG |

---

## Code Organisation Strategy (greenfield)

Per Application Design Q8, there is **one Godot project at the repository root**, organised **by feature**, with each feature split into `sim/` (rules) and `view/` (presentation). Units add to these folders; no unit owns a folder exclusively.

| Folder | Created in | Extended in |
|---|---|---|
| `project.godot`, `.github/workflows/`, `tools/`, `tests/tools/` | Unit 1 | All |
| `core/sim/` | Unit 1 | Unit 5 (snapshot use) |
| `services/` | Unit 1 | Units 5, 7 |
| `data/config/`, base resource scripts | Unit 1 | All |
| `characters/sim/`, `characters/view/` | Unit 2 | Unit 3 |
| `combat/sim/`, `combat/view/` | Unit 2 | Units 3, 4, 6 |
| `audio/` | Unit 2 | All |
| `data/classes/`, `data/moves/` | Unit 2 (stand-in) | Unit 3 |
| `assets/` plus manifest | Unit 1 (manifest) | Unit 3 onwards |
| `enemies/sim/`, `enemies/view/`, `data/enemies/`, `data/waves/` | Unit 4 | Unit 6 |
| `stage/sim/`, `stage/build/`, `stage/view/`, `stages/` | Unit 5 | Unit 6 |
| `party/sim/`, `progression/sim/` | Unit 5 | |
| `ui/` | Unit 5 | Units 6, 7 |
| `locale/` | Unit 1 | Units 5, 7 |
| `data/boss/` | Unit 6 | |

Tests sit beside the code they test, under `tests/` mirroring the feature folders (`tests/combat/...`), and are run headless in CI.
