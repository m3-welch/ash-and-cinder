# Component Dependencies

## Dependency Rules

1. **The simulation depends on nothing outside itself except data definitions** (DATA-01, StageData). It never references nodes, views, services, the clock or audio.
2. **Presentation depends on the simulation for reading only.** Views read `WorldState` and `TickResult`; they never write to them.
3. **Only GameSession calls into the simulation** (`tick`, `snapshot`, `restore`, `join`, `leave`, rule options).
4. **Services do not depend on presentation.**
5. **Tooling may depend on anything; nothing in the game depends on tooling.**

These rules are checked in CI by a script that scans the `sim/` folders for forbidden references (for example `Node`, `get_tree`, `Time`, `Input`, autoload names).

## Dependency Matrix

Read across: the row component depends on the columns marked **X**.

| Depends on → | SIM core (01, 02, 14) | Fighter and ASM (03, 04, 05) | Combat and Meter (06, 07) | Enemies and Boss (08, 09, 10) | Stage, Party, Progression (11, 12, 13) | DATA | Services | Views and UI |
|---|---|---|---|---|---|---|---|---|
| **SIM core** | | X | X | X | X | X | | |
| **Fighter and ASM** | X (events) | | | | | X | | |
| **Combat and Meter** | X | X | | | | X | | |
| **Enemies and Boss** | X | X | | | | X | | |
| **Stage, Party, Progression** | X | X | | X (coordinator) | | X | | |
| **DATA (StageBuilder)** | | | | | | | | |
| **Services (GameSession)** | X | | | | X (join, leave) | X | X | X (drives sync) |
| **Views and UI** | X (read only) | X (read only) | | | | X | X | |
| **Tooling** | X | X | X | X | X | X | X | |

## Communication Patterns

| Pattern | Where | Notes |
|---|---|---|
| **Fixed-tick call** | GameSession to GameSimulation | Synchronous, once per 1/60 s |
| **Per-tick event list** | Simulation to Views, UI and Audio | Plain data; views react and can never cause rule changes (Q5) |
| **State read** | Views and UI from WorldState | After each tick, for positions, health, meter and so on |
| **Godot signals** | Services to UI and views | Settings changes, device joined, app flow changes; outside the simulation only |
| **Snapshot and restore** | GameSession and Simulation | Checkpoints and party wipes (US-28) |
| **Resource loading** | Data to Simulation and views | At session start only; read-only afterwards |

## Data Flow

### Mermaid Diagram

```mermaid
flowchart LR
    Devices["Gamepads, Deck, Keyboard"] --> IN["InputService"]
    Settings["SettingsService"] --> IN
    IN -->|"InputFrame per player"| GS["GameSession"]
    Settings -->|"rules and assists"| GS
    Defs["Game Definitions .tres"] --> SIM
    StageScene["Stage Scene with markers"] --> SB["StageBuilder"]
    SB -->|"StageData"| SIM
    GS -->|"tick(inputs)"| SIM["GameSimulation"]
    SIM -->|"TickResult events"| GS
    GS -->|"state and events"| VIEWS["WorldView, FxView, CameraView, AudioView"]
    GS -->|"state and events"| UI["Hud, Menus, Subtitles"]
    Settings --> VIEWS
    Settings --> UI
    GS -->|"profile"| SAVE["SaveService"]
    Settings -->|"settings"| SAVE
    SAVE --> Disk[("Local save file")]
```

### Text Alternative

```
Devices (gamepads, Steam Deck, keyboard) -> InputService -> InputFrame per player -> GameSession
SettingsService -> InputService (bindings) and GameSession (rules, assists)
Game Definitions (.tres) -> GameSimulation
Stage scene with markers -> StageBuilder -> StageData -> GameSimulation
GameSession -> tick(inputs) -> GameSimulation -> TickResult (events) -> GameSession
GameSession -> state and events -> Views (World, Fx, Camera, Audio) and UI (HUD, Menus, Subtitles)
SettingsService -> Views and UI (presentation options)
GameSession (progression) and SettingsService (settings) -> SaveService -> local save file
```

## Simulation Tick Order (inside GameSimulation.tick)

1. Push each player's InputFrame into their InputBuffer and build their Intent (applying assists)
2. Enemy brains and the boss controller produce Intents (through the coordinator)
3. ActionStateMachine steps every fighter (movement, state changes, move frames), clamped to the walkable area and camera bounds
4. Projectiles move
5. CombatResolver resolves all hits; MeterSystem updates
6. PartyManager: downed, revive, timeout, wipe
7. ProgressionSystem: experience and levels
8. StageDirector: zones, waves, checkpoints, story triggers, boss start, stage clear
9. Increment the tick; return the events

This fixed order keeps the simulation deterministic. Functional Design may refine it.
