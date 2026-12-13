# U2 Movement and Combat Core: Business Logic Model

Builds on U1's tick loop: `GameSimulation.tick(inputs) -> TickResult` runs once per physics step while `AppFlow` is `PLAYING`. U2 fills in what happens inside a tick. Entities and numbers are in `domain-entities.md`; numbered rules are in `business-rules.md`.

## 1. Order of Work in One Tick

Every step goes through fighters in ascending id order (BR-DET-03), so the result never depends on dictionary or node order.

1. **Buffer input**: for each player fighter, `InputBuffer.push(frame)`. Simplified combos are expanded here (§9).
2. **Timers**: count down `hitstop`, `stun`, `invuln`, `dodge_cooldown`. A fighter with `hitstop > 0` skips steps 3 to 5 this tick (time is frozen for it).
3. **Decide**: `ActionStateMachine.step(fighter, intent)`. It reads the buffer, applies cancels and capability flags, and changes state or starts a move (§2, §3).
4. **Move**: walking, jump arcs, knockback with friction, throws in flight. Then clamp to the walkable floor and to the camera's edges (§4).
5. **Advance moves**: `move_tick += 1`; the hitboxes active on this frame are collected.
6. **Resolve hits**: `CombatResolver.resolve(world)` checks every active hitbox against every hurtbox and applies results (§5).
7. **Meter**: `MeterSystem` applies the gains queued in step 6, then supers and team attacks requested in step 3 are paid for (§8).
8. **Camera**: update the camera's x position (§4).
9. **Events**: the tick's `SimEvent`s go into the `TickResult` for the view and audio.

## 2. Action State Machine (SIM-04)

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> WALK: move input
    WALK --> IDLE: no move input
    IDLE --> JUMP: JUMP
    WALK --> JUMP: JUMP
    IDLE --> ATTACK: LIGHT or HEAVY
    WALK --> ATTACK: LIGHT or HEAVY
    ATTACK --> ATTACK: cancel into next move
    ATTACK --> IDLE: move ends
    JUMP --> AIR_ATTACK: LIGHT or HEAVY
    AIR_ATTACK --> JUMP: move ends in the air
    JUMP --> IDLE: lands
    AIR_ATTACK --> IDLE: lands
    IDLE --> DODGE: DODGE
    WALK --> DODGE: DODGE
    ATTACK --> DODGE: DODGE after a hit
    DODGE --> IDLE: recovery ends
    IDLE --> BLOCK: DEFEND held
    BLOCK --> BLOCKSTUN: blocks a hit
    BLOCKSTUN --> BLOCK: stun ends
    BLOCK --> IDLE: DEFEND released
    IDLE --> PARRY: DEFEND pressed
    PARRY --> IDLE: parries a hit
    PARRY --> PARRY_RECOVERY: window closes
    PARRY_RECOVERY --> IDLE: recovery ends
    ATTACK --> GRABBING: chord in reach
    ATTACK --> GRAB_WHIFF: chord out of reach
    GRAB_WHIFF --> IDLE: recovery ends
    GRABBING --> IDLE: throw, third strike or break
    IDLE --> HITSTUN: hit
    HITSTUN --> IDLE: stun ends
    HITSTUN --> LAUNCHED: launcher hit
    LAUNCHED --> KNOCKDOWN: lands
    HITSTUN --> KNOCKDOWN: knockdown hit
    KNOCKDOWN --> GETUP: down time ends
    GETUP --> IDLE: getup ends
    IDLE --> SUPER: SUPER with meter
    SUPER --> IDLE: move ends
    IDLE --> TEAM_ATTACK: TEAM with partners
    TEAM_ATTACK --> IDLE: move ends
```

Text alternative: a fighter starts `IDLE`. Movement input switches between `IDLE` and `WALK`. JUMP leads to `JUMP`; an attack in the air leads to `AIR_ATTACK`; landing returns to `IDLE`. LIGHT or HEAVY starts `ATTACK`, which can cancel into the next move or return to `IDLE`. DODGE leads to `DODGE` from idle, walking, or an attack that has hit. DEFEND held enters `BLOCK` (with `BLOCKSTUN` after a blocked hit); DEFEND pressed in parry mode enters `PARRY`, which returns to `IDLE` on success or goes to `PARRY_RECOVERY` on a miss. The LIGHT + HEAVY chord turns an attack's start-up into `GRABBING` if a target is in reach, or `GRAB_WHIFF` if not. Being hit leads to `HITSTUN`, then `IDLE`, `LAUNCHED` or `KNOCKDOWN`; `LAUNCHED` lands into `KNOCKDOWN`; `KNOCKDOWN` leads to `GETUP` then `IDLE`. SUPER and TEAM start `SUPER` and `TEAM_ATTACK`, which return to `IDLE`. Not drawn, to keep the diagram readable: any hit-taking state can come from `WALK`, `ATTACK`, `PARRY_RECOVERY` and `GRAB_WHIFF` too; `HELD` and `THROWN` (§6); `STAGGER` (§7).

### Priority when several buttons are buffered

When a fighter is free to act (idle, walking, or inside a cancel window), the buffer is checked in this order and the first allowed action wins: **TEAM, SUPER, grab chord, DODGE, DEFEND, HEAVY, LIGHT, JUMP**. Then movement. A press that is not allowed now stays in the buffer until it expires (BR-BUF-02).

## 3. Attacks, Strings and Cancels (US-07, Q3)

- **Light string**: LIGHT starts Light 1. A LIGHT pressed (or buffered) before the current light's cancel window closes is performed as the next light in the string, starting at the first frame of the window. If the window closes with no press, the string resets: the next LIGHT starts Light 1 again (BR-ACT-02).
- **Heavy**: HEAVY from neutral performs the heavy. HEAVY inside a light's cancel window performs the **launcher** as the string's finisher (Q3 A).
- **Super**: SUPER may cancel any attack from the first active frame to the end of recovery, if the meter holds a segment.
- **Dodge**: may cancel an attack's recovery only if that move has already hit something (Q3 A).
- **Air attacks**: one per jump; they end when their frames run out (back to `JUMP`) or on landing (straight to `IDLE`, with a 4-tick landing recovery).
- **No pick-ups**: nothing on the floor can be picked up or thrown (FR-CMB-07); the simulation has no item entities.

## 4. Movement, Jumping and Camera (US-04, US-05)

- **Walking**: 1.5 px per tick along x; 1.0 px per tick in depth (z). Diagonals use both, no normalisation (classic belt-scroller feel). Facing follows the last horizontal input, except during moves.
- **Jumping**: launch speed 4 px per tick up, gravity 0.25 px per tick per tick, so the apex is 32 px and the jump lasts 32 ticks. The horizontal speed at take-off is kept; there is no steering in the air. Depth (z) never changes in the air.
- **Knockback**: a hit sets `vx` along the attacker's facing and `vy` for lift. On the ground, friction of 0.25 px per tick per tick slows it.
- **Floor**: every fighter's (x, z) is clamped to the stage's walkable band every tick (BR-MOV-01).
- **Camera** (follow only in U2; fight zones are U5): the camera centre x is the midpoint of the leftmost and rightmost players, clamped so the view stays on the stage. Players are clamped to the view minus an 8 px margin, so co-op players can never leave the screen. The camera lives in the simulation (it affects where players can go), and is part of the state hash.

## 5. Hit Resolution (SIM-06)

For each attacker with active hitboxes (id order), for each hitbox, for each other fighter (id order):

1. **Skip** if the target is the attacker, is already in the hit registry for this move instance and hit index, or has no hurtbox (invulnerable, knocked down, or getting up).
2. **Teams**: a target on the attacker's team is skipped unless friendly fire is on; supers, team attacks and throws' landing damage never hit teammates (BR-FF).
3. **Overlap**: the hitbox and hurtbox must overlap on x and y, **and** the two fighters' depths must be within 8 px (Q1). Ground-only moves skip airborne targets (`hits_airborne = false`).
4. **Defence** (§7): dodge invulnerability → nothing; parry window → parried; block from the front → blocked; super armour → damage without flinch.
5. **Damage**: `base`, then friendly fire (half, rounded down), then the target's damage-taken assist (rounded down), never below 1 if `base` ≥ 1 (BR-HIT-05).
6. **Reaction**: hitstun, knockback, launch or knockdown, per the move and the target's state (§6 for air targets).
7. **Hit-stop**: attacker and target both get `hitstop = move.hitstop × hitstop_pct ÷ 100` (rounded down). If one already has hit-stop, it keeps the larger value.
8. **Record**: add the target to the hit registry; queue meter gains; emit `HitLanded` (or `HitBlocked`, `HitParried`, `ArmourAbsorbed`).

Within one tick, hits are applied in a fixed order: attacker id, then hitbox index, then target id. If two fighters hit each other in the same tick, both hits land (a trade).

## 6. Launch, Juggle and Knockdown (US-09, Q6, Q10)

- A **launcher** hit on a grounded target puts it in `LAUNCHED` with lift 5 px per tick and sets `juggle_hits = 0`.
- **Juggle decay**: each further air hit re-lifts the target by the move's lift × (100 − 20 × `juggle_hits`)% and then adds 1 to `juggle_hits`. So successive lifts are 100 %, 80 %, 60 %, 40 %, 20 %.
- **Hard cap**: after 5 air hits the target becomes **untouchable** (no hurtbox) until it lands. Juggles therefore always end (P13).
- **Landing** from `LAUNCHED` or `THROWN` always gives `KNOCKDOWN`.
- **Knockdown**: 40 ticks lying down with no hurtbox (Q10 A, no floor hits), then `GETUP` for 20 ticks, invulnerable, plus 10 more invulnerable ticks once standing.
- A non-launcher hit on a target that is jumping (not launched) knocks it down: jumping is not a free escape from air attacks.

## 7. Defences (Q12: all four built in U2)

The stand-in's `defence_mode` is switched with a debug key at the playtest; U3 fixes one per class.

| Mode | DEFEND does | On a hit from the front | On a hit from behind | Against unblockable or unparryable moves |
|---|---|---|---|---|
| `BLOCK` | Hold to block | No damage; blockstun and pushback; meter to both sides | Normal hit | Normal hit |
| `PARRY` | Press to open a parry window: 6 ticks (WIDE 9, WIDEST 12) | No damage; the attacker is staggered for 30 ticks; the defender can act at once | Normal hit | Normal hit |
| `SUPER_ARMOUR` | Nothing (it is always on) | Damage is taken, but no hitstun or knockback; moves flagged `staggers_armour` cause a 12-tick stagger | Same | Same (armour is not affected by those flags) |
| (any) dodge | DODGE | Invulnerable from tick 3 to tick 12 of the dodge | Same | Same |

A missed parry (window closes with no hit) leaves 12 ticks of `PARRY_RECOVERY`, so parry can't be held or spammed.

## 8. Meter, Supers and the Team Attack (US-11, US-12, Q8, Q9)

- **Gain**: dealing damage to an opponent gives 4 meter per damage point; taking damage gives 3; a blocked hit gives 1 per point to both sides. Hits on teammates (friendly fire) give no meter. Meter is clamped to 0 to 3000 after every change (P12).
- **Super**: SUPER with meter ≥ 1000 spends 1000 and starts the super, invulnerable through its start-up. With less, nothing is spent and `SuperNotReady` is emitted (the view shows the meter isn't ready).
- **Team attack** (auto-join, Q9 A): when a player presses TEAM, the participants are every player fighter (in id order) that has meter ≥ 2000 and is free to act or in a cancel window. The team attack happens only if there are **at least 2 players in the game and at least 2 participants including the initiator**. Then every participant spends 2000 and enters `TEAM_ATTACK`, invulnerable for its start-up; it hits every enemy on screen for 150 per participant. Players are never hurt by it, whatever the friendly-fire setting. Otherwise nothing is spent and `TeamAttackUnavailable` is emitted. Solo play never depends on it.

## 9. Input Buffer and Assists (US-15, US-35, US-36)

- **Buffer**: a press counts for 8 ticks (Q2). Each press is used at most once; expired presses are ignored (P17).
- **Grab chord** (Q5a): LIGHT and HEAVY pressed within 3 ticks of each other, in either order. If the first press already started a light or heavy, and that move is still in start-up, the start-up turns into the grab, so normal attacks get no added delay. Once its active frames have begun, the chord no longer counts.
- **Hold instead of mash** (U1): LIGHT pulses every 8 ticks while held; each pulse is an ordinary press here.
- **Simplified combos** (per player): one LIGHT press queues the kit's `auto_combo` (stand-in: Light 1, Light 2, then the launcher). Each step fires at the start of the previous move's cancel window. DODGE, DEFEND, SUPER or being hit cancels the rest. It applies only to that player (US-35).
- **Damage taken** (per player): 100, 75 or 50 % of incoming damage (BR-ASST-01).
- **Defence window** (per player): widens the parry window (§7); nothing on screen marks a player who uses assists (US-36).

## 10. Grab and Throw (US-08, Q5)

1. **Start**: the LIGHT + HEAVY chord (§9). The target must be an opponent within 12 px in front of the attacker's body, within the depth tolerance, on the ground, `grabbable`, not invulnerable, not knocked down and not already held. The nearest such target wins (ties: lower id).
2. **Miss**: if no target qualifies, `GRAB_WHIFF` plays: 16 ticks with no hitbox (Q5b). `Whiffed` is emitted.
3. **Hold**: the target is `HELD`, placed just in front of the attacker at the same depth. The hold lasts at most 90 ticks; then the target breaks free (both pushed 8 px apart, `GrabBroken`).
4. **While holding**: LIGHT performs a grab strike (up to 3; the third releases the target with knockback). HEAVY performs a throw in the held direction: toward or away from facing (forward or back throw), or up or down in depth. With no direction, it throws forward.
5. **Thrown**: the target flies in `THROWN` and is itself a hitbox for the thrower's team. It takes 80 damage on release, and deals 50 to each opponent it touches (each at most once). It lands in `KNOCKDOWN`.
6. **Teammates are never grabbed**, even with friendly fire on.
7. If the attacker is hit while holding, the grab ends at once and the target drops to `IDLE`.

## 11. Testable Properties (PBT-01; feeds the blocking rules PBT-02 and PBT-03)

Numbering continues from U1 (P1 to P11).

| ID | Component | Property | Category |
|---|---|---|---|
| P12 | MeterSystem | After any sequence of gains, blocks and spends, meter stays in [0, 3000], and a spend happens only if the meter covered its cost | Invariant (PBT-03) |
| P13 | CombatResolver | For any sequence of air hits on a launched target, it takes at most 5 air hits and lands within a bounded number of ticks | Invariant / termination (PBT-03) |
| P14 | CombatResolver | A hit is recorded only if hitbox and hurtbox overlap on x and y and depths differ by ≤ 8 px; checked against a simple brute-force overlap oracle | Oracle |
| P15 | CombatResolver | With friendly fire off, for any inputs, no player fighter ever loses health, enters hitstun or is grabbed because of another player | Invariant (PBT-03) |
| P16 | Movement | For any inputs, every fighter stays inside the walkable band, and every player stays inside the camera view | Invariant (PBT-03) |
| P17 | InputBuffer | Against a simple list model: a press is consumed at most once, and never after its window | Oracle / stateful |
| P18 | GameSimulation | P4 and P5 extended to combat: snapshot and restore round-trips, and same inputs give the same hashes, with fighters, moves, grabs and meter in the state | Round-trip (PBT-02) |
| P19 | CombatResolver | Final damage is never more than base and never below 1 when base ≥ 1, for every friendly-fire and assist combination; it never rises when an assist is made stronger | Invariant / monotonic |
| P20 | ActionStateMachine | From any reachable state, with neutral input, a fighter returns to `IDLE` within a bounded number of ticks (no stuck states) | Invariant / liveness |
| P21 | MeterSystem | A team attack spends meter only from its participants; every participant had ≥ 2000 before; it never happens with fewer than 2 participants | Invariant |
| P22 | CombatResolver | A single hit index of a move instance damages each target at most once | Invariant |
| P23 | Grab | Grab links are always symmetrical (`holding` and `held_by` match), and every grab ends within 90 ticks | Invariant |

Properties that do not apply: idempotence and commutativity have no natural operation in U2 beyond what P17 covers.
