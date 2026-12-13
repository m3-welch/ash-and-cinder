# Components

**Design decisions applied** (`application-design-plan.md` Q1 to Q8): a separate deterministic simulation on a fixed 60 Hz tick; typed GDScript; per-entity state machines driven by move data; Godot resources (`.tres`) for game data; a per-tick event list from the simulation; enemy state machines plus a central coordinator; stages authored as scenes with markers; code organised by feature with a `sim/` and `view/` split.

## Layers

| Layer | Rule |
|---|---|
| **Simulation (`sim/`)** | All game rules. Plain `RefCounted` classes, with no scene-tree nodes, rendering, audio or wall-clock time. Advances only when `tick()` is called. Deterministic: the same start state and inputs always give the same result. |
| **Data (`data/`)** | Godot resource definitions (`.tres`) for classes, moves, enemies, waves, the boss and progression. Read-only at runtime. |
| **Services** | Application-wide systems outside the rules: input devices, settings, saving, localisation and the session flow. |
| **Presentation (`view/`, `ui/`)** | Draws, animates and plays audio from simulation state and events. Never changes simulation state. |
| **Tooling and tests** | Headless test runner, replays, a property-based testing (PBT) generator library and the asset list check. Not shipped in the game build. |

---

## Simulation Components

### SIM-01 GameSimulation
- **Purpose**: The single entry point to the rules.
- **Responsibilities**: Owns `WorldState`. Advances one fixed tick at a time from each player's input. Runs the sub-systems in a fixed order. Returns the tick's events. Takes and restores snapshots (for checkpoints).
- **Interface**: `tick(inputs) -> TickResult`, `snapshot()`, `restore()`, `state_hash()`, plus read-only access to the state.

### SIM-02 WorldState
- **Purpose**: All mutable game state, in one place.
- **Responsibilities**: Entities (players, enemies, the boss and projectiles), the party, stage progress, the camera bounds, a seeded random number generator and the tick counter.
- **Interface**: Plain data with lookup helpers. Copied as a whole for snapshots.

### SIM-03 Fighter (entity model)
- **Purpose**: The common model for every combatant: players, enemies and the boss.
- **Responsibilities**: Position on three axes (x along the stage, depth across it, height for jumps), velocity, facing, health, team, current state and move, hit-stop and hitstun timers, armour mode and flags (can jump, can be grabbed).
- **Interface**: Data plus small helpers; behaviour lives in the systems below.

### SIM-04 ActionStateMachine
- **Purpose**: Runs each fighter's states and moves from move data.
- **Responsibilities**: Changes state (idle, walk, jump, attack, block, parry, dodge, sidestep, hitstun, knockdown, downed); advances the frames of the current move; turns its active frames into hitboxes; applies cancel windows; uses buffered inputs (US-15); applies class capability flags (for example the Brute cannot jump, US-18).
- **Interface**: `step(fighter, intent)`, `request(fighter, action)`.

### SIM-05 InputBuffer
- **Purpose**: A per-player input history inside the simulation, so buffering is deterministic.
- **Responsibilities**: Records each tick's input frame; answers "was this pressed within N ticks?"; marks inputs as used once consumed; applies simplified-combo assists for the player (US-35).
- **Interface**: `push(frame)`, `consume_if_pressed(action, window)`.

### SIM-06 CombatResolver
- **Purpose**: Works out every hit.
- **Responsibilities**: Hitbox-against-hurtbox overlap on all three axes with the depth tolerance (US-04, US-19); team and friendly-fire rules (US-14); class defences (block, parry, never-flinch, stagger-only attacks, dodge invulnerability); damage, knockback, hit-stop, launch and juggle limits; the throw; and the per-player assists (damage taken, parry window, US-36).
- **Interface**: `resolve(world) -> Array[SimEvent]`.

### SIM-07 MeterSystem
- **Purpose**: The super meter and the team attack.
- **Responsibilities**: Meter gained from dealing and taking damage, always within its limits (US-11); paying for supers; checking which players can join a team attack and running it (US-12).
- **Interface**: `on_damage(...)`, `can_spend(...)`, `spend(...)`, `team_attack_participants(...)`.

### SIM-08 EnemyBrain
- **Purpose**: Each enemy's decision-making.
- **Responsibilities**: A state machine for each enemy type, defined by its enemy data (approach, wait, reposition, attack, retreat). It asks the coordinator for an attack turn before attacking, then turns its decisions into the same intents players produce.
- **Interface**: `think(enemy, world, coordinator) -> Intent`.

### SIM-09 EnemyCoordinator
- **Purpose**: The group behaviour shared by all enemies (US-22, US-23).
- **Responsibilities**: Hands out and takes back attack turns for each target player; spreads pressure across players; scales waves by player count.
- **Interface**: `request_token(...)`, `release_token(...)`, `choose_target(...)`, `scale_wave(...)`.

### SIM-10 BossController
- **Purpose**: The possessed priest (US-26).
- **Responsibilities**: Changes phase at health thresholds; phase-specific move sets and patterns; warnings before attacks that can't be blocked or parried; scaling by player count. Builds on EnemyBrain.
- **Interface**: `think(boss, world, coordinator) -> Intent`, `current_phase()`.

### SIM-11 StageDirector
- **Purpose**: Moves the party through the stage (US-24, US-06, US-28).
- **Responsibilities**: Tracks progress; triggers fight zones and locks the camera bounds; spawns scaled waves; unlocks a zone when its waves are cleared; records checkpoints; fires story triggers for in-play lines (US-25); starts the boss; detects stage clear.
- **Interface**: `step(world, coordinator) -> Array[SimEvent]`.

### SIM-12 PartyManager
- **Purpose**: Player slots and life and death (US-02, US-03, US-27, US-28).
- **Responsibilities**: Join and leave, one class per player; spawning at checkpoints; downed state, revive progress and timeout; detecting a full-party wipe and restoring the last checkpoint.
- **Interface**: `join(...)`, `leave(...)`, `step(world) -> Array[SimEvent]`.

### SIM-13 ProgressionSystem
- **Purpose**: Experience and levels (US-29).
- **Responsibilities**: Experience from defeats; levels from the progression curve, always within their limits; unlocking moves and extra maximum health; the Act 2 starting level.
- **Interface**: `award_xp(...)`, `level_for_xp(...)`, `apply_level(...)`.

### SIM-14 SimEvents
- **Purpose**: The vocabulary the simulation uses to tell the rest of the game what happened (Q5).
- **Responsibilities**: Typed events such as `HitLanded`, `Blocked`, `Parried`, `Staggered`, `FighterDowned`, `Revived`, `LevelUp`, `MeterSpent`, `ZoneLocked`, `ZoneCleared`, `CheckpointReached`, `StoryLine`, `BossPhaseChanged`, `PartyWiped`, `StageCleared`. Plain data only.
- **Interface**: Event classes with ids and payloads.

---

## Data Components

### DATA-01 Game Definitions
- **Purpose**: All tunable content as Godot resources (Q4, FR-CLS-06, NFR-MNT-01).
- **Resources**: `ClassDef` (stats, capability flags, defence type, kit), `MoveDef` (frame data, hitbox timeline, damage, knockback, cancels, armour, whether it can stagger the Brute, whether it can be blocked or parried), `EnemyDef`, `BossDef` and `BossPhaseDef`, `WaveDef`, `ProgressionCurve`, `SimConfig` (depth tolerance, juggle limit, revive time and other global rules).

### DATA-02 StageBuilder
- **Purpose**: Turns the stage scene into stage data for the simulation (Q7).
- **Responsibilities**: Reads the markers in the stage scene (walkable area, fight zones, waves, checkpoints, story triggers, the boss arena) and produces a `StageData` resource. Checks it for mistakes such as overlapping zones or a checkpoint outside the walkable area.
- **Interface**: `build(stage_scene) -> StageData`, `validate(stage_data) -> Array[String]`.

---

## Service Components

### SVC-01 GameSession
- **Purpose**: The application flow and the fixed-tick loop. See `services.md`.

### SVC-02 InputService
- **Purpose**: Physical devices turned into input for each player (US-30, US-31, US-35).
- **Responsibilities**: Detects devices and assigns them to players; per-player bindings and remapping, including conflict handling; Steam Deck, gamepad and keyboard defaults; hold-instead-of-mash; produces one `InputFrame` per player per tick; supplies button-prompt icons.

### SVC-03 SettingsService
- **Purpose**: One source of truth for options.
- **Responsibilities**: Audio, video, controls, accessibility (subtitles, shake, flash, hit-stop, colour-blind mode, assists), blood, friendly fire. Validates values, notifies changes and saves them through SaveService.

### SVC-04 SaveService
- **Purpose**: Saving that survives a crash and can be versioned (US-41).
- **Responsibilities**: Turns settings and progression into save data and back; writes to a temporary file and then swaps it in, so a crash mid-write leaves the old save intact; upgrades older save versions or safely rejects them.

### SVC-05 LocalisationService
- **Purpose**: Translation-ready text (NFR-L10N).
- **Responsibilities**: Looks up keys through Godot's TranslationServer, and formats speaker names and substituted values. No player-facing text appears in code.

---

## Presentation Components

### VIEW-01 WorldView
Creates a sprite node for each simulation entity, draws it according to its state and move frame, sorts by depth (US-04), draws shadows at floor depth (US-05) and adds player markers that don't rely on colour (US-34).

### VIEW-02 FxView
Hit sparks, blood (following the blood setting, US-37), the visual side of hit-stop, screen shake and flashes (following the accessibility settings, US-33), and attack warnings (US-20, US-26). Reuses effect objects instead of creating new ones.

### VIEW-03 CameraView
Follows the simulation's camera position; whole-number pixel scaling with no smoothing, plus borders or an extended view (US-39).

### VIEW-04 AudioView
Plays sound effects and music in response to events, through the volume settings.

### UI-01 Hud
Health, meter, levels, player markers, checkpoint and level-up notices, revive progress and the "go" prompt.

### UI-02 Menus
Title, join and class select, pause, settings (including remapping) and the stage-clear screen.

### UI-03 SubtitlePresenter
Shows `StoryLine` events as subtitles, with the speaker, size and background from settings (US-25, US-32).

---

## Tooling and Test Components

### TOOL-01 SimTestHarness
Runs the simulation headless from scripted inputs, records and replays input runs, and checks determinism (running twice must give the same state hash).

### TOOL-02 PbtLib
A small property-based testing library in GDScript: seeded generators, a property runner, shrinking failures to a minimal case, and printing the seed so failures can be reproduced (PBT-07, PBT-08, PBT-09; the framework itself is decided in NFR Requirements).

### TOOL-03 AssetManifestCheck
The asset list (`assets/manifest`) and a CI check that every imported asset has a source, a licence and an approval status (PIPE-02, PIPE-03, NFR-THS-03).
