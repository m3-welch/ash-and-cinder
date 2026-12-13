# U2 Movement and Combat Core: Business Rules

Each rule has an ID, the rule itself, its source, and how it is checked: **T** = automated test, **P** = property-based test (property number from the business logic model), **R** = review or playtest. Numbers are first values, kept in data (NFR-MNT-01) and tuned at the U2 playtest gate.

## Movement and Camera

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-MOV-01 | Every fighter's floor position stays inside the stage's walkable band at the end of every tick. | US-04 | P16 |
| BR-MOV-02 | Walking speed is 1.5 px per tick along the stage and 1.0 px per tick in depth. | US-04 | T |
| BR-MOV-03 | A jump keeps its take-off depth and horizontal speed; there is no steering in the air. Apex 32 px, 32 ticks in the air. | US-05 | T |
| BR-MOV-04 | Fighters are drawn in order of depth (nearer the camera in front); equal depths by id. Shadows stay on the floor at the fighter's depth. | US-04, US-05 | T, R |
| BR-MOV-05 | The camera follows the midpoint of the leftmost and rightmost players, clamped to the stage; players can't move closer than 8 px to the view's edges. | US-06, FR-MOV-03 | P16 |
| BR-MOV-06 | A fighter with `can_jump = false` ignores JUMP (used by the Brute in U3). | US-05, US-18 | T |

## Actions and Cancels

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-ACT-01 | When several presses are buffered, the first allowed in this order wins: TEAM, SUPER, grab chord, DODGE, DEFEND, HEAVY, LIGHT, JUMP. | Design | T |
| BR-ACT-02 | A LIGHT before the current light's cancel window closes continues the string; otherwise the string resets to Light 1. | US-07, Q3 | T |
| BR-ACT-03 | Cancels allowed (Q3 A): light into the next light; any light into the launcher (HEAVY); any attack into SUPER from its first active frame; DODGE out of an attack's recovery only if that move hit. Nothing else cancels. | Q3 | T |
| BR-ACT-04 | One air attack per jump. Landing during an air attack ends it with 4 ticks of landing recovery. | US-07 | T |
| BR-ACT-05 | No object in the world can be picked up or used as a weapon. | FR-CMB-07 | R |
| BR-ACT-06 | Facing changes only while idle, walking or jumping, never during a move. | Design | T |
| BR-ACT-07 | With neutral input, every state returns to `IDLE` within a bounded time (no stuck states). | Robustness | P20 |

## Input Buffer

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-BUF-01 | A press stays usable for 8 ticks after it happens. | US-15, Q2 | T, P17 |
| BR-BUF-02 | Each press is used at most once; a press older than 8 ticks is ignored. | US-15 | P17 |
| BR-BUF-03 | The buffer lives in the simulation and is part of the snapshot, so buffering is identical on every machine. | US-15, NFR-PRF-02 | P18 |
| BR-BUF-04 | The buffer adds no delay: an allowed press acts in the tick it arrives. | NFR-PRF-03 | T |

## Hits

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-HIT-01 | A hit needs the hitbox and hurtbox to overlap on x and y. | US-04 | P14 |
| BR-HIT-02 | A hit also needs the attacker's and target's depths to differ by no more than 8 px. | US-04, FR-MOV-02, Q1 | P14 |
| BR-HIT-03 | Moves with `hits_airborne = false` never hit a target in the air. | US-05 | T |
| BR-HIT-04 | Each hit index of one move instance damages a given target at most once. | Design | P22 |
| BR-HIT-05 | Final damage = base, then halved for friendly fire, then scaled by the target's damage-taken assist, each step rounded down; never below 1 when base ≥ 1. | US-14, US-36 | P19 |
| BR-HIT-06 | Hits in one tick are applied in order of attacker id, hitbox index, target id. Two fighters hitting each other in the same tick both get hit. | Determinism | T |
| BR-HIT-07 | Every hit that lands gives hitstun (or launch or knockdown), knockback, a hit spark and a sound, whatever the effect settings. | US-13, US-33 | T, R |
| BR-HIT-08 | Hit-stop = the move's hit-stop × `access.hitstop` ÷ 100, rounded down, for the attacker and the target. Defaults: light 5, heavy 9, super 14 ticks (Q4 A). If either already has hit-stop, the larger value stays. | US-13, US-33, Q4 | T |
| BR-HIT-09 | Armour is never damaged, removed or shown breaking; there is no armour durability in the model. | FR-CMB-06, US-13 | R |
| BR-HIT-10 | Being hit while holding someone ends the grab at once. | Design | T |

## Defences

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-DEF-01 | Dodge invulnerability (ticks 3 to 12) prevents every hit, grab and throw. | US-10 | T |
| BR-DEF-02 | Block stops damage and hitstun from blockable hits from the front only; it gives blockstun and pushback. | FR-CMB-03, Q12 | T |
| BR-DEF-03 | A parry within the window stops a parryable hit from the front and staggers the attacker for 30 ticks; a missed parry gives 12 ticks of recovery. | FR-CMB-03, Q12 | T |
| BR-DEF-04 | The parry window is 6 ticks; the defence-window assist makes it 9 (WIDE) or 12 (WIDEST) for that player only. | US-36 | T |
| BR-DEF-05 | Super armour takes the damage but no hitstun or knockback; a hit flagged `staggers_armour` gives a 12-tick stagger instead. | FR-CMB-03, Q12 | T |
| BR-DEF-06 | Unblockable and unparryable flags make block and parry fail; they don't affect dodge invulnerability or super armour. | Design | T |

## Dodge

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-DGE-01 | A dodge lasts 18 ticks: 2 start-up, 10 invulnerable, 6 recovery. It travels 3 px per tick for its invulnerable part in the held direction, including depth (depth at two thirds of the speed). | US-10 | T |
| BR-DGE-02 | With no direction held, the dodge is a backstep away from the way the fighter faces. | Q7 | T |
| BR-DGE-03 | After a dodge ends, another can't start for 15 ticks. | US-10 | T |
| BR-DGE-04 | A fighter with `can_dodge = false` performs its sidestep instead (the Brute, U3). | US-10, US-18 | T |

## Grab and Throw

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-GRB-01 | A grab is LIGHT and HEAVY pressed within 3 ticks of each other, either order. If the first press already started a move that is still in start-up, the start-up becomes the grab. | Q5, Q5a | T |
| BR-GRB-02 | A grab takes the nearest opponent within 12 px in front, within depth tolerance, on the ground, grabbable, not invulnerable, not knocked down, not already held. | US-08 | T |
| BR-GRB-03 | With no valid target, the grab whiffs: 16 ticks of recovery, no hitbox. | Q5b | T |
| BR-GRB-04 | A target with `grabbable = false` is never grabbed. | US-08 | T |
| BR-GRB-05 | A hold lasts at most 90 ticks, then the target breaks free. `holding` and `held_by` are always set and cleared together. | Design | P23 |
| BR-GRB-06 | While holding: LIGHT is a grab strike (up to 3, the third releases); HEAVY throws in the held direction (forward, back, up or down in depth); neutral HEAVY throws forward. | US-08 | T |
| BR-GRB-07 | A thrown fighter is a hitbox for the thrower's team: 80 damage to the thrown fighter, 50 to each opponent it touches, at most once each; it lands knocked down. | US-08 | T |
| BR-GRB-08 | Teammates are never grabbed, even with friendly fire on. | Design (US-14 spirit) | T, P15 |

## Launch, Juggle and Knockdown

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-JUG-01 | A launcher hit on a grounded, launchable target puts it in the air with lift 5 px per tick. | US-09 | T |
| BR-JUG-02 | Each further air hit lifts by (100 − 20 × air hits so far) % of the move's lift. | Q6 | T |
| BR-JUG-03 | After 5 air hits the target can't be hit until it lands. | US-09, Q6 | P13 |
| BR-JUG-04 | Landing from a launch or a throw always gives a knockdown. | Design | T |
| BR-JUG-05 | A knocked-down fighter can't be hit for 40 ticks, then gets up over 20 invulnerable ticks, plus 10 invulnerable ticks once standing. | Q10 | T |

## Meter and Supers

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-MTR-01 | Meter is between 0 and 3000 (3 segments of 1000) at all times. | US-11, Q8 | P12 |
| BR-MTR-02 | Dealing damage gives 4 meter per point; taking damage gives 3 per point; a blocked hit gives 1 per point to both sides; hitting a teammate gives none. | US-11 | T |
| BR-MTR-03 | SUPER with meter ≥ 1000 spends 1000 and starts the super; with less, nothing is spent and `SuperNotReady` is emitted. | US-11 | T, P12 |
| BR-MTR-04 | A super is invulnerable through its start-up. | Design | T |

## Team Attack

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-TEAM-01 | On TEAM, every player fighter with meter ≥ 2000 that is free to act or in a cancel window joins automatically. | US-12, Q9 | T |
| BR-TEAM-02 | It happens only with at least 2 players in the game and at least 2 participants including the initiator; otherwise nothing is spent and `TeamAttackUnavailable` is emitted. | US-12 | P21 |
| BR-TEAM-03 | Every participant spends 2000; nobody else spends anything. | US-12, Q8 | P21 |
| BR-TEAM-04 | It hits every enemy on screen for 150 per participant, and never hurts a player. | US-12 | T |
| BR-TEAM-05 | Participants are invulnerable through its start-up. | Design | T |

## Friendly Fire

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-FF-01 | With `rules.friendly_fire` off (the default), players' attacks and thrown bodies never damage, stun or knock back other players. | US-14 | P15 |
| BR-FF-02 | With it on, players' attacks on teammates deal half damage (rounded down, at least 1) with full hitstun and knockback. | US-14, Q11 | T |
| BR-FF-03 | Supers and team attacks never hit teammates, whatever the setting. | US-12 | T |

## Assists (per player)

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-ASST-01 | Damage taken is 100, 75 or 50 % (NORMAL, REDUCED, LOW), applied after friendly fire. | US-36 | T, P19 |
| BR-ASST-02 | Assists affect only the player who set them, and nothing on screen shows them. | US-35, US-36 | T, R |
| BR-ASST-03 | Simplified combos: one LIGHT performs the kit's auto-combo, each step at the start of the previous move's cancel window; DODGE, DEFEND, SUPER or being hit stops it. | US-35 | T |
| BR-ASST-04 | Hold-instead-of-mash pulses (U1) count as ordinary LIGHT presses. | US-35 | T |

## Effects (view only; never in the simulation)

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-FX-01 | Blood follows `content.blood`. FULL: a burst at the hit and floor marks that fade over 4 seconds. REDUCED: smaller bursts, no floor marks. OFF: no blood. Changes apply from the next hit. | US-13, US-37, Q14 | T, R |
| BR-FX-02 | Screen shake (heavy hits, launches, supers) is scaled by `access.screen_shake`; 0 turns it off. Offsets are whole pixels. | US-33 | T |
| BR-FX-03 | Flashes (super start, parry) are scaled by `access.flash`; 0 turns them off. | US-33 | T |
| BR-FX-04 | With shake, flash, hit-stop and blood all off, every hit still shows a spark, plays a sound and has knockback. | US-33, US-37 | R |
| BR-FX-05 | No gore or dismemberment, ever. Blood is dark red drops and pools only. | NFR-RATE-01 | R |
| BR-FX-06 | Effects never change simulation state, so the state hash is the same whatever the effect settings. | Determinism | T |

## Training Dummies (playtest gate)

| ID | Rule | Source | Check |
|---|---|---|---|
| BR-DUM-01 | Dummies have three modes, switched by a debug key: stand still, block, or attack every 90 ticks with a readable strike (start-up 14). | Q13 | T, R |
| BR-DUM-02 | Dummies never die: at 0 health they are knocked down and get up with full health; after 120 ticks without being hit they refill. | Q13 | T |
| BR-DUM-03 | In U2, players at 0 health are knocked down and refilled (being downed and revived come in U5). | Scope | T |
