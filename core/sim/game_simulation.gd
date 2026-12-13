class_name GameSimulation
extends RefCounted
## The deterministic game simulation (SIM-01, U1 scope).
##
## Pure: no nodes, clock, engine randomness or file access (BR-DET-01). Advanced only by
## tick(), one call per 60 Hz step. Same seed and same inputs give the same state (BR-DET-04).
##
## U1 content: one test box per player slot that has sent input, moving in x and depth inside
## the floor; optional stand-in "drifters" for the stress scene.

const EV_PLAYER_SPAWNED: StringName = &"player_spawned"
const EV_HIT_BOUNDS: StringName = &"hit_bounds"
const EV_POOL_FULL: StringName = &"pool_full"
const MAX_SLOTS: int = 4

var _config: SimConfig
var _stage: StageData
var _defs: GameDefs
var _world: WorldState


func _init(config: SimConfig, stage: StageData, defs: GameDefs, seed_value: int) -> void:
	_config = config
	_stage = stage
	_defs = defs
	_world = WorldState.new(config.max_entities)
	_world.rng.reseed(seed_value)
	_world.min_x = Fx.from_px(stage.floor_min_x)
	_world.max_x = Fx.from_px(stage.floor_max_x)
	_world.min_z = Fx.from_px(stage.floor_min_z)
	_world.max_z = Fx.from_px(stage.floor_max_z)
	for i: int in range(stage.stress_entities):
		_spawn_drifter()


## Advances one tick. [param inputs] maps slot index (0 to 3) to InputFrame; slots without
## an entry are idle this tick. A slot's box appears the first tick it sends input.
func tick(inputs: Dictionary) -> TickResult:
	_world.tick += 1
	var result := TickResult.new()
	result.tick = _world.tick
	for slot: int in range(MAX_SLOTS):
		if not inputs.has(slot):
			var idle: SimEntity = _world.player_box(slot)
			if idle != null:
				idle.vx = 0
				idle.vz = 0
			continue
		var frame: InputFrame = inputs[slot]
		var box: SimEntity = _world.player_box(slot)
		if box == null:
			box = _spawn_player(slot, result)
			if box == null:
				continue
		box.vx = Fx.clampi(frame.dir_x, -1, 1) * _config.box_speed
		box.vz = Fx.clampi(frame.dir_z, -1, 1) * _config.box_speed
	if _config.drifter_turn_ticks > 0 and _world.tick % _config.drifter_turn_ticks == 0:
		_turn_drifters()
	for i: int in range(_world.entity_count):
		_move(_world.entities[i], result)
	return result


func get_state() -> WorldState:
	return _world


func snapshot() -> Snapshot:
	return Snapshot.new(_world.duplicate_deep())


func restore(snap: Snapshot) -> void:
	_world = snap.state.duplicate_deep()


func state_hash() -> int:
	return StateHasher.hash_state(_world)


## Applies from the next tick (BR-SET-04).
func set_rules(friendly_fire: bool) -> void:
	_world.friendly_fire = friendly_fire


func set_player_assists(player_id: int, assists: PlayerAssists) -> void:
	if player_id >= 0 and player_id < MAX_SLOTS:
		_world.assists[player_id] = assists.copy()


func _spawn_player(slot: int, result: TickResult) -> SimEntity:
	var e: SimEntity = _world.spawn(SimEntity.KIND_PLAYER_BOX, slot)
	if e == null:
		result.add(EV_POOL_FULL, {"slot": slot})
		return null
	var p: Vector2i = _stage.spawn_points[slot % _stage.spawn_points.size()]
	e.x = Fx.clampi(Fx.from_px(p.x), _world.min_x, _world.max_x)
	e.z = Fx.clampi(Fx.from_px(p.y), _world.min_z, _world.max_z)
	result.add(EV_PLAYER_SPAWNED, {"slot": slot, "id": e.id})
	return e


func _spawn_drifter() -> void:
	var e: SimEntity = _world.spawn(SimEntity.KIND_DRIFTER, -1)
	if e == null:
		return
	e.x = _world.rng.range_i(_world.min_x, _world.max_x)
	e.z = _world.rng.range_i(_world.min_z, _world.max_z)
	_pick_drifter_velocity(e)


func _turn_drifters() -> void:
	for i: int in range(_world.entity_count):
		var e: SimEntity = _world.entities[i]
		if e.kind == SimEntity.KIND_DRIFTER:
			_pick_drifter_velocity(e)


func _pick_drifter_velocity(e: SimEntity) -> void:
	e.vx = _world.rng.range_i(-1, 1) * _config.drifter_speed
	e.vz = _world.rng.range_i(-1, 1) * _config.drifter_speed


func _move(e: SimEntity, result: TickResult) -> void:
	var nx: int = e.x + e.vx
	var nz: int = e.z + e.vz
	var cx: int = Fx.clampi(nx, _world.min_x, _world.max_x)
	var cz: int = Fx.clampi(nz, _world.min_z, _world.max_z)
	if (cx != nx or cz != nz) and e.kind == SimEntity.KIND_PLAYER_BOX:
		result.add(EV_HIT_BOUNDS, {"slot": e.slot})
	if e.kind == SimEntity.KIND_DRIFTER:
		if cx != nx:
			e.vx = -e.vx
		if cz != nz:
			e.vz = -e.vz
	e.x = cx
	e.z = cz
