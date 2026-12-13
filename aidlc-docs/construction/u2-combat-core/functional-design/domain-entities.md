# U2 Movement and Combat Core: Domain Entities

All simulation numbers are whole numbers. Distances and speeds are fixed point (`Fx`): **256 = 1 pixel**, speeds are per tick, at 60 ticks per second. Time is counted in ticks. Every number here is a first value for the U2 playtest and lives in data (`SimConfig` or a `MoveDef`), never in code (NFR-MNT-01).

Axes: **x** along the stage (right is positive), **z** depth across the floor (larger is nearer the camera), **y** height above the floor (up is positive). A fighter's floor position is (x, z); y is 0 on the ground.

---

## 1. Fighter (SIM-03)

The common model for every combatant: players, training dummies, and later enemies (U4) and the boss (U6). It is data; behaviour lives in the systems in the business logic model. It extends U1's `SimEntity`.

| Field | Type | Meaning |
|---|---|---|
| `id` | int | Stable id; processing order follows it (BR-DET-03) |
| `team` | enum `PLAYERS`, `ENEMIES` | Who can hurt whom (BR-FF) |
| `slot` | int, -1 if none | The player slot that controls it |
| `x`, `z`, `y` | Fx | Position on three axes |
| `vx`, `vz`, `vy` | Fx per tick | Velocity |
| `facing` | -1 or 1 | Left or right |
| `health`, `health_max` | int | Stand-in fighter and dummies: 1000 |
| `meter` | int, 0 to 3000 | Super meter: 3 segments of 1000 (Q8) |
| `state` | `FighterState` | See §2 |
| `state_tick` | int | Ticks spent in the current state |
| `move` | `MoveDef` or none | The move being performed |
| `move_tick` | int | Frame of the current move, from 0 |
| `move_instance` | int | Rises with every new move; used so one move hits each target at most once |
| `combo_index` | int | Position in the light string; 0 when not in a string |
| `hitstop` | int | Ticks of frozen time left (attacker and target both freeze) |
| `stun` | int | Ticks left in hitstun, blockstun or stagger |
| `invuln` | int | Ticks of invulnerability left (dodge, wake-up, super start) |
| `juggle_hits` | int | Air hits taken since the last launch (Q6) |
| `air_attack_used` | bool | One air attack per jump |
| `dodge_cooldown` | int | Ticks before another dodge is allowed |
| `held_by`, `holding` | id or -1 | Grab links (§5) |
| `hold_tick` | int | Ticks the current grab has lasted |
| `defence_mode` | enum `NONE`, `BLOCK`, `PARRY`, `SUPER_ARMOUR` | Which defence DEFEND uses. Switchable on the stand-in by a debug key in U2 (Q12); set by class in U3 |
| `can_jump`, `can_dodge`, `grabbable`, `launchable` | bool | Capability flags. The Brute (U3) sets `can_jump = false` and `can_dodge = false` (sidestep instead); the boss (U6) sets `grabbable = false` |
| `kit` | `FighterKit` | The fighter's moves (§3) |
| `assists` | `PlayerAssists` | From U1: damage taken %, defence window, simplified combos |

There is deliberately **no armour durability field**: armour is never damaged, removed or shown breaking (FR-CMB-06). "Super armour" is a defence mode that ignores flinching, not a resource.

## 2. FighterState (enumeration, SIM-04)

| State | Ground or air | Meaning |
|---|---|---|
| `IDLE` | ground | Standing |
| `WALK` | ground | Moving in x and z |
| `JUMP` | air | Rising or falling; keeps the depth it jumped from |
| `ATTACK` | ground | Performing a ground move |
| `AIR_ATTACK` | air | Performing an air move |
| `GRAB_WHIFF` | ground | LIGHT + HEAVY missed; short recovery (Q5b) |
| `GRABBING` | ground | Holding a target |
| `HELD` | ground | Being held |
| `THROWN` | air | Flying after a throw; is itself a hitbox |
| `BLOCK` | ground | DEFEND held in block mode |
| `BLOCKSTUN` | ground | Pushed back after blocking a hit |
| `PARRY` | ground | Parry window open |
| `PARRY_RECOVERY` | ground | Parry missed; vulnerable |
| `STAGGER` | ground | Reeling after being parried, or an armour-staggering hit |
| `DODGE` | ground | Dodging; invulnerable in the middle part |
| `SIDESTEP` | ground | Defined for the Brute; used from U3 |
| `HITSTUN` | ground | Flinching after a hit |
| `LAUNCHED` | air | Knocked into the air; can be juggled |
| `KNOCKDOWN` | floor | Lying down; cannot be hit (Q10) |
| `GETUP` | ground | Rising; invulnerable |
| `SUPER` | ground | Performing a super |
| `TEAM_ATTACK` | ground | Taking part in a team attack |

## 3. MoveDef and FighterKit

### MoveDef (data resource; the contract with U3, U4 and U6)

| Field | Type | Meaning |
|---|---|---|
| `id` | StringName | For example `standin_light_1` |
| `kind` | enum `LIGHT`, `HEAVY`, `LAUNCHER`, `AIR`, `GRAB_STRIKE`, `THROW`, `SUPER`, `TEAM`, `ENEMY` | Decides which cancels apply (BR-ACT) |
| `startup`, `active`, `recovery` | int ticks | Frame data; total = sum |
| `hitboxes` | Array[`HitboxDef`] | The hitbox timeline (§4) |
| `damage` | int | Before friendly-fire and assist scaling |
| `hitstun` | int ticks | Stun on a clean hit |
| `blockstun` | int ticks | Stun on a blocked hit |
| `hitstop` | int ticks | Before the hit-stop setting is applied |
| `knockback_x`, `knockback_y` | Fx per tick | Initial push along the attacker's facing, and lift |
| `launches` | bool | Puts a ground target into `LAUNCHED` |
| `knocks_down` | bool | Ends in `KNOCKDOWN` instead of `HITSTUN` |
| `blockable`, `parryable` | bool | Default true |
| `staggers_armour` | bool | Briefly staggers a super-armoured target (U3 Brute rule, U4 enemy moves) |
| `hits_airborne`, `hits_grounded` | bool | Ground-only moves set `hits_airborne = false` (US-05) |
| `step_x` | Fx per tick | Forward movement during startup and active frames |
| `cancel_from`, `cancel_to` | int ticks | The cancel window (BR-ACT-03) |
| `cancel_into` | set of move kinds | What may follow inside the window |
| `next_in_string` | MoveDef or none | The next light in the combo string |
| `invuln_from`, `invuln_to` | int ticks | Invulnerable frames within the move (supers) |
| `meter_scale` | int % | Meter gained from this move's hits; default 100 |

### FighterKit

Holds one fighter's moves: `light_string` (ordered), `heavy`, `launcher` (the heavy used as a string finisher), `air_light`, `air_heavy`, `grab_strike`, `throws` (forward, back, up, down), `super`, `team`, plus the `auto_combo` used by simplified combos (US-35).

### The stand-in fighter's kit (U2 only; U3 replaces it with the four classes)

| Move | Startup | Active | Recovery | Damage | Hitstun | Hit-stop | Notes |
|---|---|---|---|---|---|---|---|
| Light 1 | 4 | 3 | 10 | 30 | 14 | 5 | Cancel window 7 to 14 |
| Light 2 | 5 | 3 | 12 | 30 | 14 | 5 | Cancel window 8 to 16 |
| Light 3 | 6 | 4 | 16 | 45 | 20 | 5 | Pushes back; end of string |
| Heavy | 12 | 4 | 20 | 70 | 22 | 9 | Big knockback; from neutral |
| Launcher | 9 | 4 | 18 | 60 | n/a | 9 | Heavy as a finisher after Light 1 or 2: lifts the target |
| Air light | 4 | 6 | 8 (or until landing) | 35 | 14 | 5 | |
| Air heavy | 7 | 5 | 12 (or until landing) | 55 | 18 | 9 | Knocks down a ground target |
| Grab strike | 4 | 2 | 10 | 20 | n/a | 5 | Up to 3 while holding; the third releases |
| Throw | 6 | n/a | 16 | 80 thrown, 50 to bodies hit | n/a | 9 | Forward, back, up (into depth) or down (out of depth) |
| Super | 10 (invulnerable) | 20 (4 hits) | 24 | 4 x 50 | 24 | 14 | Wide area around the fighter; costs 1 segment |
| Team attack | 30 (all invulnerable) | 1 | 20 | 150 per participant | n/a | 14 | Hits every enemy on screen; costs 2 segments each |

Hitbox sizes and offsets go in the data files; the overlay (frontend-components.md) shows them at the playtest.

## 4. HitboxDef, HurtboxDef and the Hit Registry

| Entity | Fields |
|---|---|
| `HitboxDef` | `from_tick`, `to_tick`; `offset_x` (flipped by facing), `offset_y`, `width`, `height` (Fx). Depth reach is not per hitbox: it is the global depth tolerance (BR-HIT-02) |
| `HurtboxDef` | Per fighter: `width`, `height` (stand-in 20 x 44 px). Absent while invulnerable or in `KNOCKDOWN` |
| `HitRegistry` | Per attacker: the set of target ids already hit by the current `move_instance`. Cleared when a new move starts. Multi-hit moves (the super) list one registry entry per hit index |

## 5. Grab Link

A grab is a pair of links: `attacker.holding = target.id` and `target.held_by = attacker.id`, always set and cleared together (P23). `hold_tick` counts up to the hold limit (90 ticks), after which the target breaks free.

## 6. InputBuffer (SIM-05)

| Field | Meaning |
|---|---|
| `history` | Ring of the last 16 `InputFrame`s for one player (U1's packed frame) |
| `press_tick[action]` | For each button: the tick it was last pressed, or none |
| `consumed[action]` | Whether that press has been used |

Operations: `push(frame)`; `pressed_within(action, window)`; `consume_if_pressed(action, window) -> bool`; `chord_within(a, b, window) -> bool` for LIGHT + HEAVY (Q5a). Window lengths come from `SimConfig`: buffer 8 ticks (Q2), chord 3 ticks (Q5a).

## 7. Meter (SIM-07)

Meter lives on the fighter (`meter`, 0 to 3000). Constants in `SimConfig`:

| Constant | Value |
|---|---|
| `meter_segment` | 1000 |
| `meter_max` | 3000 (3 segments, Q8) |
| `super_cost` | 1000 |
| `team_cost` | 2000 per participant |
| `meter_per_damage_dealt` | 4 per point of damage dealt to an opponent |
| `meter_per_damage_taken` | 3 per point of damage taken |
| `meter_per_block` | 1 per point the blocked hit would have dealt, to both sides |

## 8. TrainingDummy

A `Fighter` on team `ENEMIES` with a `dummy_mode`:

| Mode | Behaviour |
|---|---|
| `STAND` | Never acts; takes every hit |
| `BLOCK` | Always blocks hits from the front (block mode); can still be grabbed, hit from behind, or hit by unblockable moves |
| `ATTACK` | Every 90 ticks, faces the nearest player and performs a medium strike (startup 14, so it can be read and dodged) |

Dummies never die. At 0 health they are knocked down and stand up with full health. Without being hit for 120 ticks, they also refill to full health.

## 9. Simulation Settings Used (from U1)

| Setting | Reaches the simulation as | Effect |
|---|---|---|
| `rules.friendly_fire` | `rules.friendly_fire` | BR-FF |
| `access.hitstop` | `rules.hitstop_pct` (0 to 100) | Scales every hit-stop (BR-HIT-08) |
| `assist.damage_taken` | `PlayerAssists.damage_taken_pct` | BR-ASST-01 |
| `assist.defence_window` | `PlayerAssists.defence_window` | BR-DEF-04 |
| simplified combos | `PlayerAssists.simplified_combos` | BR-ASST-03 |

`access.screen_shake`, `access.flash` and `content.blood` never reach the simulation; only the view reads them (BR-FX).

## 10. New SimEvents

All carry the tick and the ids involved. The view and audio react to them; they never change simulation state.

| Event | Extra data |
|---|---|
| `HitLanded` | attacker, target, move id, damage, position, `heavy` flag, `launch` flag, `blood` amount (0, 1 or 2) |
| `HitBlocked`, `HitParried` | attacker, defender, position |
| `ArmourAbsorbed` | target, damage (super armour took the hit) |
| `Whiffed` | fighter, move id (for the grab-miss sound) |
| `Launched`, `KnockedDown`, `GotUp`, `Landed` | fighter |
| `GrabStarted`, `GrabBroken`, `Thrown` | attacker, target, direction |
| `DodgeStarted` | fighter |
| `SuperStarted` | fighter |
| `SuperNotReady` | fighter (meter below cost) |
| `TeamAttackStarted` | initiator, participants |
| `TeamAttackUnavailable` | fighter |
| `MeterChanged` | fighter, old, new |
