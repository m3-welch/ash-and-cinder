# U1 Foundation: Functional Design Plan

**Stage**: CONSTRUCTION - Unit 1 Foundation - Functional Design
**Inputs**: `unit-of-work.md` (U1), `unit-of-work-story-map.md` (US-30 and US-39 primary; contributes to US-15, US-31, US-35, US-38, US-41), `application-design.md`, `components.md`, `component-methods.md`, `services.md`
**Outputs** (in `aidlc-docs/construction/u1-foundation/functional-design/`): `business-logic-model.md`, `business-rules.md`, `domain-entities.md`, `frontend-components.md` (screen scaling and the minimal app shell)

U1 contains no combat. Its "business logic" is the game's skeleton: the tick loop, input, settings, saving and screen scaling. These questions settle the player-facing decisions in it.

## Categories evaluated

| Category | Covered by |
|---|---|
| Business logic modelling | The tick loop and app flow are fixed by Application Design; Q5 (controller loss) |
| Domain model | Q6 (whom per-player settings belong to) |
| Business rules | Q3 and Q4 (default controls), Q1 and Q2 (resolution and scaling) |
| Data flow | Settings and save flow are fixed by Application Design; Q7 (corrupt save) |
| Integration points | None outside the game (offline). Steam Input on Deck: covered by Q3 |
| Error handling | Q5 (controller disconnect), Q7 (corrupt or unreadable save) |
| Business scenarios | Q4 (players sharing a keyboard), Q5 |
| Frontend components | Q1, Q2 (scaling and leftover screen space), Q8 (debug overlay in playtest builds) |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
Which native resolution should the game render at? (Decided in U1 per Units Q5.)

*Recommendation: A. It scales to a sharp, whole-number 3x on Steam Deck (1152x648) and 5x on 1080p screens, while 480x270 only reaches 2x on Deck (960x540), leaving a much smaller picture.*

A) 384x216

B) 480x270

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 2
Screens rarely fit a whole-number scale exactly (on Steam Deck, 384x216 at 3x leaves bands at the edges of the 1280x800 screen). What should fill the leftover space?

*Recommendation: C. It uses the Deck's taller screen for more scenery while keeping the play area, and so fairness and difficulty, identical on every screen.*

A) Black borders

B) A decorative frame (for example a carved-wood or manuscript border)

C) Extend the background art to fill the space, but keep the playable area and camera framing exactly the same on every screen

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 3
What should the default gamepad and Steam Deck layout be? (Every control can be remapped; this only sets the defaults.)

*Recommendation: A, the layout most players of modern beat 'em ups already know. It is reviewed again at the U2 playtest.*

A) Genre standard: bottom face button jumps, left face button is light attack, top is heavy attack, right is dodge (the Brute's sidestep); right shoulder is the super; left shoulder is block or parry (by class); right trigger is the team attack; grab happens by walking into an enemy and pressing light attack

B) No preference: draft one and tune it at the U2 playtest

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 4
How many players can share the keyboard?

*Recommendation: A. Two players on one keyboard runs into keyboard limits (some key combinations don't register when pressed together), which would hurt a game built on timing.*

A) One keyboard player (alongside any number of gamepads, up to 4 players)

B) Up to two players sharing one keyboard

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 5
What happens if a player's controller disconnects (or its battery dies) during play?

A) The game pauses for everyone and shows "Player N: reconnect a controller"; the player can reconnect or pick up any free controller

B) Play continues: the disconnected character stands still (and may be hurt) until a controller is reconnected

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 6
Per-player settings (button bindings, hold-instead-of-mash, simplified combos, assists): what should they be attached to so they are remembered?

*Recommendation: B. It is simple to understand ("I am player 2"); option C adds menus for little gain in a couch game.*

A) The physical controller (remembered per controller; follows the controller to whichever slot it joins)

B) The player slot (P1 to P4), whichever controller joins in that slot

C) Named local profiles that each player picks at join

X) Other (please describe after [Answer]: tag below)

[Answer]: A (superseded by Clarification 1: player slot)

## Question 7
What should happen if the save file is damaged or unreadable?

*Recommendation: A. No data is silently lost, and the player knows what happened.*

A) Keep a copy of the damaged file, start with default settings and progress, and show a short notice

B) Start with defaults silently

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 8
Should playtest builds include a debug overlay (hitboxes, frame time, tick time, input display), toggled by a button combination?

*Recommendation: A. It lets you give precise feedback ("that hit should have connected") and check Deck performance; release builds exclude it.*

A) Yes, in playtest builds only, removed from release builds

B) No debug overlay in any build

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Answer Analysis and Clarifications

- **Q6 (A, the physical controller):** ambiguous in practice. Godot identifies controllers by model, so two identical controllers can't be told apart between sessions. A follow-up was asked.
- **Q2 (B, a decorative frame):** clear. The frame's art style follows the U3 style references; U1 uses a plain placeholder frame. No follow-up needed.
- All other answers are single, clear options.

### Clarification 1
Settings follow the controller, but two controllers of the same model can't be told apart between sessions. How should that case work?

A) Per controller model: identical controllers share one set of settings

B) Per model normally; when two identical models are connected, the second one uses its player slot's settings instead

C) Switch to player slot: drop the per-controller idea and remember settings per player slot (P1 to P4)

X) Other (please describe after [Answer]: tag below)

[Answer]: C

---

## Execution Checklist (after answers are analysed)

- [x] Analyse answers for ambiguity; add follow-up questions if needed (Q6 needed Clarification 1)
- [x] `domain-entities.md`: InputFrame, action set, binding and device models, PlayerSlot, SettingsModel (keys, types, defaults, ranges, global vs per-player), ProfileData and the save envelope (version, checksum), Snapshot, SimEvent, AppFlow states
- [x] `business-logic-model.md`: the fixed-tick loop; sampling input into an InputFrame; device assignment, join and disconnect flow; hold-instead-of-mash; settings change flow; save and load flow (crash-safe write, version migration, damaged-file handling); snapshot, restore and state hash; how the screen is scaled
- [x] `business-rules.md`: numbered rules with validation (setting ranges, binding conflicts, one keyboard player, slot limits, save versioning, damaged-save handling, determinism rules such as no wall-clock time and a seeded random number generator)
- [x] `frontend-components.md`: scaling and viewport structure, the leftover-space treatment, the minimal app shell, the debug overlay
- [x] PBT-01 (advisory): testable properties identified per component (round-trips: save encode and decode, snapshot and restore; invariants: setting ranges, binding uniqueness, determinism)
- [x] Validate against US-30 and US-39 acceptance criteria and the U1 contributions to US-15, US-31, US-35, US-38 and US-41
