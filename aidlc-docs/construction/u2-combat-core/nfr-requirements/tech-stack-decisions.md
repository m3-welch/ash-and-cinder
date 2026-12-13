# U2 Movement and Combat Core: Tech Stack Decisions

U2 keeps U1's stack unchanged: Godot 4.8-stable (standard build), fully typed GDScript with warnings as errors, gdUnit4 v6.2.3 with the in-house PbtLib, fixed-point integers in the simulation, seeded PCG32, GitHub Actions, gdtoolkit, and the Linux x86-64 export. See `u1-foundation/nfr-requirements/tech-stack-decisions.md`.

This document records only what U2 adds.

## 1. Summary of Additions

| Area | Decision | Plan answer |
|---|---|---|
| Placeholder sounds | Kenney **Impact Sounds** (CC0) for hits, blocks, throws and thuds; Kenney **Interface Sounds** (CC0) for "not ready" | Q3 B |
| Shape drawing | `CanvasItem._draw()` on one `Node2D` per layer, at whole pixels; no textures in U2 (refined in NFR Design Q3) | Functional design (shapes in code) |
| Effect randomness | A view-only PCG32 (the same `SimRng` class, a separate instance) seeded per event | Q4 A |
| Nightly property run | A second GitHub Actions workflow on a nightly schedule | Q5 A |
| New libraries | **None** | |

## 2. Placeholder Sounds (Q3 B)

| Pack | Source | Licence | Notes |
|---|---|---|---|
| Impact Sounds | <https://kenney.nl/assets/impact-sounds> (released 2019-12-19; 130 assets) | CC0 1.0 (the page links to the CC0 1.0 Universal deed) | Hits, heavy hits, blocks, thuds, throws |
| Interface Sounds | <https://kenney.nl/assets/interface-sounds> (released 2020-02-11; 100 assets) | CC0 1.0 | The "not ready" sound and the parry ping |

- Only the files U2 uses are copied into `assets/audio/placeholder/`, each listed in `assets/manifest.csv` with its pack URL, licence `CC0-1.0` and approval status. The manifest check (U1) enforces this.
- The packs' pages don't state the file format. Godot imports both Ogg Vorbis and WAV, so either works; the format is confirmed when the files are downloaded in code generation.
- CC0 needs no credit; the game will credit Kenney anyway as a courtesy (in the U7 credits).
- They are placeholders. Final sound design is outside U2.

## 3. Shapes Drawn in Code

- Each layer (floor marks, shadows, fighters, effects, overlay) is one `Node2D` that draws all its objects in `_draw()` with rectangles, polygons and lines, redrawing once per frame. Effects are records in fixed arrays, not nodes (NFR Design Q3).
- Positions are rounded to whole pixels before drawing (US-39).
- This needs no art and no textures, and is replaced by sprites from U3 without touching the simulation.

## 4. Effect Randomness (Q4 A)

- FxView owns one `SimRng` instance, separate from `WorldState.rng`. For each effect it is reseeded from the event's tick, attacker id, target id and hit index, so the same replay draws the same effects.
- The simulation never reads it. The view never touches `WorldState.rng`. The sim purity check (U1) already forbids view code under `core/sim/`.

## 5. Nightly Property Run (Q5 A)

| Workflow | Trigger | Steps | Fails when |
|---|---|---|---|
| `.github/workflows/nightly.yml` | Daily schedule, and by hand | The same Godot setup as `ci.yml`; run the property tests with `PBT_RUNS=1000`; print every seed | Any property fails |

Per-push runs set `PBT_RUNS` per property (30 for fight properties, 100 for the rest), within the 2-minute limit (U2-NFR-TST-02).

## 6. Considered and Not Chosen

| Option | Why not |
|---|---|
| Godot's physics engine or `Area2D` for hitboxes | Not deterministic and uses floats; U1 forbids it in the simulation |
| `GPUParticles2D` for blood | Effects would not match in replays (Q4) and can't be pooled and seeded the same way; the effect counts are small enough to draw directly |
| Synthetic sounds made by a script (Q3 A) | Real impacts make the hit-feel playtest more useful |
