class_name FighterKit
extends Resource
## One fighter's moves and body (domain-entities §3). U2 has the stand-in and the training
## dummy; U3 adds the four classes, U4 the enemies and U6 the boss, by adding kits.

enum Defence { NONE, BLOCK, PARRY, SUPER_ARMOUR }

## Stable id; MoveCompiler numbers kits in the order of these ids.
@export var id: StringName = &""
## Player kits must have every move (MoveCompiler checks); dummies and enemies need fewer.
@export var is_player_kit: bool = true
@export var health: int = 1000
## Hurtbox, whole pixels.
@export var hurt_width: int = 20
@export var hurt_height: int = 44
@export var can_jump: bool = true
@export var can_dodge: bool = true
@export var grabbable: bool = true
@export var launchable: bool = true
## The defence DEFEND uses (switchable on the stand-in in U2, Q12).
@export var defence: Defence = Defence.BLOCK
## The first move of the light string; the rest follow MoveDef.next_in_string.
@export var light: MoveDef = null
@export var heavy: MoveDef = null
## The heavy used as a string finisher (Q3 A).
@export var launcher: MoveDef = null
@export var air_light: MoveDef = null
@export var air_heavy: MoveDef = null
@export var grab_strike: MoveDef = null
@export var throw_forward: MoveDef = null
@export var throw_back: MoveDef = null
@export var throw_up: MoveDef = null
@export var throw_down: MoveDef = null
@export var super_move: MoveDef = null
@export var team_move: MoveDef = null
## Simplified combos (US-35): the moves one LIGHT press performs, in order (at most 4).
@export var auto_combo: Array[MoveDef] = []
