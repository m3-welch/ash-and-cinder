# Application Design Plan

**Stage**: INCEPTION - Application Design
**Inputs**: `requirements.md`, `stories.md`, `personas.md`, `execution-plan.md` (all approved)
**Outputs** (in `aidlc-docs/inception/application-design/`): `components.md`, `component-methods.md`, `services.md`, `component-dependency.md`, `application-design.md`

This stage defines the main parts of the game, what each is responsible for, how they talk to each other and their interfaces. Detailed rules and numbers come later, in Functional Design.

---

## Design Questions

Each question notes a recommendation and the reason for it. Answers are asked one by one in chat and copied here word for word.

## Question 1
How should the game rules be structured relative to Godot's scene tree?

*Recommendation: A. It keeps combat timing identical on every machine (NFR-PRF-02), makes the rules testable headless (NFR-TST-01, PBT), and keeps online co-op possible later (FR-COP-03).*

A) A separate simulation: the game rules live in plain script classes that advance on a fixed 60 Hz tick; Godot nodes only draw and play sound for what the simulation reports

B) Conventional Godot: the rules live in each node's script and use Godot's physics engine for collisions

C) A hybrid: Godot nodes for entities, but with custom deterministic collision and a fixed tick, without the physics engine

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 2
Which programming language should the game use?

*Recommendation: A. GDScript is Godot's native language, with the simplest export to Linux and Steam Deck and the most examples; property-based testing would use a small purpose-built generator library (decided under PBT-09 in NFR Requirements). C# has mature property-testing libraries and stricter types, but adds a .NET dependency to every build.*

A) GDScript with static typing throughout

B) C# (.NET) throughout

C) C# for the game-rules simulation, GDScript for presentation and UI

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 3
How should characters' moves and behaviour be modelled?

*Recommendation: A. Fighters are naturally state machines (idle, attacking, hit, downed), and keeping each move's timing and hitboxes in data lets them be tuned without code changes (FR-CLS-06, NFR-MNT-01).*

A) State machines per entity, with every move described as data (timing, hitboxes, cancels, armour), shared by players, enemies and the boss

B) An entity-component system: entities are bags of components processed by systems

C) A hand-written script per class and per enemy type

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 4
What format should game data (classes, moves, enemies, waves) use?

*Recommendation: A. Godot resources can be edited in the Godot editor, are plain text that can be reviewed, and load without extra code.*

A) Godot resource files (`.tres`), as text that can be reviewed and edited in the Godot editor

B) JSON files loaded by the game's own code

C) Resources for content (moves, enemies), JSON for anything an outside tool generates

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 5
How should the game rules tell the rest of the game what happened (a hit landed, a player went down, a level-up)?

*Recommendation: A. A per-tick list of events keeps the rules unaware of rendering and sound, and can be replayed, recorded for tests, or sent over a network later.*

A) Each tick, the simulation produces a list of events; presentation, audio and UI read the events and the current state, and never change the rules' state themselves

B) Godot signals sent directly from the game objects

C) Presentation reads the simulation's state each frame and works out what changed itself

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 6
How should enemy behaviour be built?

*Recommendation: A. A central coordinator handing out attack turns delivers US-22 directly, and state machines match how players and the boss are built.*

A) Each enemy is a state machine making its own decisions, plus a central coordinator that hands out attack turns and spreads pressure across players

B) Behaviour trees for each enemy type, plus the same central coordinator

C) Utility AI (enemies score possible actions and pick the best), plus the central coordinator

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 7
How should the stage (layout, fight zones, waves, checkpoints, story moments) be built?

*Recommendation: A. You can see and arrange the layout visually in the editor, while the simulation still only reads data.*

A) A Godot scene with markers for fight zones, waves, checkpoints and story triggers; the game converts it into stage data for the simulation when it loads

B) A pure data file describing the whole stage, with art placed separately

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 8
How should the code be organised in the repository?

*Recommendation: A. Grouping by feature keeps each unit of work in one place, while keeping game rules apart from presentation and enforcing Question 1's separation.*

A) By feature (combat, characters, enemies, stage, UI...), with each feature split into `sim/` (rules) and `view/` (presentation)

B) By layer (all rules in `sim/`, all presentation in `view/`, all UI in `ui/`)

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Execution Checklist (after answers are analysed)

- [x] Analyse answers for ambiguity; add follow-up questions if needed (no ambiguities: all 8 answers are a single recommended option)
- [x] Identify components and their boundaries (simulation, presentation, input, UI, settings and accessibility, save, data, stage, audio, test support)
- [x] Generate `components.md`: each component's purpose, responsibilities and interfaces
- [x] Generate `component-methods.md`: method signatures with inputs and outputs (rules deferred to Functional Design)
- [x] Generate `services.md`: services (for example the game session, settings, save, input) and how they coordinate
- [x] Generate `component-dependency.md`: dependency matrix, communication patterns and data flow (Mermaid diagram plus text alternative)
- [x] Generate `application-design.md`: consolidation of the above
- [x] Validate: every slice story maps to at least one component; rules never depend on presentation; diagrams validated
