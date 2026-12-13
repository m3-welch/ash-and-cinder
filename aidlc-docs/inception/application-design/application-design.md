# Application Design: Ash and Cinder Vertical Slice

This document brings the application design together in one place. The details are in:
- `components.md`: what each component is responsible for
- `component-methods.md`: interface signatures (typed GDScript)
- `services.md`: the services and how they coordinate the application
- `component-dependency.md`: the dependency rules and matrix, data flow and tick order

---

## 1. Design Decisions (from `application-design-plan.md`)

| # | Decision | Main reasons |
|---|---|---|
| Q1 | Game rules run as a **separate deterministic simulation** on a fixed 60 Hz tick; Godot nodes only draw and play sound | NFR-PRF-02, NFR-TST-01, FR-COP-03, NFR-MNT-02 |
| Q2 | **Typed GDScript** throughout | NFR-PLAT-01 and 02 (simplest Linux and Steam Deck export) |
| Q3 | **State machines per entity, driven by move data**, shared by players, enemies and the boss | FR-CLS-06, NFR-MNT-01 |
| Q4 | **Godot resources (`.tres`)** for game data | NFR-MNT-01, NFR-MNT-03 |
| Q5 | **A per-tick event list** from the simulation to presentation | NFR-MNT-02, replays and tests |
| Q6 | **Enemy state machines plus a central coordinator** that hands out attack turns | US-22, US-23 |
| Q7 | **Stage scenes with markers**, converted into stage data when loaded | US-24, NFR-MNT-01 |
| Q8 | Code **organised by feature**, each split into `sim/` and `view/` | NFR-MNT-02, unit boundaries |

## 2. Architecture Overview

```
+---------------------------------------------------------------+
|                   PRESENTATION  (view/, ui/)                  |
| WorldView  FxView  CameraView  AudioView                      |
| Hud  Menus  SubtitlePresenter                                 |
+---------------------------------------------------------------+
                                ^                                
                                |  reads state + events only     
                                |                                
+---------------------------------------------------------------+
|                     SERVICES  (autoloads)                     |
| GameSession  InputService  SettingsService  SaveService  Loc  |
+---------------------------------------------------------------+
                                |                                
                                |  tick(inputs) once per 1/60 s  
                                v                                
+---------------------------------------------------------------+
|             SIMULATION  (*/sim/)  - deterministic             |
| GameSimulation  WorldState  Fighter  ActionStateMachine       |
| InputBuffer  CombatResolver  MeterSystem  EnemyBrain          |
| EnemyCoordinator  BossController  StageDirector               |
| PartyManager  ProgressionSystem  SimEvents                    |
+---------------------------------------------------------------+
                                ^                                
                                |  reads definitions at start    
                                |                                
+---------------------------------------------------------------+
|                      DATA  (data/, .tres)                     |
| ClassDef  MoveDef  EnemyDef  BossDef  WaveDef                 |
| ProgressionCurve  SimConfig  StageBuilder -> StageData        |
+---------------------------------------------------------------+
```

Text alternative: the simulation holds all the rules and reads only data definitions, which are loaded at the start. GameSession (a service) calls `tick(inputs)` once per 1/60 s using input from InputService. Presentation reads the simulation's state and events but never writes to them. Settings, saving and localisation are services next to the simulation.

## 3. Components at a Glance

| ID | Component | Main stories |
|---|---|---|
| SIM-01 | GameSimulation | All (entry point); US-15, US-28 |
| SIM-02 | WorldState | All |
| SIM-03 | Fighter | US-04, US-05, US-16 to US-21, US-26 |
| SIM-04 | ActionStateMachine | US-05, US-07 to US-10, US-16 to US-19 |
| SIM-05 | InputBuffer | US-15, US-35 |
| SIM-06 | CombatResolver | US-04, US-07 to US-10, US-13, US-14, US-16 to US-19, US-36 |
| SIM-07 | MeterSystem | US-11, US-12 |
| SIM-08 | EnemyBrain | US-20, US-21 |
| SIM-09 | EnemyCoordinator | US-22, US-23 |
| SIM-10 | BossController | US-26 |
| SIM-11 | StageDirector | US-06, US-24, US-25, US-28 |
| SIM-12 | PartyManager | US-02, US-03, US-27, US-28 |
| SIM-13 | ProgressionSystem | US-29 |
| SIM-14 | SimEvents | All presentation |
| DATA-01 | Game Definitions | FR-CLS-06, US-16 to US-23, US-26, US-29 |
| DATA-02 | StageBuilder | US-24 |
| SVC-01 | GameSession | US-01, US-03, US-28, US-40, US-41 |
| SVC-02 | InputService | US-30, US-31, US-35 |
| SVC-03 | SettingsService | US-31 to US-37, US-40 |
| SVC-04 | SaveService | US-41 |
| SVC-05 | LocalisationService | US-25, US-32 |
| VIEW-01 | WorldView | US-04, US-05, US-34 |
| VIEW-02 | FxView | US-13, US-20, US-26, US-33, US-37 |
| VIEW-03 | CameraView | US-06, US-39 |
| VIEW-04 | AudioView | US-13, US-40 |
| UI-01 | Hud | US-11, US-27, US-28, US-29, US-34 |
| UI-02 | Menus | US-01, US-02, US-31, US-40, US-41 |
| UI-03 | SubtitlePresenter | US-25, US-32 |
| TOOL-01 | SimTestHarness | NFR-TST-01 and 02, US-15 (determinism) |
| TOOL-02 | PbtLib | NFR-TST-04 (PBT-02, 03, 07, 08, 09) |
| TOOL-03 | AssetManifestCheck | PIPE-02, PIPE-03, NFR-THS-03 |

**Coverage check**: all 41 slice stories map to at least one component. US-38 (60 fps on Steam Deck) is a cross-cutting performance requirement, owned by NFR Requirements and NFR Design, and checked in Build and Test.

## 4. Repository Layout (Q8: by feature, `sim/` and `view/` split)

```
/                         Godot project root (project.godot)
  core/sim/               GameSimulation, WorldState, SimEvents, Snapshot, RNG, Vec helpers
  characters/sim/         Fighter, ActionStateMachine, InputBuffer
  characters/view/        Fighter sprites and animation mapping
  combat/sim/             CombatResolver, MeterSystem, hitbox and hurtbox types
  combat/view/            FxView
  enemies/sim/            EnemyBrain, EnemyCoordinator, BossController
  enemies/view/           Enemy and boss sprites
  stage/sim/              StageDirector, StageData
  stage/build/            StageBuilder, stage marker nodes
  stage/view/             WorldView, CameraView, parallax
  party/sim/              PartyManager
  progression/sim/        ProgressionSystem
  services/               GameSession, InputService, SettingsService, SaveService, Loc
  ui/                     Hud, Menus, SubtitlePresenter
  audio/                  AudioView
  data/                   .tres definitions: classes/, moves/, enemies/, boss/, waves/, config/
  stages/                 Stage scenes (plague_village.tscn)
  assets/                 Sprites, audio, fonts, plus manifest of source, licence and approval
  locale/                 Translation tables
  tests/                  Unit, property-based and integration tests; tools/ (harness, PbtLib)
  tools/                  CI scripts (sim purity check, string check, asset manifest check)
```

## 5. Key Design Constraints Carried Forward

| Constraint | Where it is decided next |
|---|---|
| Positions in fixed-point or float (cross-machine determinism) | NFR Requirements (foundation unit) |
| The GDScript test framework and the PBT approach (blocking rule PBT-09) | NFR Requirements (foundation unit) |
| Exact Godot 4.x version and CI runner | NFR Requirements (foundation unit) |
| Effect and entity reuse, and the draw budget for 60 fps on Steam Deck | NFR Design |
| All frame data, windows, limits and curves | Functional Design (per unit) |
| Native resolution: 384x216 or 480x270 | Functional Design / NFR Design |

## 6. Extension Compliance

| Extension | Status at this stage |
|---|---|
| Security Baseline | Disabled; skipped (logged) |
| Resiliency Baseline | Disabled; skipped (logged) |
| Property-Based Testing (Partial) | **PBT-02**: N/A at this stage, but the design enables it, because `SaveService.encode`/`decode` and `Snapshot` are pure, round-trippable functions. **PBT-03**: N/A at this stage; the design enables it with pure systems (meter limits, level limits, depth overlap). **PBT-07, 08, 09**: N/A at this stage; TOOL-02 PbtLib is planned, and the framework is chosen in NFR Requirements. No blocking findings. |
