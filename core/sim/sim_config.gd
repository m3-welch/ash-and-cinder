class_name SimConfig
extends Resource
## Tunable simulation numbers (NFR-MNT-01). Distances and speeds are fixed point (Fx):
## 256 = one pixel, speeds per tick. Times are ticks at 60 per second. The values are the
## U2 playtest's first numbers (functional design); retuning changes only the .tres file.

## Fixed entity pool size (PAT-PRF-03). Running out is a test failure.
@export var max_entities: int = 64

@export_group("Movement")
## Walking: 1.5 px per tick along the stage, 1.0 px per tick in depth (BR-MOV-02).
@export var walk_speed_x: int = 384
@export var walk_speed_z: int = 256
## Jump: 3.875 px per tick up, gravity 0.25 px per tick per tick. Position moves before
## gravity applies, so this gives an apex of exactly 32 px and 32 ticks in the air (BR-MOV-03).
@export var jump_speed: int = 992
@export var gravity: int = 64
## Ground friction on knockback, per tick.
@export var friction: int = 64
## Recovery after landing from an air attack (BR-ACT-04).
@export var landing_lag: int = 4
## Players stay this far inside the camera's view (BR-MOV-05).
@export var camera_margin: int = 2048

@export_group("Input")
## A press stays usable this many ticks (BR-BUF-01, Q2).
@export var buffer_ticks: int = 8
## LIGHT and HEAVY within this many ticks of each other make a grab (BR-GRB-01, Q5a).
@export var chord_ticks: int = 3

@export_group("Hits")
## Attacker and target depths may differ by at most this much (BR-HIT-02, Q1): 8 px.
@export var depth_tolerance: int = 2048
## Lift for launchers whose move sets none (BR-JUG-01): 5 px per tick.
@export var launch_lift: int = 1280
## Lift for ordinary hits on a target already in the air (before decay).
@export var juggle_relift: int = 768
## Each air hit lifts this many percent less (BR-JUG-02, Q6).
@export var juggle_decay_pct: int = 20
## After this many air hits the target can't be hit until it lands (BR-JUG-03).
@export var juggle_cap: int = 5
## Lift given by a ground hit that knocks a target down, when its move sets none.
@export var knockdown_lift: int = 512
## Knockdown times (BR-JUG-05, Q10).
@export var knockdown_ticks: int = 40
@export var getup_ticks: int = 20
@export var wake_invuln_ticks: int = 10
## Push given to a blocker (BR-DEF-02).
@export var block_pushback: int = 384

@export_group("Defence")
## Dodge: start-up, invulnerable part and recovery; speed; cooldown (BR-DGE-01 to 03).
@export var dodge_startup: int = 2
@export var dodge_invuln: int = 10
@export var dodge_recovery: int = 6
@export var dodge_speed: int = 768
@export var dodge_cooldown: int = 15
## Sidestep (fighters that can't dodge, used by the Brute in U3): no invulnerability.
@export var sidestep_ticks: int = 20
@export var sidestep_speed: int = 256
## Parry window for each defence-window assist level: NORMAL, WIDE, WIDEST (BR-DEF-04).
@export var parry_windows: Array[int] = [6, 9, 12]
@export var parry_recovery: int = 12
## Stagger after being parried, and from a `staggers_armour` hit (BR-DEF-03, 05).
@export var parry_stagger: int = 30
@export var armour_stagger: int = 12

@export_group("Grab")
## Reach in front of the body (BR-GRB-02): 12 px.
@export var grab_reach: int = 3072
## Recovery of a missed grab (BR-GRB-03).
@export var grab_whiff_ticks: int = 16
## Longest hold (BR-GRB-05).
@export var grab_hold_ticks: int = 90
## Grab strikes before the target is released (BR-GRB-06).
@export var grab_strikes: int = 3
## Distance both are pushed apart when a grab breaks: 8 px.
@export var grab_break_push: int = 2048

@export_group("Meter")
## Three segments of 1000 (BR-MTR-01, Q8).
@export var meter_segment: int = 1000
@export var meter_max: int = 3000
@export var super_cost: int = 1000
@export var team_cost: int = 2000
## Meter per point of damage dealt, taken, and blocked (BR-MTR-02).
@export var meter_per_damage_dealt: int = 4
@export var meter_per_damage_taken: int = 3
@export var meter_per_block: int = 1
## Team attack damage per participant (BR-TEAM-04).
@export var team_damage: int = 150

@export_group("Training dummies")
## Attack-mode dummies strike this often (BR-DUM-01).
@export var dummy_attack_every: int = 90
## Dummies refill after this long without being hit (BR-DUM-02).
@export var dummy_refill_ticks: int = 120
