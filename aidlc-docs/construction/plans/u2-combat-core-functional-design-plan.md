# U2 Movement and Combat Core: Functional Design Plan

**Stage**: CONSTRUCTION - Unit 2 Movement and Combat Core - Functional Design
**Inputs**: `unit-of-work.md` (U2), `unit-of-work-story-map.md` (US-04, 05, 07 to 15, 33, 35, 36, 37 primary), `unit-of-work-dependency.md` (U2 to U3, U4, U6 contract: `Fighter`, `MoveDef`, `ActionStateMachine` states, `CombatResolver` hit rules), `components.md` (SIM-03 to SIM-07, VIEW-01 to VIEW-04), `requirements.md` (FR-MOV, FR-CMB, NFR-INP-04, NFR-PRF-02, 03, NFR-ACC-02, 04, 05, NFR-RATE-01, 02), U1 functional and NFR design and code (`GameAction`, `SettingsSchema`, `PlayerAssists`, `InputMapper`, `StageData`)
**Outputs** (in `aidlc-docs/construction/u2-combat-core/functional-design/`): `business-logic-model.md`, `business-rules.md`, `domain-entities.md`, `frontend-components.md` (WorldView, FxView, CameraView follow, AudioView, hitbox overlay)

## Already settled (not asked again)

| Topic | Settled in |
|---|---|
| Buttons: LIGHT, HEAVY, JUMP, DODGE, SUPER, DEFEND, TEAM, PAUSE, plus 8-way movement | U1 (`GameAction`) |
| Fixed 60 Hz tick, fixed-point maths at 1/256 px, deterministic state hash | U1 (BR-LOOP, BR-DET) |
| Hold-instead-of-mash for LIGHT, a pulse every 8 ticks | U1 (BR-INP) |
| Settings: shake, flash and hit-stop 0 to 100 %; blood FULL, REDUCED or OFF; friendly fire off by default | U1 (`SettingsSchema`) |
| Per-player assists: damage taken 100, 75 or 50 %; defence window NORMAL, WIDE or WIDEST; simplified combos | U1 (`PlayerAssists`) |
| Test floor: x 16 to 368, depth 128 to 200 (a 72 px band) at 384x216 | U1 (`test_floor.tres`) |
| Class kits, class defences and the Brute's exceptions | U3 |

## Plan

- [x] 1. Collect answers to the questions below (asked one by one in chat, copied here word for word)
- [x] 2. Check answers for ambiguity; ask follow-ups if needed
- [x] 3. `domain-entities.md`: Fighter (3-axis position, velocity, facing, team, health, meter, state, timers, armour mode, capability flags), MoveDef (frame data, hitbox timeline, cancel windows, damage, knockback, hit-stop, launch, flags), HitboxDef and HurtboxDef, InputBuffer, MeterState, TrainingDummy, new SimEvents
- [x] 4. `business-logic-model.md`: per-tick order (input buffer, intents, state machine, movement, hit resolution, meter, events); state machine diagram with text alternative; hit resolution flow; grab and throw; launch and juggle; super and team attack flows
- [x] 5. `business-rules.md`: numbered rules (BR-MOV, BR-ACT, BR-BUF, BR-HIT, BR-DEF, BR-GRB, BR-JUG, BR-MTR, BR-TEAM, BR-FF, BR-FX, BR-ASST), each with its check method; first numbers for every tunable
- [x] 6. `frontend-components.md`: WorldView (depth sort, shadows), FxView (sparks, blood, shake, flash, hit-stop following settings), CameraView (follow), AudioView (placeholder sounds), hitbox and hurtbox overlay, meter readout
- [x] 7. PBT-01: list testable properties (round-trips, invariants such as meter bounds, juggle limit and depth rule)
- [x] 8. Present the completion message and wait for approval

## Categories evaluated

| Category | Covered by |
|---|---|
| Business logic modelling | Q3 (cancels), Q6 (juggle), Q10 (knockdown) |
| Domain model | Q8 (meter shape), Q12 (generic defences in U2) |
| Business rules | Q1 (depth tolerance), Q2 (input buffer), Q4 (hit feel), Q7 (dodge), Q9 (team attack), Q11 (friendly fire) |
| Data flow | Settled by U1: settings reach the simulation only from the next tick |
| Integration points | None outside the game. The U2 to U3, U4, U6 contract is shaped by Q12 |
| Error handling | Invalid inputs cannot occur (fixed action set); Q10 covers stuck states (wake-up) |
| Business scenarios | Q5 (grab), Q9 (team attack with mixed meter), Q13 (training dummies) |
| Frontend components | Q14 (blood on the floor), Q13 (playtest gate) |

---

## Questions

Answers are asked one by one in chat and copied here word for word.

## Question 1
How close in depth must an attacker and target be for a hit to connect (FR-MOV-02)? The floor band is 72 px deep.

*Recommendation: B. About the width of a character's feet: lining up feels fair without being fiddly, and arrows (U3) stay readable.*

A) Strict: within 5 px either way

B) Standard: within 8 px either way

C) Forgiving: within 12 px either way

X) Other

[Answer]: B (Within 8 px (Recommended))

## Question 2
How early may a button be pressed and still come out when the current action allows it (US-15)?

*Recommendation: B. Long enough for combos to feel reliable, short enough that a stale press doesn't fire unexpectedly.*

A) 5 ticks (about 83 ms)

B) 8 ticks (about 133 ms)

C) 12 ticks (200 ms)

X) Other

[Answer]: B (8 ticks, ~133 ms (Recommended))

## Question 3
What may cancel into what?

*Recommendation: A. The genre's common grammar: combos flow, heavy finishes, and a dodge or super can bail you out, but only after you commit.*

A) Light strings into light, any light into heavy as a finisher, any attack into super; dodge cancels attacks only on hit

B) Only the light string chains; everything else must finish first

C) Generous: any attack cancels into any other action during its recovery

X) Other

[Answer]: A (Genre standard (Recommended))

## Question 4
How should hits feel by default (FR-CMB-08)? Players can turn hit-stop and shake down (US-33).

*Recommendation: A. It matches the dark, brutal tone the requirements ask for.*

A) Heavy: long hit-stop (light 5, heavy 9, super 14 ticks) and big knockback

B) Snappy: short hit-stop (light 3, heavy 5, super 8 ticks) and moderate knockback

X) Other

[Answer]: A (Heavy (Recommended))

## Question 5
How does a grab start (US-08)?

*Recommendation: A. The genre convention and what US-08 describes; no extra button needed.*

A) Walk into a grabbable enemy at the same depth while they aren't attacking

B) Walk into them and keep pushing toward them for a short moment (about 10 ticks)

C) A button: LIGHT and HEAVY together when touching

X) Other

[Answer]: C (Button: LIGHT + HEAVY)

## Question 6
How is juggling limited (US-09)?

*Recommendation: C. Each hit lifting less makes juggles look natural, and the hard cap guarantees they always end.*

A) A hit count: after N hits in the air the target falls and can't be hit again until it lands

B) Decay: each air hit lifts the target less, until it falls

C) Both: decay, plus a hard cap on hits

X) Other

[Answer]: C (Decay + hard cap (Recommended))

## Question 7
What does a dodge do with no direction held (US-10)?

*Recommendation: A. A backstep is the safest default escape from the thing in front of you.*

A) A backstep away from the way you face

B) An in-place dodge (invulnerable, no movement)

C) A roll forward

X) Other

[Answer]: A (Backstep (Recommended))

## Question 8
What shape is the super meter (US-11, US-12)?

*Recommendation: B. Segments give choices to plan around (spend now, or save for a team attack) without being hard to read.*

A) One bar: a super costs the whole bar; a team attack needs a full bar from each player

B) Three segments: a super costs 1 segment; a team attack costs 2 from each participant

C) Two segments: a super costs 1; a team attack costs 2 (the whole meter) from each participant

X) Other

[Answer]: B (Three segments (Recommended))

## Question 9
How does the team attack gather players (US-12)?

*Recommendation: A. It is what US-12 describes, and needs no coordination over voice.*

A) One player presses TEAM; every player with enough meter joins at once automatically

B) One player presses TEAM; others have about 2 seconds to press TEAM to join

X) Other

[Answer]: A (Auto-join (Recommended))

## Question 10
What happens when a character is knocked down?

*Recommendation: A. Standard and fair: no endless pinning, so players and enemies always get up.*

A) Can't be hit on the floor; gets up with a short invulnerability

B) Can be hit once on the floor (an "off the ground" hit); then gets up with invulnerability

X) Other

[Answer]: A (No floor hits (Recommended))

## Question 11
When friendly fire is turned on in settings (US-14), what does it do?

*Recommendation: B. Mistakes matter, but a stray combo doesn't wipe out a teammate.*

A) Full damage and knockback, the same as on enemies

B) Half damage, with full knockback and hitstun

C) Knockback and hitstun only, no damage

X) Other

[Answer]: B (Half damage (Recommended))

## Question 12
Should U2 build the general defence mechanics (block, parry, super armour, dodge invulnerability) and let the stand-in fighter switch between them for the playtest, so U3 only configures each class?

*Recommendation: A. The CombatResolver contract with U3, U4 and U6 includes these rules; building and testing them once in U2 keeps U3 about tuning the classes.*

A) Yes: build all four, switchable on the stand-in with a debug key

B) No: U2 has dodge only; block, parry and super armour come in U3

X) Other

[Answer]: A (Yes, build all four (Recommended))

## Question 13
What should the training dummies do at the U2 playtest gate?

*Recommendation: B. Attacking dummies are needed to test dodging, defences and hit-stop from the receiving side.*

A) Stand still and take hits

B) Switchable modes: stand still, block, or attack on a steady rhythm

X) Other

[Answer]: B (Switchable modes (Recommended))

## Question 14
Does blood stay on the floor (US-13, US-37)?

*Recommendation: B. It adds to the grim tone while keeping the screen readable, and "reduced" has a clear meaning.*

A) No: blood is only a short burst at the hit

B) Yes, for a few seconds before fading. REDUCED: smaller bursts, no floor marks. OFF: no blood at all

C) Yes, it stays for the whole fight zone. REDUCED: smaller bursts, no floor marks. OFF: none

X) Other

[Answer]: B (Few seconds, then fade (Recommended))

---

## Follow-up Questions (ambiguity check, Step 5)

Q5's answer (a LIGHT + HEAVY button) left two details open. Asked in chat.

## Question 5a
How is LIGHT + HEAVY told apart from a light attack, without adding delay to every light attack (NFR-PRF-03)?

A) 3-tick window, cancel: if HEAVY comes within 3 ticks of LIGHT (either order), the first attack's start-up turns into the grab. Light attacks keep zero added delay (Recommended)

B) 2-tick window, cancel

C) Delay every light attack by 3 ticks

X) Other

[Answer]: A (3-tick window, cancel (Recommended))

## Question 5b
What happens if LIGHT + HEAVY is pressed with no grabbable enemy in reach?

A) A short grab-miss animation with a little recovery (Recommended)

B) It becomes a heavy attack

C) Nothing happens

X) Other

[Answer]: A (Short whiff (Recommended))

No further ambiguity found.
