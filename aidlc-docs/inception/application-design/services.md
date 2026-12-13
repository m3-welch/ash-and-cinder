# Services

Services are Godot autoloads (global singletons) that coordinate the application around the simulation. Only `GameSession` drives the simulation. The other services provide input, options, persistence and text.

## SVC-01 GameSession: application flow and the fixed tick

**Responsibilities**
- The app flow state machine: `TITLE -> JOIN -> PLAYING <-> PAUSED -> STAGE_CLEAR -> TITLE` (US-01, US-02, US-40, US-41).
- Creates the `GameSimulation` from `StageData`, `GameDefs`, `SimConfig` and the settings.
- **The fixed-tick loop.** It runs the simulation from `_physics_process`, with the physics rate set to 60 Hz and the physics engine unused, so each process step is exactly one simulation tick (NFR-PRF-02). Every tick it:
  1. calls `InputService.sample(player)` for each joined player, giving an `InputFrame`
  2. calls `sim.tick(inputs)`, giving a `TickResult`
  3. calls `sync(state)` and `on_events(result)` on the views, and emits `sim_events`
- Pause: stops ticking; any player can pause (US-40). Losing focus or the Steam Deck suspending the game auto-pauses (`NOTIFICATION_APPLICATION_FOCUS_OUT` / `NOTIFICATION_APPLICATION_PAUSED`).
- Checkpoint restarts and party wipes: asks the simulation to restore its last checkpoint snapshot (US-28).
- Drop-in and drop-out (US-03): turns `InputService.device_joined` into `PartyManager.join` at the next allowed moment.
- Stage clear: on `StageCleared`, writes progression through `SaveService` and shows the stage-clear screen.

**Orchestration: one tick in play**

```mermaid
sequenceDiagram
    participant GS as GameSession
    participant IN as InputService
    participant SIM as GameSimulation
    participant V as Views and UI
    GS->>IN: sample each joined player
    IN-->>GS: InputFrame per player
    GS->>SIM: tick with inputs
    SIM-->>GS: TickResult with events
    GS->>V: sync state, then on_events
```

Text alternative: every 1/60 s, GameSession samples input for each player from InputService, passes the frames to GameSimulation.tick, receives the events, then has every view and UI component redraw from the state and react to the events.

## SVC-02 InputService

- Detects and assigns devices: the first press on an unassigned device during JOIN, or during play for drop-in, offers a slot.
- Bindings per player and per device type (Steam Deck built-in, standard gamepad, keyboard). Remapping with conflict resolution, saved through SettingsService (US-31).
- Turns raw input into `InputFrame`s once per tick; hold-instead-of-mash is done here (US-35).
- Knows which glyph to show for each player's device and bindings (US-30, US-31).

## SVC-03 SettingsService

- Stores settings: audio volumes, video (window mode, scaling), controls, subtitles (on, size, background), screen shake, flash, hit-stop strength, colour-blind mode, blood (full, reduced or off), friendly fire, and per-player assists.
- Validates and range-checks every value; emits `setting_changed` so views update immediately (US-32, US-33, US-37).
- Gives the simulation its rule options (friendly fire, per-player assists) at session start and when changed.
- Saves through SaveService.

## SVC-04 SaveService

- One local profile: settings plus progression (FR-SAV-01).
- A versioned format: a version header, then data that is migrated forward when loaded.
- Crash-safe writes: write to a temporary file, flush, rename over the old one (US-41).
- `encode` and `decode` are pure static functions, so they can be tested with property-based round-trip tests (PBT-02).

## SVC-05 LocalisationService

- A thin wrapper over Godot's `TranslationServer` and CSV or PO translation tables.
- Enforced by convention and checked in CI: no literal player-facing strings in `.gd` or `.tscn` files.

## How the services interact

| From | To | Why |
|---|---|---|
| GameSession | InputService | Samples inputs each tick; learns of new devices for drop-in |
| GameSession | SettingsService | Reads rule options and assists when building or updating the simulation |
| GameSession | SaveService | Saves progression at stage clear; loads the profile at boot |
| SettingsService | SaveService | Saves settings when they change |
| InputService | SettingsService | Reads and writes bindings |
| UI / Views | SettingsService, Loc | Read presentation options and text |
