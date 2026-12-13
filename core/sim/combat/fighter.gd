class_name Fighter
extends RefCounted
## One combatant (SIM-03): a player's stand-in, a training dummy, and later enemies and the
## boss. Data only; behaviour lives in the combat systems. Replaces U1's SimEntity.
##
## Every field is an integer (bools are written as 0 or 1) and goes through [method to_ints]
## and [method from_ints], so copies, snapshots, the state hash and replays all use one field
## order (PAT-DET-06). There is deliberately no armour durability (FR-CMB-06).

const KIND_PLAYER: int = 0
const KIND_DUMMY: int = 1
const TEAM_PLAYERS: int = 0
const TEAM_ENEMIES: int = 1
const BUTTONS: int = 8
## Hit registry entries: (target id, bit mask of hitbox rows already hit) pairs (BR-HIT-04).
const REG_CAP: int = 48
const NO_PRESS: int = -100000
## Values [method to_ints] writes.
const HEADER_SIZE: int = 54
const CANONICAL_SIZE: int = HEADER_SIZE + BUTTONS + 2 + REG_CAP * 2

var id: int = 0
var kind: int = KIND_PLAYER
var team: int = TEAM_PLAYERS
## Player slot 0 to 3, or -1.
var slot: int = -1
## Kit index in the MoveTable.
var kit: int = 0
var x: int = 0
var z: int = 0
var y: int = 0
var vx: int = 0
var vz: int = 0
var vy: int = 0
var facing: int = 1
var health: int = 0
var health_max: int = 0
var meter: int = 0
var state: int = FighterState.IDLE
var state_tick: int = 0
var move_id: int = -1
var move_tick: int = 0
var move_instance: int = 0
## The current move has hit something (dodge-cancel rule, BR-ACT-03).
var move_hit: bool = false
## Position in the light string (1 = first light), 0 when not in a string.
var combo_index: int = 0
## Simplified combos: next step of the auto-combo to perform, 0 when none (BR-ASST-03).
var auto_step: int = 0
var hitstop: int = 0
var stun: int = 0
var invuln: int = 0
var dodge_cooldown: int = 0
var landing_lag: int = 0
var juggle_hits: int = 0
## No hurtbox until landing, after the juggle cap (BR-JUG-03).
var untouchable: bool = false
var air_attack_used: bool = false
var held_by: int = -1
var holding: int = -1
var hold_tick: int = 0
var grab_strikes: int = 0
## Ticks left in the current grab strike, 0 when not striking.
var strike_timer: int = 0
## While THROWN: the thrower's id and the damage this body deals to those it touches.
var thrown_by: int = -1
var thrown_damage: int = 0
## Dodge or sidestep direction (-1, 0 or 1 on each axis).
var dodge_dx: int = 0
var dodge_dz: int = 0
var defence_mode: int = FighterKit.Defence.NONE
var can_jump: bool = true
var can_dodge: bool = true
var grabbable: bool = true
var launchable: bool = true
## Hurtbox size (Fx).
var hurt_w: int = 0
var hurt_h: int = 0
var dummy_mode: int = StageData.DummyMode.STAND
var last_hit_tick: int = 0
## Team attack initiator: the number of participants.
var team_size: int = 0
## Health reached 0; stands up refilled (BR-DUM-02, 03).
var ko: bool = false
## Input buffer (SIM-05): the latest directions and held buttons, the tick of each button's
## last press, and which presses are used up.
var in_dir_x: int = 0
var in_dir_z: int = 0
var in_held: int = 0
var press_tick := PackedInt64Array()
var consumed: int = 0
var reg_count: int = 0
var reg := PackedInt64Array()

## Set at the start of each tick when the fighter is in hit-stop. Not part of the state: it
## is worked out again every tick from [member hitstop].
var frozen: bool = false


func _init() -> void:
	press_tick.resize(BUTTONS)
	press_tick.fill(NO_PRESS)
	reg.resize(REG_CAP * 2)


func reset() -> void:
	from_ints(Fighter.new().to_ints(), 0)
	frozen = false


func copy_from(o: Fighter) -> void:
	from_ints(o.to_ints(), 0)
	frozen = o.frozen


func is_player() -> bool:
	return kind == KIND_PLAYER


func is_airborne() -> bool:
	return y > 0 or FighterState.is_air(state)


## True when this fighter's hit registry already holds [param row] of [param target_id].
func reg_has(target_id: int, row: int) -> bool:
	for i: int in range(reg_count):
		if reg[i * 2] == target_id:
			return (reg[i * 2 + 1] & (1 << row)) != 0
	return false


## Records [param row] of [param target_id]. A full registry ignores new targets.
func reg_add(target_id: int, row: int) -> void:
	for i: int in range(reg_count):
		if reg[i * 2] == target_id:
			reg[i * 2 + 1] |= 1 << row
			return
	if reg_count < REG_CAP:
		reg[reg_count * 2] = target_id
		reg[reg_count * 2 + 1] = 1 << row
		reg_count += 1


func reg_clear() -> void:
	reg_count = 0
	reg.fill(0)


## Every field, in a fixed order (hashing, snapshots, replays).
func to_ints() -> PackedInt64Array:
	var o := PackedInt64Array()
	(
		o
		. append_array(
			[
				id,
				kind,
				team,
				slot,
				kit,
				x,
				z,
				y,
				vx,
				vz,
				vy,
				facing,
				health,
				health_max,
				meter,
				state,
				state_tick,
				move_id,
				move_tick,
				move_instance,
				_b(move_hit),
				combo_index,
				auto_step,
				hitstop,
				stun,
				invuln,
				dodge_cooldown,
				landing_lag,
				juggle_hits,
				_b(untouchable),
				_b(air_attack_used),
				held_by,
				holding,
				hold_tick,
				grab_strikes,
				strike_timer,
				thrown_by,
				thrown_damage,
				dodge_dx,
				dodge_dz,
				defence_mode,
				_b(can_jump),
				_b(can_dodge),
				_b(grabbable),
				_b(launchable),
				hurt_w,
				hurt_h,
				dummy_mode,
				last_hit_tick,
				team_size,
				_b(ko),
				in_dir_x,
			]
		)
	)
	o.append(in_dir_z)
	o.append(in_held)
	assert(o.size() == HEADER_SIZE, "Fighter.to_ints header size changed")
	o.append_array(press_tick)
	o.append(consumed)
	o.append(reg_count)
	o.append_array(reg)
	return o


## Reads the values [method to_ints] wrote, starting at [param at].
func from_ints(v: PackedInt64Array, at: int) -> void:
	var i: int = at
	id = v[i]
	kind = v[i + 1]
	team = v[i + 2]
	slot = v[i + 3]
	kit = v[i + 4]
	x = v[i + 5]
	z = v[i + 6]
	y = v[i + 7]
	vx = v[i + 8]
	vz = v[i + 9]
	vy = v[i + 10]
	facing = v[i + 11]
	health = v[i + 12]
	health_max = v[i + 13]
	meter = v[i + 14]
	state = v[i + 15]
	state_tick = v[i + 16]
	move_id = v[i + 17]
	move_tick = v[i + 18]
	move_instance = v[i + 19]
	move_hit = v[i + 20] != 0
	combo_index = v[i + 21]
	auto_step = v[i + 22]
	hitstop = v[i + 23]
	stun = v[i + 24]
	invuln = v[i + 25]
	dodge_cooldown = v[i + 26]
	landing_lag = v[i + 27]
	juggle_hits = v[i + 28]
	untouchable = v[i + 29] != 0
	air_attack_used = v[i + 30] != 0
	held_by = v[i + 31]
	holding = v[i + 32]
	hold_tick = v[i + 33]
	grab_strikes = v[i + 34]
	strike_timer = v[i + 35]
	thrown_by = v[i + 36]
	thrown_damage = v[i + 37]
	dodge_dx = v[i + 38]
	dodge_dz = v[i + 39]
	defence_mode = v[i + 40]
	can_jump = v[i + 41] != 0
	can_dodge = v[i + 42] != 0
	grabbable = v[i + 43] != 0
	launchable = v[i + 44] != 0
	hurt_w = v[i + 45]
	hurt_h = v[i + 46]
	dummy_mode = v[i + 47]
	last_hit_tick = v[i + 48]
	team_size = v[i + 49]
	ko = v[i + 50] != 0
	in_dir_x = v[i + 51]
	in_dir_z = v[i + 52]
	in_held = v[i + 53]
	i += HEADER_SIZE
	for b: int in range(BUTTONS):
		press_tick[b] = v[i + b]
	i += BUTTONS
	consumed = v[i]
	reg_count = v[i + 1]
	i += 2
	for r: int in range(REG_CAP * 2):
		reg[r] = v[i + r]


static func _b(flag: bool) -> int:
	return 1 if flag else 0
