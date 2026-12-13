# U2 Movement and Combat Core: NFR Design Plan

**Stage**: CONSTRUCTION - Unit 2 Movement and Combat Core - NFR Design
**Inputs**: U2 NFR requirements and tech stack decisions, U2 functional design, U1 NFR design (patterns PAT-PRF, PAT-DET, PAT-RES, PAT-MNT, PAT-TST and logical components, all inherited)
**Outputs** (in `aidlc-docs/construction/u2-combat-core/nfr-design/`): `nfr-design-patterns.md`, `logical-components.md`

## Already settled by U1 (not asked again)

| Topic | U1 pattern |
|---|---|
| Entities are fixed-capacity arrays of reusable records; ids only increase | PAT-PRF-03 |
| A full effects pool takes back its oldest, lowest-priority effect; actor visuals are never taken back | PAT-PRF-03 |
| Draw the latest state, snapped to whole pixels | PAT-PRF-02 |
| Hash only on request; snapshots are deep copies | PAT-PRF-04, BR-DET-05 |
| Pure simulation core, fixed point, one seeded RNG, stable ordering | PAT-DET-01 to 04 |
| Everything runs on the main thread | U1 NFR Design Q4 |

## Plan

- [x] 1. Collect answers to the questions below (asked one by one in chat, copied here word for word)
- [x] 2. Check answers for ambiguity; ask follow-ups if needed
- [x] 3. `nfr-design-patterns.md`: performance (hit search, move tables, drawing, pools), determinism (combat state in snapshots, golden replays, seeded view randomness, rule changes in replays), resilience (data validation, stuck-state guards), maintainability and tests (generators, run counts, nightly job)
- [x] 4. `logical-components.md`: new components and folders, one tick and one frame, build-type switches (debug keys), budgets per component, diagram with text alternative
- [x] 5. Extension compliance
- [x] 6. Present the completion message and wait for approval

## Categories evaluated

| Category | Covered by |
|---|---|
| Resilience patterns | Settled: move data is validated at load (U2-NFR-REL-01) and properties guard stuck states. Q4 (existing golden replay) |
| Scalability patterns | Not applicable (local game). Entity load is bounded by the stress scene; Q1 covers how hit search grows with it |
| Performance patterns | Q1 (hit search), Q2 (move data at run time), Q3 (drawing) |
| Security patterns | Not applicable (Security extension disabled; U2 adds no files, saves or network use) |
| Logical components | Q2, Q3; the rest follows from the functional design |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
How should the simulation find which hitboxes touch which fighters each tick? The stress scene has 44 fighters.

*Recommendation: A. It keeps the hit search well inside the tick budget as numbers grow (U4 waves, U6 boss), and the brute-force version still exists as the test oracle for P14.*

A) Sort fighters by x each tick and only check pairs whose x ranges overlap (a "sweep"); hits are then applied in the fixed order from BR-HIT-06

B) Check every hitbox against every fighter (simplest; about 4,000 checks per tick in the stress scene)

X) Other

[Answer]: A (Sort and sweep (Recommended))

## Question 2
How should the simulation read move data (`MoveDef` files) while running?

*Recommendation: A. Snapshots and the state hash then hold only whole numbers, reading is fast, and U1's purity check stays simple.*

A) Turn every move into a compact table of integers once at load; fighters refer to moves by a number

B) Read the `MoveDef` resources directly; fighters hold a reference to the resource

X) Other

[Answer]: A (Compile to int tables (Recommended))

## Question 3
How should the fight be drawn?

*Recommendation: A. One drawing node per layer means hundreds fewer nodes and one depth sort per frame, which is the cheapest way to stay within the 3 ms view budget on the Deck. When sprites arrive in U3, fighters move to U1's node pool, while effects can stay as layers.*

A) One drawing node per layer (floor marks, shadows, fighters, effects, overlay) that draws every object in that layer; pooled effects are records in fixed arrays rather than nodes

B) One pooled node per object, as the functional design first described (simpler per object, more nodes)

X) Other

[Answer]: A (One node per layer (Recommended))

## Question 4
U2 replaces U1's test boxes with fighters, so U1's golden replay (`tests/golden/u1_boxes.replay.json`) will no longer give the same hashes. What should happen to it?

*Recommendation: A. The replay's purpose (checking that movement stays deterministic) is kept, at the cost of one recorded hash change with its reason.*

A) Record it again once with the new simulation (same inputs; the boxes become stand-in fighters walking), and give the reason in the commit message as the README requires

B) Keep a U1 compatibility mode in the simulation so the old hashes still match

C) Retire it; the new combat golden replay covers movement too

X) Other

[Answer]: A (Re-record once (Recommended))

---

No ambiguity found. Q3 refines the functional design's "pooled Node2D per object" wording; `frontend-components.md` and `tech-stack-decisions.md` are aligned to it.
