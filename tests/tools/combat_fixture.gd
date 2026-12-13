class_name CombatFixture
extends RefCounted
## A small fight for combat tests: players on slots 0 to N-1 (spawned on the first tick),
## optional dummies, helpers to place fighters and press buttons with correct edges, and every
## event collected.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")

var sim: GameSimulation
var events: Array[SimEvent] = []
var player_count: int = 0
var _held: Array[int] = [0, 0, 0, 0]
var _prev: Array[int] = [0, 0, 0, 0]
var _dir: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]


## [param players] stand-ins and [param dummies] dummies in [param mode]. Players start
## spaced on the left at depth 160, dummies 24 px in front of player 1 and then further right.
## [param stage_width] in pixels; the floor spans it, 16 px in from each side.
static func make(
	players: int,
	dummies: int = 0,
	mode: int = StageData.DummyMode.STAND,
	seed_value: int = 1,
	stage_width: int = 384
) -> CombatFixture:
	var stage := StageData.new()
	stage.width = stage_width
	stage.floor_max_x = stage_width - 16
	stage.dummy_count = dummies
	stage.dummy_mode = mode
	var points: Array[Vector2i] = []
	for i: int in range(dummies):
		points.append(Vector2i(124 + i * 40, 160))
	stage.dummy_points = points
	stage.spawn_points = [
		Vector2i(100, 160), Vector2i(60, 160), Vector2i(40, 140), Vector2i(40, 180)
	]
	var fx := CombatFixture.new()
	fx.sim = GameSimulation.new(SIM_CONFIG, stage, GameDefs.new(), seed_value)
	fx.sim.debug_enabled = true
	fx.player_count = players
	if players > 0:
		fx.tick()
	return fx


func world() -> WorldState:
	return sim.get_state()


func cfg() -> SimConfig:
	return SIM_CONFIG


func moves() -> MoveTable:
	return sim.get_moves()


func p(slot: int) -> Fighter:
	return world().player(slot)


## The [param i]-th dummy, in id order.
func d(i: int) -> Fighter:
	var n: int = 0
	var w: WorldState = world()
	for k: int in range(w.fighter_count):
		var f: Fighter = w.fighters[k]
		if f.kind == Fighter.KIND_DUMMY:
			if n == i:
				return f
			n += 1
	return null


static func place(f: Fighter, x_px: int, z_px: int, facing: int = 1) -> void:
	f.x = Fx.from_px(x_px)
	f.z = Fx.from_px(z_px)
	f.facing = facing


## Sets what slot [param slot] holds from the next tick on.
func hold(slot: int, buttons: int, dx: int = 0, dz: int = 0) -> void:
	_held[slot] = buttons
	_dir[slot] = Vector2i(dx, dz)


func release_all() -> void:
	for s: int in range(4):
		_held[s] = 0
		_dir[s] = Vector2i.ZERO


## One tick with the current holds; press edges follow from the previous tick.
func tick() -> TickResult:
	var inputs: Dictionary = {}
	for slot: int in range(player_count):
		var h: int = _held[slot]
		var before: int = _prev[slot]
		inputs[slot] = InputFrame.make(_dir[slot].x, _dir[slot].y, h, h & ~before, before & ~h)
		_prev[slot] = h
	var r: TickResult = sim.tick(inputs)
	events.append_array(r.events)
	return r



func run(ticks: int) -> void:
	for i: int in range(ticks):
		tick()


## Presses [param buttons] for one tick, then releases them (directions stay). If any of them
## was held on the last tick, a tick with them released comes first, so the press is new.
func tap(slot: int, buttons: int, dx: int = 0, dz: int = 0) -> void:
	if (_prev[slot] & buttons) != 0:
		hold(slot, 0, dx, dz)
		tick()
	hold(slot, buttons, dx, dz)
	tick()
	hold(slot, 0, dx, dz)


func count(type: StringName) -> int:
	var n: int = 0
	for e: SimEvent in events:
		if e.type == type:
			n += 1
	return n


func last(type: StringName) -> SimEvent:
	for i: int in range(events.size() - 1, -1, -1):
		if events[i].type == type:
			return events[i]
	return null


func clear_events() -> void:
	events.clear()


## Runs until [param f] is IDLE again (or [param limit] ticks), with nothing held.
func settle(f: Fighter, limit: int = 300) -> int:
	release_all()
	for i: int in range(limit):
		if f.state == FighterState.IDLE and f.hitstop == 0:
			return i
		tick()
	return limit
