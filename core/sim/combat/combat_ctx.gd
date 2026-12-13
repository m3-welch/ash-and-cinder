class_name CombatCtx
extends RefCounted
## What every combat system needs for one tick: the world, the compiled moves, the config and
## the tick's result (for events). Also the small helpers shared by the systems.

## Half the 384 px view width, fixed point (the sim never reads the view layer).
const VIEW_HALF: int = 192 << 8

var world: WorldState
var moves: MoveTable
var cfg: SimConfig
var result: TickResult = null


func _init(p_world: WorldState, p_moves: MoveTable, p_cfg: SimConfig) -> void:
	world = p_world
	moves = p_moves
	cfg = p_cfg


func now() -> int:
	return world.tick


func emit(type: StringName, payload: Dictionary) -> void:
	if result != null:
		result.add(type, payload)


func kit(f: Fighter, field: int) -> int:
	return moves.get_kit(f.kit, field)


func move_field(f: Fighter, field: int) -> int:
	return moves.get_move(f.move_id, field)


## Enters [param state] (its tick counter restarts).
func enter(f: Fighter, state: int) -> void:
	f.state = state
	f.state_tick = 0


## Starts [param move_id] in [param state]: a new move instance with an empty hit registry.
func start_move(f: Fighter, move_id: int, state: int) -> void:
	enter(f, state)
	f.move_id = move_id
	f.move_tick = 0
	f.move_instance += 1
	f.move_hit = false
	f.reg_clear()
	if not FighterState.is_air(state):
		f.vx = 0
		f.vz = 0
	emit(CombatEvents.ATTACK_STARTED, {"fighter": f.id, "move": move_id})


func clear_move(f: Fighter) -> void:
	f.move_id = -1
	f.move_tick = 0
	f.combo_index = 0


## True when the fighter can be hit right now (no invulnerability of any kind).
func hurtbox_active(f: Fighter) -> bool:
	if f.invuln > 0 or f.untouchable:
		return false
	match f.state:
		FighterState.KNOCKDOWN, FighterState.GETUP:
			return false
		FighterState.DODGE:
			var from: int = cfg.dodge_startup
			if f.state_tick >= from and f.state_tick < from + cfg.dodge_invuln:
				return false
	if f.move_id >= 0 and moves.is_invulnerable_at(f.move_id, f.move_tick):
		return false
	return true


## True when the fighter's x is inside the camera's view.
func in_view(f: Fighter) -> bool:
	return f.x >= world.camera_x - VIEW_HALF and f.x <= world.camera_x + VIEW_HALF


## Final damage after friendly fire and the target's assist (BR-HIT-05, BR-ASST-01).
func final_damage(base: int, attacker_team: int, target: Fighter) -> int:
	if base <= 0:
		return 0
	var d: int = base
	if attacker_team == target.team:
		d = d >> 1
	if target.is_player() and target.slot >= 0 and target.slot < WorldState.SLOTS:
		var pct: int = world.assists[target.slot].damage_taken_pct
		d = Fx.floor_div(d * pct, 100)
	return maxi(d, 1)


func add_meter(f: Fighter, amount: int) -> void:
	var before: int = f.meter
	f.meter = Fx.clampi(f.meter + amount, 0, cfg.meter_max)
	if f.meter != before:
		emit(CombatEvents.METER_CHANGED, {"fighter": f.id, "old": before, "new": f.meter})
