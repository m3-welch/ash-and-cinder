extends SceneTree
## Authors tests/golden/u2_combat.inputs.json (PAT-DET-05). A small director watches the fight
## and decides each tick's input (walk up to a dummy, attack, juggle while the target is in
## reach, parry when the dummy strikes), then saves the inputs it chose as a fixed, readable
## script. The JSON is the golden's source of truth; run this only when the move data changes
## so much that the old script no longer covers the checklist (see COVERAGE in
## tests/core/sim/test_golden_replay.gd), then run tools/update_golden.sh.
## Usage: godot --headless -s res://tools/author_combat_script.gd

const OUT: String = "res://tests/golden/u2_combat.inputs.json"
const STAGE: String = "res://data/stages/test_floor.tres"
const SEED: int = 20261214
const MAX_TICKS: int = 12000
const L: int = InputFrame.BTN_LIGHT
const H: int = InputFrame.BTN_HEAVY

var sim: GameSimulation
var ctx: CombatCtx
## Per tick: [dx0, dz0, held0, dx1, dz1, held1]
var log_rows: Array[PackedInt32Array] = []
var debug_log: Array = []
var notes: Array = []
var last_events: Array[SimEvent] = []
var capped: bool = false
var parried: bool = false
var _frame := PackedInt32Array([0, 0, 0, 0, 0, 0])


func _initialize() -> void:
	var config: SimConfig = load(ReplayRecorder.SIM_CONFIG_PATH)
	var stage: StageData = load(STAGE)
	sim = GameSimulation.new(config, stage, GameDefs.new(), SEED)
	sim.debug_enabled = true
	ctx = CombatCtx.new(sim.get_state(), sim.get_moves(), config)
	var program: Callable = _seq(_program())
	var t: int = 0
	while t < MAX_TICKS:
		_frame = PackedInt32Array([0, 0, 0, 0, 0, 0])
		var done: bool = program.call()
		var inputs: Dictionary = {}
		for s: int in range(2):
			var held: int = _frame[s * 3 + 2]
			var before: int = log_rows[t - 1][s * 3 + 2] if t > 0 else 0
			inputs[s] = InputFrame.make(
				_frame[s * 3], _frame[s * 3 + 1], held, held & ~before, before & ~held
			)
		log_rows.append(_frame)
		var r: TickResult = sim.tick(inputs)
		last_events = r.events
		for e: SimEvent in r.events:
			if e.type == CombatEvents.HIT_PARRIED:
				parried = true
		t += 1
		# Ends on a whole second so the last recorded hash is the final one (one every 60 ticks).
		if done and t % 60 == 0:
			break
	_save(t)
	quit(0)


func _program() -> Array[Callable]:
	var lights_on_d0: Callable = _light_string.bind(0, 0)
	var lights_p2: Callable = _light_string.bind(1, 1)
	var p: Array[Callable] = []
	p.append(_note("P1: light string on dummy 1"))
	p.append_array(_light_string(0, 0))
	p.append(_note("P1: heavy"))
	p.append_array([_approach(0, 0, 24), _press(0, H), _wait_free(0)])
	p.append(_note("P1: jump-in air light and air heavy"))
	for b: int in [L, H]:
		p.append_array(
			[_wait_dummy(0), _approach(0, 0, 40), _press(0, InputFrame.BTN_JUMP, 1), _wait(4)]
		)
		p.append_array([_press(0, b), _wait_free(0)])
	p.append(_note("P1: grab and three grab strikes"))
	p.append_array([_wait_dummy(0), _approach(0, 0, 24), _press(0, L | H), _wait(2)])
	for i: int in range(3):
		p.append_array([_press(0, L), _wait(18)])
	p.append(_wait_free(0))
	p.append(_note("P1: forward, back, up and down throws"))
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		p.append_array([_wait_dummy(0), _approach(0, 0, 24), _press(0, L | H), _wait(2)])
		p.append_array([_press(0, H, dir.x, dir.y), _wait_free(0)])
	p.append(_note("P2 parries an attacking dummy"))
	(
		p
		. append_array(
			[
				_debug(GameSimulation.CMD_CYCLE_DEFENCE, 1),
				_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE, 0),
				_wait(1),
				_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE, 0),
				_approach(1, 1, 24),
				_parry(1, 1),
				_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE, 0),
				_wait(1),
				_debug(GameSimulation.CMD_CYCLE_DEFENCE, 1),
				_wait(1),
				_debug(GameSimulation.CMD_CYCLE_DEFENCE, 1),
				_wait_free(0),
				_wait_free(1),
			]
		)
	)
	p.append(_note("P1 launches, then both players juggle with lights until the cap"))
	p.append(_loop_until(func() -> bool: return capped, _juggle_attempt))
	p.append(_note("P1 builds a segment of meter, then supers"))
	p.append(_loop_until(func() -> bool: return _p(0).meter >= 1000, lights_on_d0))
	p.append_array([_wait_dummy(0), _approach(0, 0, 24), _press(0, InputFrame.BTN_SUPER)])
	p.append(_wait_free(0))
	p.append(_note("Both players build two segments, then a team attack"))
	p.append(_loop_until(func() -> bool: return _p(0).meter >= 2000, lights_on_d0))
	p.append(_loop_until(func() -> bool: return _p(1).meter >= 2000, lights_p2))
	p.append_array([_wait_free(0), _wait_free(1), _press(0, InputFrame.BTN_TEAM)])
	p.append_array([_wait_free(0), _wait_free(1), _wait(60)])
	return p


func _juggle_attempt() -> Array[Callable]:
	return [
		_wait_dummy(0),
		_approach(1, 0, 24, -1),
		_approach(0, 0, 24, 1),
		_press(0, L),
		_wait(7),
		_press(0, H),
		_juggle(),
		_wait_free(0),
		_wait_free(1),
	]


func _light_string(slot: int, d: int) -> Array[Callable]:
	return [
		_wait_dummy(d),
		_approach(slot, d, 24),
		_press(slot, L),
		_wait(7),
		_press(slot, L),
		_wait(8),
		_press(slot, L),
		_wait_free(slot),
	]


func _p(slot: int) -> Fighter:
	return sim.get_state().player(slot)


func _dummy(i: int) -> Fighter:
	var n: int = 0
	var w: WorldState = sim.get_state()
	for k: int in range(w.fighter_count):
		if w.fighters[k].kind == Fighter.KIND_DUMMY:
			if n == i:
				return w.fighters[k]
			n += 1
	return null


static func _ready_to_act(f: Fighter) -> bool:
	return FighterState.is_free(f.state) and f.hitstop == 0 and f.landing_lag == 0


static func _dummy_ready(t: Fighter) -> bool:
	return t.state == FighterState.IDLE and t.invuln == 0 and t.hitstop == 0 and not t.ko


func _put(slot: int, dx: int, dz: int, held: int) -> void:
	_frame[slot * 3] = dx
	_frame[slot * 3 + 1] = dz
	_frame[slot * 3 + 2] = held


func _seq(phases: Array[Callable]) -> Callable:
	var st: Dictionary = {"i": 0}
	return func() -> bool:
		while st["i"] < phases.size():
			var phase: Callable = phases[st["i"]]
			if phase.call():
				st["i"] += 1
			return false
		return true


func _loop_until(cond: Callable, make: Callable) -> Callable:
	var st: Dictionary = {"run": null, "tries": 0}
	return func() -> bool:
		if st["run"] == null:
			if cond.call() or st["tries"] >= 20:
				return true
			var phases: Array[Callable] = make.call()
			st["run"] = _seq(phases)
			st["tries"] += 1
		var run: Callable = st["run"]
		if run.call():
			st["run"] = null
		return false


func _note(text: String) -> Callable:
	return func() -> bool:
		notes.append({"at": log_rows.size(), "text": text})
		return true


func _press(slot: int, buttons: int, dx: int = 0, dz: int = 0) -> Callable:
	return func() -> bool:
		_put(slot, dx, dz, buttons)
		return true


func _wait(n: int) -> Callable:
	var st: Dictionary = {"left": n}
	return func() -> bool:
		st["left"] -= 1
		return st["left"] < 0


func _wait_free(slot: int) -> Callable:
	return func() -> bool: return _ready_to_act(_p(slot))


func _wait_dummy(d: int) -> Callable:
	return func() -> bool: return _dummy_ready(_dummy(d))


func _debug(command: int, argument: int) -> Callable:
	return func() -> bool:
		sim.queue_debug(command, argument)
		debug_log.append({"at": log_rows.size(), "command": command, "argument": argument})
		return true


## Walks to [param gap] px from the dummy on the side facing the room's middle, finishing
## with a step towards it so the player faces it.
func _approach(slot: int, d: int, gap: int, side_wanted: int = 0) -> Callable:
	var st: Dictionary = {"stage": 0}
	return func() -> bool:
		var f: Fighter = _p(slot)
		var t: Fighter = _dummy(d)
		if not _ready_to_act(f):
			return false
		var side: int = side_wanted
		if side == 0:
			side = 1 if Fx.to_px_floor(t.x) > 120 else -1
		var want_x: int = t.x - side * Fx.from_px(gap)
		var dz: int = 0
		if absi(t.z - f.z) > Fx.ONE >> 1:
			dz = Fx.signi(t.z - f.z)
		if st["stage"] == 0:
			var target: int = want_x - side * Fx.from_px(6)
			var dx: int = 0
			if absi(target - f.x) > Fx.ONE:
				dx = Fx.signi(target - f.x)
			if dx == 0 and dz == 0:
				st["stage"] = 1
			_put(slot, dx, dz, 0)
			return false
		if (want_x - f.x) * side > Fx.ONE:
			_put(slot, side, dz, 0)
			return false
		if f.facing != side:
			st["stage"] = 0
			return false
		return true


## Both players juggle dummy 1 from either side: each presses LIGHT every other tick while
## the target is in reach in front of them (the buffer chains the light string).
func _juggle() -> Callable:
	var st: Dictionary = {"pressed": [false, false]}
	return func() -> bool:
		var t: Fighter = _dummy(0)
		if t.juggle_hits >= sim.get_config().juggle_cap or t.untouchable:
			capped = true
		if t.state != FighterState.LAUNCHED:
			return t.state == FighterState.KNOCKDOWN or t.state == FighterState.IDLE
		var pressed: Array = st["pressed"]
		for slot: int in range(2):
			var f: Fighter = _p(slot)
			if f.hitstop > 0:
				continue
			var dist: int = (t.x - f.x) * f.facing
			var near: bool = dist >= 0 and dist <= Fx.from_px(30)
			if near and Fx.to_px_floor(t.y) < 30 and not capped and not pressed[slot]:
				_put(slot, 0, 0, L)
				pressed[slot] = true
				continue
			pressed[slot] = false
			if _ready_to_act(f) and dist > Fx.from_px(24):
				_put(slot, Fx.signi(t.x - f.x), 0, 0)
		return false


## Waits for the dummy's strike and presses DEFEND 10 ticks into its 14-tick start-up.
func _parry(slot: int, d: int) -> Callable:
	var st: Dictionary = {"press_at": -1, "t": 0}
	return func() -> bool:
		st["t"] += 1
		if parried:
			return true
		var t: Fighter = _dummy(d)
		if t.state == FighterState.ATTACK and t.move_tick == 0 and st["press_at"] < 0:
			st["press_at"] = st["t"] + 10
		if st["t"] == st["press_at"]:
			_put(slot, 0, 0, InputFrame.BTN_DEFEND)
			st["press_at"] = -1
		return false


func _save(ticks: int) -> void:
	var steps: Array = []
	for s: int in range(2):
		var start: int = 0
		while start < ticks:
			var row: PackedInt32Array = log_rows[start]
			var end: int = start + 1
			while end < ticks and _same(log_rows[end], row, s):
				end += 1
			var dx: int = row[s * 3]
			var dz: int = row[s * 3 + 1]
			var held: int = row[s * 3 + 2]
			if dx != 0 or dz != 0 or held != 0:
				var step: Dictionary = {"at": start, "slot": s, "for": end - start, "dir": [dx, dz]}
				var names: Array = []
				for n: String in GoldenScript.BUTTONS:
					var bit: int = GoldenScript.BUTTONS[n]
					if held & bit:
						names.append(n)
				if not names.is_empty():
					step["hold"] = names
				steps.append(step)
			start = end
	steps.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return a["at"] < b["at"] or (a["at"] == b["at"] and a["slot"] < b["slot"])
	)
	var debug: Array = []
	var names_by_cmd: Dictionary = {}
	for n: String in GoldenScript.COMMANDS:
		names_by_cmd[GoldenScript.COMMANDS[n]] = n
	for e: Dictionary in debug_log:
		debug.append(
			{"at": e["at"], "command": names_by_cmd[e["command"]], "argument": e["argument"]}
		)
	var script: Dictionary = {
		"about": "U2 combat golden: authored by tools/author_combat_script.gd",
		"stage": STAGE,
		"seed": SEED,
		"players": 2,
		"ticks": ticks,
		"notes": notes,
		"debug": debug,
		"steps": steps,
	}
	var f: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(script, " ", false) + "\n")
	f.close()
	print(
		(
			"author_combat_script: %d ticks, %d steps, capped %s, parried %s"
			% [ticks, steps.size(), capped, parried]
		)
	)


static func _same(a: PackedInt32Array, b: PackedInt32Array, s: int) -> bool:
	return a[s * 3] == b[s * 3] and a[s * 3 + 1] == b[s * 3 + 1] and a[s * 3 + 2] == b[s * 3 + 2]
