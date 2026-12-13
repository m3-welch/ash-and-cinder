class_name FighterState
extends RefCounted
## The fighter states of the action state machine (domain-entities §2, SIM-04).

const IDLE: int = 0
const WALK: int = 1
const JUMP: int = 2
const ATTACK: int = 3
const AIR_ATTACK: int = 4
const GRAB_WHIFF: int = 5
const GRABBING: int = 6
const HELD: int = 7
const THROWN: int = 8
const BLOCK: int = 9
const BLOCKSTUN: int = 10
const PARRY: int = 11
const PARRY_RECOVERY: int = 12
const STAGGER: int = 13
const DODGE: int = 14
const SIDESTEP: int = 15
const HITSTUN: int = 16
const LAUNCHED: int = 17
const KNOCKDOWN: int = 18
const GETUP: int = 19
const SUPER: int = 20
const TEAM_ATTACK: int = 21
const COUNT: int = 22

const NAMES: Array[String] = [
	"idle",
	"walk",
	"jump",
	"attack",
	"air_attack",
	"grab_whiff",
	"grabbing",
	"held",
	"thrown",
	"block",
	"blockstun",
	"parry",
	"parry_recovery",
	"stagger",
	"dodge",
	"sidestep",
	"hitstun",
	"launched",
	"knockdown",
	"getup",
	"super",
	"team_attack",
]


static func is_air(state: int) -> bool:
	return state == JUMP or state == AIR_ATTACK or state == LAUNCHED or state == THROWN


## States a fighter can act from (start a move, walk, jump, dodge or defend).
static func is_free(state: int) -> bool:
	return state == IDLE or state == WALK


static func name_of(state: int) -> String:
	if state >= 0 and state < COUNT:
		return NAMES[state]
	return "unknown"
