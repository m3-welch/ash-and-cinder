class_name GameSimulation
extends RefCounted
## The deterministic game simulation (SIM-01).
##
## Pure: no nodes, clock, engine randomness or file access (BR-DET-01). Advanced only by
## tick(), one call per 60 Hz step. Same seed and same inputs give the same state (BR-DET-04).
##
## U2 content: a stand-in fighter for each player slot that has sent input, training dummies
## from the stage, and the combat systems run in the order of business logic model §1.

const EV_PLAYER_SPAWNED: StringName = CombatEvents.PLAYER_SPAWNED
const EV_POOL_FULL: StringName = CombatEvents.POOL_FULL
const MAX_SLOTS: int = 4

# Debug commands (playtest builds and tests; recorded in replays, PAT-DET-08).
const CMD_CYCLE_DEFENCE: int = 1
const CMD_CYCLE_DUMMY_MODE: int = 2
const CMD_CYCLE_DUMMY_COUNT: int = 3
const MAX_DEBUG_DUMMIES: int = 4

## Debug commands are refused unless this is set (playtest builds, tests and replays).
var debug_enabled: bool = false
## Debug commands applied in the last tick, as (command, argument) pairs.
var last_debug := PackedInt64Array()

var _config: SimConfig
var _stage: StageData
var _defs: GameDefs
var _world: WorldState
var _moves: MoveTable
var _ctx: CombatCtx
var _search: HitSearch = HitSearch.new()
var _queued_debug := PackedInt64Array()
var _player_kit: int = 0
var _dummy_kit: int = 0


func _init(config: SimConfig, stage: StageData, defs: GameDefs, seed_value: int) -> void:
	_config = config
	_stage = stage
	_defs = defs
	var findings := PackedStringArray()
	_moves = MoveCompiler.compile(defs.all_kits(), findings)
	for problem: String in findings:
		push_error("Move data: %s" % problem)
	_player_kit = maxi(0, _moves.kit_index(defs.player_kit.id))
	_dummy_kit = maxi(0, _moves.kit_index(defs.dummy_kit.id))
	_world = WorldState.new(config.max_entities)
	_world.rng.reseed(seed_value)
	_world.min_x = Fx.from_px(stage.floor_min_x)
	_world.max_x = Fx.from_px(stage.floor_max_x)
	_world.min_z = Fx.from_px(stage.floor_min_z)
	_world.max_z = Fx.from_px(stage.floor_max_z)
	CameraRig.setup(_world, Fx.from_px(stage.width))
	_ctx = CombatCtx.new(_world, _moves, _config)
	for i: int in range(stage.dummy_count):
		_spawn_dummy(i, stage.dummy_mode)


## Advances one tick. [param inputs] maps slot index (0 to 3) to InputFrame; slots without
## an entry are idle this tick. A slot's fighter appears the first tick it sends input.
func tick(inputs: Dictionary) -> TickResult:
	_world.tick += 1
	var result := TickResult.new()
	result.tick = _world.tick
	_ctx.world = _world
	_ctx.result = result
	_apply_debug()
	# 1. Buffer input (players from their slots, dummies from their brains).
	for slot: int in range(MAX_SLOTS):
		var f: Fighter = _world.player(slot)
		if inputs.has(slot):
			if f == null:
				f = _spawn_player(slot, result)
				if f == null:
					continue
			var frame: InputFrame = inputs[slot]
			InputBuffer.push(f, frame, _world.tick)
		elif f != null:
			InputBuffer.push_empty(f)
	for i: int in range(_world.fighter_count):
		var d: Fighter = _world.fighters[i]
		if d.kind == Fighter.KIND_DUMMY:
			DummyBrain.think(_ctx, d)
	# 2. Timers; fighters in hit-stop are frozen this tick.
	for i: int in range(_world.fighter_count):
		var f: Fighter = _world.fighters[i]
		f.frozen = f.hitstop > 0
		if f.frozen:
			f.hitstop -= 1
			continue
		if f.stun > 0:
			f.stun -= 1
		if f.invuln > 0:
			f.invuln -= 1
		if f.dodge_cooldown > 0:
			f.dodge_cooldown -= 1
		if f.landing_lag > 0:
			f.landing_lag -= 1
	# 3. Decide (states, moves, cancels, grabs, supers).
	for i: int in range(_world.fighter_count):
		var f: Fighter = _world.fighters[i]
		if not f.frozen:
			ActionStateMachine.step(_ctx, f)
	# 4. Move, then keep held fighters with their holders.
	for i: int in range(_world.fighter_count):
		var f: Fighter = _world.fighters[i]
		if not f.frozen:
			Movement.step(_ctx, f)
	GrabSystem.place_all(_ctx)
	# 5 to 7. Hits, with meter gains as they land.
	CombatResolver.resolve(_ctx, _search)
	# 8. Camera; dummies refill.
	CameraRig.update(_ctx)
	for i: int in range(_world.fighter_count):
		var d: Fighter = _world.fighters[i]
		if d.kind == Fighter.KIND_DUMMY:
			DummyBrain.refill(_ctx, d)
	_ctx.result = null
	return result


func get_state() -> WorldState:
	return _world


func get_moves() -> MoveTable:
	return _moves


func get_config() -> SimConfig:
	return _config


func snapshot() -> Snapshot:
	return Snapshot.new(_world.duplicate_deep())


func restore(snap: Snapshot) -> void:
	_world = snap.state.duplicate_deep()
	_ctx.world = _world


func state_hash() -> int:
	return StateHasher.hash_state(_world)


## Applies from the next tick (BR-SET-04). [param hitstop_pct] is the hit-stop setting.
func set_rules(friendly_fire: bool, hitstop_pct: int = 100) -> void:
	_world.friendly_fire = friendly_fire
	_world.hitstop_pct = clampi(hitstop_pct, 0, 100)


func set_player_assists(player_id: int, assists: PlayerAssists) -> void:
	if player_id >= 0 and player_id < MAX_SLOTS:
		_world.assists[player_id] = assists.copy()


## Queues a debug command for the next tick. Refused unless [member debug_enabled].
func queue_debug(command: int, argument: int = 0) -> bool:
	if not debug_enabled:
		return false
	_queued_debug.append(command)
	_queued_debug.append(argument)
	return true


func _apply_debug() -> void:
	last_debug = _queued_debug
	_queued_debug = PackedInt64Array()
	for i: int in range(0, last_debug.size(), 2):
		var command: int = last_debug[i]
		var argument: int = last_debug[i + 1]
		match command:
			CMD_CYCLE_DEFENCE:
				var f: Fighter = _world.player(argument)
				if f != null:
					f.defence_mode = _next_defence(f.defence_mode)
			CMD_CYCLE_DUMMY_MODE:
				for n: int in range(_world.fighter_count):
					var d: Fighter = _world.fighters[n]
					if d.kind == Fighter.KIND_DUMMY:
						DummyBrain.set_mode(d, (d.dummy_mode + 1) % 3)
			CMD_CYCLE_DUMMY_COUNT:
				if _world.dummy_count() >= MAX_DEBUG_DUMMIES:
					while _world.dummy_count() > 0:
						_remove_newest_dummy()
				else:
					var mode: int = _stage.dummy_mode
					for n: int in range(_world.fighter_count):
						var d: Fighter = _world.fighters[n]
						if d.kind == Fighter.KIND_DUMMY:
							mode = d.dummy_mode
					_spawn_dummy(_world.dummy_count(), mode)
		_ctx.emit(CombatEvents.DEBUG_APPLIED, {"command": command, "argument": argument})


static func _next_defence(mode: int) -> int:
	match mode:
		FighterKit.Defence.BLOCK:
			return FighterKit.Defence.PARRY
		FighterKit.Defence.PARRY:
			return FighterKit.Defence.SUPER_ARMOUR
		_:
			return FighterKit.Defence.BLOCK


func _setup_from_kit(f: Fighter, kit_id: int) -> void:
	f.kit = kit_id
	f.health_max = _moves.get_kit(kit_id, MoveTable.KIT_HEALTH)
	f.health = f.health_max
	f.hurt_w = _moves.get_kit(kit_id, MoveTable.KIT_HURT_W)
	f.hurt_h = _moves.get_kit(kit_id, MoveTable.KIT_HURT_H)
	f.can_jump = _moves.get_kit(kit_id, MoveTable.KIT_CAN_JUMP) != 0
	f.can_dodge = _moves.get_kit(kit_id, MoveTable.KIT_CAN_DODGE) != 0
	f.grabbable = _moves.get_kit(kit_id, MoveTable.KIT_GRABBABLE) != 0
	f.launchable = _moves.get_kit(kit_id, MoveTable.KIT_LAUNCHABLE) != 0
	f.defence_mode = _moves.get_kit(kit_id, MoveTable.KIT_DEFENCE)


func _spawn_player(slot: int, result: TickResult) -> Fighter:
	var f: Fighter = _world.spawn(Fighter.KIND_PLAYER, slot)
	if f == null:
		result.add(EV_POOL_FULL, {"slot": slot})
		return null
	_setup_from_kit(f, _player_kit)
	f.team = Fighter.TEAM_PLAYERS
	f.facing = 1
	var p: Vector2i = _stage.spawn_points[slot % _stage.spawn_points.size()]
	f.x = Fx.clampi(Fx.from_px(p.x), _world.min_x, _world.max_x)
	f.z = Fx.clampi(Fx.from_px(p.y), _world.min_z, _world.max_z)
	result.add(EV_PLAYER_SPAWNED, {"slot": slot, "id": f.id})
	return f


func _spawn_dummy(index: int, mode: int) -> void:
	var d: Fighter = _world.spawn(Fighter.KIND_DUMMY, -1)
	if d == null:
		return
	_setup_from_kit(d, _dummy_kit)
	d.team = Fighter.TEAM_ENEMIES
	d.facing = -1
	DummyBrain.set_mode(d, mode)
	if index < _stage.dummy_points.size():
		var p: Vector2i = _stage.dummy_points[index]
		d.x = Fx.clampi(Fx.from_px(p.x), _world.min_x, _world.max_x)
		d.z = Fx.clampi(Fx.from_px(p.y), _world.min_z, _world.max_z)
	else:
		d.x = _world.rng.range_i(_world.min_x, _world.max_x)
		d.z = _world.rng.range_i(_world.min_z, _world.max_z)


func _remove_newest_dummy() -> void:
	for i: int in range(_world.fighter_count - 1, -1, -1):
		var d: Fighter = _world.fighters[i]
		if d.kind == Fighter.KIND_DUMMY:
			_world.remove(d.id)
			return
