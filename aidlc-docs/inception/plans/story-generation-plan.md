# Story Generation Plan

**Stage**: INCEPTION - User Stories, Part 1 (Planning)
**Inputs**: `aidlc-docs/inception/requirements/requirements.md` (approved), `user-stories-assessment.md`
**Outputs**: `aidlc-docs/inception/user-stories/personas.md`, `aidlc-docs/inception/user-stories/stories.md`

---

## Breakdown approaches considered

| Approach | How it organises stories | Strength for this game | Weakness for this game |
|---|---|---|---|
| User journey-based | Along a play session: boot, join, choose class, play stage, checkpoint, boss, clear | Mirrors how a playtest is run; finds gaps between systems | Combat and class depth get spread thinly across steps |
| Feature-based | By system: combat, classes, enemies, co-op, progression... | Maps cleanly onto later units of work | Loses sight of the player experience |
| Persona-based | By player type | Keeps needs such as handheld play and accessibility visible | Shared features get repeated across personas |
| Domain-based | By game domain: player character, enemy, world, meta | Matches the code's likely structure | Too technical for stories |
| Epic-based | Feature epics with smaller stories under them | Scales to the full game; easy to tag slice vs full | Needs a journey check to avoid gaps |

**Recommendation**: a hybrid. **Epic-based, with epics drawn from features and ordered along the player journey.** Each story is tagged with the personas it serves, and a journey walkthrough at the end checks that a full slice session has no gaps. (Question 3 confirms the approach.)

---

## Planning Questions

Answer with a letter after each `[Answer]:` tag, or choose X and describe your own. (In this project the questions are asked one by one in chat, and answers are copied here word for word.)

## Question 1
Which player personas should the stories be written for? (Choose any combination, for example `A, B, D`.)

A) The solo player: plays alone, wants the story and a full challenge

B) The couch co-op group: 2 to 4 friends of mixed skill on one screen, one per class

C) The Steam Deck handheld player: short sessions, small screen, built-in controls

D) The genre veteran: masters combos, frame timing and the per-class defensive tools

E) The player who needs accessibility options (motor, visual or photosensitivity needs)

X) Other (please describe after [Answer]: tag below)

[Answer]: A, B, C, E

## Question 2
Should the stories include a "Director" persona (you) for the human-steering work: approving AI-drafted content, the asset list and the public record (NFR-THS, PIPE)?

A) Yes: include Director stories alongside player stories, as they are part of the thesis

B) No: player stories only; treat the approval process as process, not product

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 3
How should the stories be organised?

A) The recommended hybrid: feature epics, ordered along the player journey, tagged by persona, with a journey walkthrough as a gap check

B) Purely by the player journey (one session from boot to stage clear)

C) Purely by feature epic

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 4
Which parts of the game should get stories now?

A) Vertical slice only

B) Detailed stories for the vertical slice, plus one-line epic placeholders for full-game features (prologue, Acts 1 and 3, arcade mode, online co-op) as a backlog

X) Other (please describe after [Answer]: tag below)

[Answer]: B

## Question 5
How detailed should the class stories be?

A) One story per class covering its whole kit (attacks, defence, super), with detailed acceptance criteria

B) Separate stories for each class mechanic (for example "Knight block", "Duelist parry", "Archer depth-aimed shot")

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 6
What format should acceptance criteria use?

A) Given / When / Then scenarios

B) Plain checklists

C) Given / When / Then for rules that can be tested automatically, and checklists for "feel" items judged by playtesting

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 7
Should acceptance criteria include specific numbers now (for example "the parry window is 6 frames")?

A) No: describe behaviour now; set the numbers in Functional Design, where they can be tuned

B) Yes: include starting numbers now, as targets to tune later

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 8
Should stories carry priority labels within the slice?

A) Yes: MoSCoW (Must, Should, Could, Won't), so the slice can be cut down if needed

B) No: everything in the slice is required

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 9
Which assumptions in requirements section 8 do you confirm? (Choose any combination; any you do not choose becomes a follow-up question.)

A) Friendly fire is off by default and can be configured

B) The four players are always the four different classes (one player per class)

C) Teammates can revive downed players; a full-party wipe returns everyone to the last checkpoint

D) Players can drop in and drop out at checkpoints

E) Blood can be reduced or turned off in settings

X) Other (please describe after [Answer]: tag below)

[Answer]: A, B, C, D (E not selected; see Clarification 1)

## Question 10
Where is the Act 2 slice stage set? (Requirements open item; the AI will draft the details for your approval.)

A) A plague village: shuttered houses, pyres and a burning church

B) A market town on a festival night that has turned to massacre

C) An abbey and its farmland, where the monks performed the summoning

D) A mill and fields at harvest, with the possessed still working the land

X) Other (please describe after [Answer]: tag below)

[Answer]: A

## Question 11
Who or what is the slice stage's boss?

A) The village priest, possessed and swollen with a demon (if the setting has a church or abbey)

B) A local lord who made a pact with the Usurper and became part demon

C) A lesser-demon "brood" creature that spawns the stage's possessed

D) A beloved villager (for example the blacksmith), possessed: more tragic than monstrous

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Answer Analysis and Clarifications

Answers were checked for vague, contradictory or incomplete responses.

- **Q9:** Assumption E (blood can be reduced or turned off) was not selected, so it was asked as a follow-up.
- **Q2 vs. requirements NFR-THS and PIPE:** No Director persona, so the approval-tracking and asset-list requirements are treated as process requirements. The traceability table will list them as "covered by process, not by stories". This is consistent with the option chosen, so no follow-up is needed.
- **Q1 + Q9 (B):** A solo player controls one class, and the class is chosen at class select. This is consistent; no follow-up is needed.

### Clarification 1
Should players be able to reduce or turn off blood in settings?

A) Yes: blood can be reduced or turned off

B) No: blood is always shown

X) Other (please describe after [Answer]: tag below)

[Answer]: A

---

## Generation Steps (Part 2; executed only after this plan is approved)

- [x] Step 1: Generate `personas.md` with the personas chosen in Q1 and Q2: goals, frustrations, play context and the requirements each persona most depends on
- [x] Step 2: Define the epics (per Q3 and Q4), each linked to requirement IDs
- [x] Step 3: Write slice stories under each epic using "As a [persona], I want [goal], so that [benefit]", with class granularity per Q5
- [x] Step 4: Write acceptance criteria for each story in the Q6 format and Q7 level of detail
- [x] Step 5: Add priority labels per Q8
- [x] Step 6: Record the Q9 assumption decisions, and the Q10 and Q11 stage and boss choices, in the relevant stories
- [x] Step 7: Add full-game epic placeholders, if Q4 calls for them
- [x] Step 8: Map personas to stories (a persona-to-story matrix)
- [x] Step 9: Map stories to requirement IDs (a traceability table), and confirm every slice requirement is covered by at least one story
- [x] Step 10: Walk through a full slice session (boot, join, class select, stage, checkpoints, boss, clear) and confirm each step is covered by stories
- [x] Step 11: Check every story against INVEST (Independent, Negotiable, Valuable, Estimable, Small, Testable) and split or merge as needed
- [x] Step 12: Generate `stories.md` with epics, stories, acceptance criteria, priorities and the mapping tables
