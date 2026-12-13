# Unit of Work Dependencies

## Dependency Matrix

Read across: the row unit depends on the columns marked **X**. No unit depends on a later unit.

| Depends on → | U1 Foundation | U2 Combat core | U3 Champions | U4 Enemies | U5 Co-op and stage | U6 Boss | U7 Front end |
|---|---|---|---|---|---|---|---|
| **U1 Foundation** | | | | | | | |
| **U2 Combat core** | X | | | | | | |
| **U3 Champions** | X | X | | | | | |
| **U4 Enemies** | X | X | X (opponents to test against) | | | | |
| **U5 Co-op and stage** | X | X | X | X | | | |
| **U6 Boss** | X | X | X | X | X (arena, stage clear) | | |
| **U7 Front end** | X | X | X | X | X | X | |

## Build Order

Units are built strictly one after another (one director, one playtest gate at a time):

```mermaid
flowchart LR
    U1["U1 Foundation"] --> U2["U2 Combat core"]
    U2 --> U3["U3 Champions"]
    U3 --> U4["U4 Enemies"]
    U4 --> U5["U5 Co-op and stage"]
    U5 --> U6["U6 Boss"]
    U6 --> U7["U7 Front end, save, perf"]
```

Text alternative: U1 Foundation, then U2 Combat core, then U3 Champions, then U4 Enemies, then U5 Co-op and stage, then U6 Boss, then U7 Front end, save and performance.

## Integration Points

| Between | Contract | Defined in |
|---|---|---|
| U1 and all | `GameSimulation.tick(inputs) -> TickResult`; `InputFrame`; `SimEvent`; snapshot and restore; the base resource types | U1 Functional and NFR Design |
| U2 and U3, U4, U6 | `Fighter`, `MoveDef` (frame data, hitbox timeline, armour, stagger, blockable or parryable flags), `ActionStateMachine` states, `CombatResolver` hit rules | U2 Functional Design |
| U3 and U4, U6 | Class defences that enemies and the boss must respect (for example unblockable and Brute-stagger flags on enemy moves) | U3 Functional Design |
| U4 and U5, U6 | `EnemyCoordinator` (turns, scaling), `WaveDef`, enemy spawn API | U4 Functional Design |
| U5 and U6, U7 | `StageData`, `StageDirector` events (`CheckpointReached`, `StageCleared`), `PartyManager` (join and leave), the progression state to save | U5 Functional Design |
| U1 and U7 | SettingsService keys and SaveService format (extended for progression and migration) | U1 FD (format), U7 FD (migration) |

## Cross-Unit Concerns

| Concern | How it is handled |
|---|---|
| **Performance on Steam Deck** | A frame-time readout and headless tick-time benchmark are added in U1. Each unit's Build and Test checks against the budget; U7 does the final optimisation pass |
| **Determinism** | The U1 CI determinism check (same inputs, same state hash) runs for every later unit |
| **Accessibility** | Built in the unit that owns each feature (Q2); exposed in menus in U7 |
| **Asset list and approvals** | The U1 CI check applies from the first imported asset (U3 onwards) |
| **Changes to earlier units** | Allowed when a later unit needs them, but they are listed in that unit's Code Generation plan and must keep the earlier units' tests passing |
