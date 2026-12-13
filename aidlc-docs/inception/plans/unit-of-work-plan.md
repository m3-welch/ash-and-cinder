# Unit of Work Plan

**Stage**: INCEPTION - Units Generation, Part 1 (Planning)
**Inputs**: `requirements.md`, `stories.md`, `application-design.md` and its detail files, `execution-plan.md` (all approved)
**Outputs** (in `aidlc-docs/inception/application-design/`): `unit-of-work.md`, `unit-of-work-dependency.md`, `unit-of-work-story-map.md`

**Terminology**: The game is a single Godot application (a monolith), so every unit is a **module**, not a separately deployable service. A unit is a group of stories and components built, tested and approved together before the next one starts.

## Categories evaluated

| Category | Applies? | Handling |
|---|---|---|
| Story grouping | Yes | Q1 |
| Dependencies | Yes | Build order follows the layering in `component-dependency.md` (foundation, then combat, then content); covered by Q1 |
| Team alignment | No question needed | One director (you) plus AI; no ownership split. Units are sized so you can review and playtest one at a time |
| Technical considerations | Yes | Q2 (when accessibility is built), Q4 (placeholder art timing), Q5 (resolution and style decisions) |
| Business domain | Yes | Q3 (playtest gates, the heart of the human-steering thesis) |
| Code organisation | Already decided | Application Design Q8: by feature with `sim/` and `view/` split, one Godot project at the repo root |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
How should the slice be split into units?

*Recommendation: A. Each unit adds something you can play and judge, and the order follows the dependencies (rules before content).*

A) Seven units: (1) Foundation, (2) Movement and combat core, (3) The four champions, (4) Enemies and group behaviour, (5) Co-op flow and the plague village stage, (6) The possessed priest, (7) Front end, settings, save and performance pass

B) Four larger units: (1) Foundation plus combat core, (2) Champions plus enemies, (3) Stage, co-op and boss, (4) Front end, settings, save and performance pass. Fewer approval gates, but more to review at each one

C) About ten smaller units (for example one per class), giving more gates with less to review at each

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 2
When should the accessibility features be built?

*Recommendation: A. You chose "essential from the start", and retrofitting accessibility is harder than building it in.*

A) Inside each unit as its feature is built (for example hold-instead-of-mash and remapping in the foundation input layer; shake, flash and blood controls when effects are built; non-colour player markers with the HUD); the final unit adds the settings menus that expose them

B) All together in the final front-end unit

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 3
Which units should end with a playable Linux build for you to playtest on your Steam Deck before you approve them?

*Recommendation: A. Feel is the core of the genre, and playing it is your strongest steering tool.*

A) Every unit with something to play (all except the Foundation unit, which ends with only a moving test box)

B) Only key milestones: after the champions (3), after the stage (5) and after the full slice (7)

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 4
When should licensed asset packs replace simple shapes drawn in code?

*Recommendation: B. Early combat tuning is clearer with simple coloured boxes that show hitboxes exactly, and the packs are chosen once the art style is set.*

A) From the Foundation unit onwards: choose the packs first

B) Simple shapes in units 1 and 2 to tune feel; asset packs from unit 3 (the champions) onwards

C) Simple shapes until the whole slice plays well; swap in packs in the final unit

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 5
When should the native resolution (384x216 or 480x270) and the 2 to 3 visual style references be decided?

*Recommendation: A. The resolution affects the camera, the depth tolerance and hitbox sizes, so it should be fixed before combat numbers are tuned.*

A) Resolution in the Foundation unit; style references before asset packs are chosen (at the start of whichever unit introduces them)

B) Both in the Foundation unit

C) Both later, once the combat feels right

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Generation Steps (Part 2; executed only after this plan is approved)

- [x] Step 1: Analyse answers for ambiguity; add follow-up questions if needed
- [x] Step 2: Define each unit: purpose, scope, components (from `components.md`), what can be played at the end, its playtest gate, and the conditional Construction stages expected for it (Functional Design, NFR Requirements, NFR Design)
- [x] Step 3: Document the code organisation strategy (greenfield) in `unit-of-work.md`
- [x] Step 4: Generate `unit-of-work.md`
- [x] Step 5: Generate `unit-of-work-dependency.md`: dependency matrix, build order and integration points
- [x] Step 6: Generate `unit-of-work-story-map.md`: every slice story assigned to a unit (shared stories noted), with Must/Should priority
- [x] Step 7: Validate: every story is assigned; no unit depends on a later unit; every component is owned by a unit; accessibility placement matches Q2
