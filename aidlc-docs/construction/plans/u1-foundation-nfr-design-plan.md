# U1 Foundation: NFR Design Plan

**Stage**: CONSTRUCTION - Unit 1 Foundation - NFR Design
**Inputs**: `u1-foundation/nfr-requirements/nfr-requirements.md`, `tech-stack-decisions.md`, U1 functional design
**Outputs** (in `aidlc-docs/construction/u1-foundation/nfr-design/`): `nfr-design-patterns.md`, `logical-components.md`

## Categories evaluated

| Category | Handling |
|---|---|
| Resilience | Mostly settled by functional rules (crash-safe save, damaged-save recovery, disconnect pause, catch-up limit of 4 ticks). Q4 (where saves run) and Q5 (playtest bug reports) remain |
| Scalability | N/A: one machine, at most 4 players, no server (see NFR requirements §8). Entity-count growth is handled by the memory pattern in Q3 |
| Performance | Q1 (how the picture follows the game logic), Q2 (how often the state hash runs), Q3 (memory reuse) |
| Security | Settled in NFR requirements (checksum only, plain JSON parsing, `user://` only). No questions |
| Logical components | Derived from the answers: frame driver, fixed-point helper, state hasher, save writer, replay recorder, check scripts, PbtLib, CI jobs |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
How should the picture follow the game logic, which updates exactly 60 times a second?

*Recommendation: A. With the 60 fps cap and vsync, one logic update matches one frame, so drawing the latest state is exact, pixel-perfect and adds no delay. Smoothing between updates only helps on displays that are not refreshing at 60 Hz, and it adds a frame of visual delay.*

A) Draw the latest logic state, snapped to whole pixels

B) Smooth between the last two logic states (blend positions)

X) Other (please describe after [Answer]: tag below)

[Answer]: Draw latest state (Recommended)

## Question 2
How often should the full game-state hash (the determinism check) be calculated?

*Recommendation: A. Hashing the whole state every update costs time on the Deck for no player benefit; tests and replays can ask for it every update.*

A) Only when asked: tests and replay checks every update; the playtest overlay once a second; never in normal play

B) Every update, always (simplest; ready for online co-op checks later)

X) Other (please describe after [Answer]: tag below)

[Answer]: Only when asked (Recommended)

## Question 3
How should memory be handled for things that appear and disappear often (enemies, hit sparks, blood, projectiles)?

*Recommendation: A. GDScript creates garbage-free objects with reference counting, but creating and freeing many nodes each second can cause frame spikes. Fixed-size pools keep frame times steady and make memory use predictable for the 1.5 GB budget.*

A) Fixed-size pools created at stage load: game-logic entities in arrays reused by ID, visual effects as reused nodes; a pool that runs out drops the least important effect, never a game-logic entity (those pools are sized for the worst case and a full pool is a test failure)

B) Create and free as needed; optimise later in U7 only if measurements show a problem

X) Other (please describe after [Answer]: tag below)

[Answer]: Fixed-size pools (Recommended)

## Question 4
Where should save files be written?

*Recommendation: A. A save is small (a few KB) and the budget is under 50 ms, at checkpoints and in menus only. Writing on the main thread keeps the code simple and avoids thread bugs.*

A) On the main thread, at safe moments only (checkpoints, menus, quitting), with a "saving" icon shown for at least half a second

B) On a background thread, so even a slow disk never stalls a frame

X) Other (please describe after [Answer]: tag below)

[Answer]: Main thread (Recommended)

## Question 5
Should playtest builds record what happened, to make bug reports easy?

*Recommendation: A. Because the game logic is deterministic, the seed plus the inputs recreate any session exactly. A one-key bug report lets you send a replay instead of describing the bug.*

A) Yes: playtest builds keep the last 10 minutes of inputs in memory; a key (F8, or holding Back+LB for 1 second on a pad) saves a bug-report folder with the replay, the log, settings and a screenshot; a crash log is also kept. Release builds record nothing

B) Only Godot's normal log file; no replays

X) Other (please describe after [Answer]: tag below)

[Answer]: Yes, replay bug reports (Recommended)

---

## Execution Checklist (after answers are analysed)

- [x] Analyse answers for ambiguity; add follow-up questions if needed (none needed: all 5 answers chose a single listed option)
- [x] `nfr-design-patterns.md`: patterns for performance, determinism, resilience, maintainability and testing, each mapped to the NFR IDs it meets
- [x] `logical-components.md`: the components that carry those patterns, where they live in the folder layout, and how they connect (diagram plus text alternative)
- [x] Extension compliance check for this stage
