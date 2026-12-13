class_name MoveDef
extends Resource
## One move's data (domain-entities §3): the contract U3, U4 and U6 add fighters through.
##
## Times are ticks. Speeds (step, knockback, lift) are fixed point per tick: 256 = 1 pixel per
## tick. Only MoveCompiler reads this resource; the simulation reads the compiled MoveTable.

enum Kind { LIGHT, HEAVY, LAUNCHER, AIR, GRAB_STRIKE, THROW, SUPER, TEAM, ENEMY }

## Stable id; MoveCompiler numbers moves in the order of these ids.
@export var id: StringName = &""
@export var kind: Kind = Kind.LIGHT
@export var startup: int = 4
@export var active: int = 3
@export var recovery: int = 10
@export var hitboxes: Array[HitboxDef] = []
## Damage before friendly-fire and assist scaling.
@export var damage: int = 0
@export var hitstun: int = 14
@export var blockstun: int = 10
## Hit-stop before the hit-stop setting is applied (BR-HIT-08).
@export var hitstop: int = 5
## Push along the attacker's facing, and lift, given on a hit.
@export var knockback_x: int = 256
@export var knockback_y: int = 0
## Launchers: the lift given to a grounded target (BR-JUG-01). 0 uses SimConfig.launch_lift.
@export var launch_lift: int = 0
@export var launches: bool = false
@export var knocks_down: bool = false
@export var blockable: bool = true
@export var parryable: bool = true
@export var staggers_armour: bool = false
@export var hits_airborne: bool = true
@export var hits_grounded: bool = true
## Forward movement per tick during start-up and active frames.
@export var step_x: int = 0
## Cancel window, inclusive (BR-ACT-03). -1 for none.
@export var cancel_from: int = -1
@export var cancel_to: int = -1
## The next light in the combo string, if any.
@export var next_in_string: MoveDef = null
## Invulnerable frames within the move, inclusive. -1 for none.
@export var invuln_from: int = -1
@export var invuln_to: int = -1
## Meter gained from this move's hits, in percent.
@export var meter_scale: int = 100
## Throws: damage a thrown body deals to each opponent it touches (BR-GRB-07).
@export var body_damage: int = 0


func total() -> int:
	return startup + active + recovery
