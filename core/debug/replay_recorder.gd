class_name ReplayRecorder
extends RefCounted
## Records a session for replay bug reports (PAT-RES-04; playtest builds only).
##
## Keeps the last 36 000 ticks (10 minutes) of input, packed as one integer per player slot per
## tick in a ring buffer, plus a snapshot of the state at the start and every 60 seconds, so a
## replay can start from the oldest snapshot still covered by the buffer. Rule settings are
## recorded when they change, and the state hash every 60 ticks for checking a replay.
##
## Format 2 (U2, PAT-DET-08): the rule values also hold the hit-stop setting, and debug
## commands (defence and dummy modes, dummy count) are timed entries applied at the start of
## their tick. Format 1 files are still read (their rules have no hit-stop value, which means
## 100). Later formats are refused with a message, not a crash.
##
## Replay data is JSON-safe: 64-bit values (state, hashes) are written as decimal strings,
## because JSON numbers are doubles.

const FORMAT: int = 2
const READABLE_FORMATS: Array[int] = [1, 2]
## Rule values in format 1: friendly fire, then 3 per slot. Format 2 adds the hit-stop setting.
const V1_RULE_COUNT: int = 1 + 4 * 3
const CAPACITY_TICKS: int = 36000
const SNAPSHOT_EVERY: int = 3600
const HASH_EVERY: int = 60
const SLOTS: int = 4
const SIM_CONFIG_PATH: String = "res://data/config/sim_config.tres"

var capacity_ticks: int = CAPACITY_TICKS
var snapshot_every: int = SNAPSHOT_EVERY

var _sim: GameSimulation = null
var _stage_path: String = ""
var _seed: int = 0
var _inputs := PackedInt64Array()
## Tick number of the first recorded tick (start tick + 1) and of the newest.
var _first_tick: int = 0
var _newest_tick: int = 0
## Each: {"tick": int, "capacity": int, "state": PackedInt64Array}, oldest first.
var _snapshots: Array[Dictionary] = []
## tick -> PackedInt64Array of rule values in effect for that tick (only when changed).
var _rules: Dictionary = {}
var _last_rules := PackedInt64Array()
## tick -> hash.
var _hashes: Dictionary = {}
## tick -> PackedInt64Array of (command, argument) pairs applied at the start of that tick.
var _debug: Dictionary = {}


func _init(p_capacity_ticks: int = CAPACITY_TICKS, p_snapshot_every: int = SNAPSHOT_EVERY) -> void:
	capacity_ticks = p_capacity_ticks
	snapshot_every = p_snapshot_every
	_inputs.resize(capacity_ticks * SLOTS)


func is_recording() -> bool:
	return _sim != null


## Starts recording [param sim] from its current state.
func start(sim: GameSimulation, stage_path: String, seed_value: int) -> void:
	_sim = sim
	_stage_path = stage_path
	_seed = seed_value
	_inputs.fill(0)
	_snapshots.clear()
	_rules.clear()
	_hashes.clear()
	_debug.clear()
	var state: WorldState = sim.get_state()
	_first_tick = state.tick + 1
	_newest_tick = state.tick
	_last_rules = rule_values(state)
	_take_snapshot()


func stop() -> void:
	_sim = null


## Tick observer (GameSession.tick_observers): call after every tick.
func on_tick(tick: int, frames: Dictionary, _tick_usec: int = 0) -> void:
	if _sim == null:
		return
	_newest_tick = tick
	var row: int = (tick % capacity_ticks) * SLOTS
	for slot: int in range(SLOTS):
		var packed: int = 0
		if frames.has(slot):
			var f: InputFrame = frames[slot]
			packed = f.to_packed()
		_inputs[row + slot] = packed
	var state: WorldState = _sim.get_state()
	var rules: PackedInt64Array = rule_values(state)
	if rules != _last_rules:
		_rules[tick] = rules
		_last_rules = rules
	if not _sim.last_debug.is_empty():
		_debug[tick] = _sim.last_debug.duplicate()
	if tick % HASH_EVERY == 0:
		_hashes[tick] = _sim.state_hash()
	if tick % snapshot_every == 0:
		_take_snapshot()
	_forget_old()


## Oldest tick whose input is still in the buffer.
func oldest_tick() -> int:
	return maxi(_first_tick, _newest_tick - capacity_ticks + 1)


func newest_tick() -> int:
	return _newest_tick


func snapshot_ticks() -> Array[int]:
	var out: Array[int] = []
	for s: Dictionary in _snapshots:
		var t: int = s["tick"]
		out.append(t)
	return out


## Bytes held by the input buffer.
func buffer_bytes() -> int:
	return _inputs.size() * 8


## The replay from the oldest usable snapshot to the newest tick.
func to_replay() -> Dictionary:
	var snap: Dictionary = _snapshots[0]
	var start_tick: int = snap["tick"]
	var state: PackedInt64Array = snap["state"]
	var ticks: Array = []
	for t: int in range(start_tick + 1, _newest_tick + 1):
		var row: int = (t % capacity_ticks) * SLOTS
		ticks.append([_inputs[row], _inputs[row + 1], _inputs[row + 2], _inputs[row + 3]])
	var rules: Dictionary = {}
	for t: int in _rules:
		if t > start_tick:
			var values: PackedInt64Array = _rules[t]
			rules[str(t)] = _strings(values)
	var hashes: Dictionary = {}
	for t: int in _hashes:
		if t > start_tick:
			hashes[str(t)] = str(_hashes[t])
	var debug: Dictionary = {}
	for t: int in _debug:
		if t > start_tick:
			var commands: PackedInt64Array = _debug[t]
			debug[str(t)] = _strings(commands)
	return {
		"format": FORMAT,
		"stage": _stage_path,
		"session_seed": _seed,
		"start_tick": start_tick,
		"capacity": snap["capacity"],
		"state": _strings(state),
		"ticks": ticks,
		"rules": rules,
		"hashes": hashes,
		"debug": debug,
	}


## The rule values held in the state: friendly fire, each slot's assists, then (format 2)
## the hit-stop setting.
static func rule_values(state: WorldState) -> PackedInt64Array:
	var out := PackedInt64Array()
	out.append(1 if state.friendly_fire else 0)
	for a: PlayerAssists in state.assists:
		out.append(1 if a.simplified_combos else 0)
		out.append(a.damage_taken_pct)
		out.append(a.defence_window)
	out.append(state.hitstop_pct)
	return out


## Plays [param replay] headless. Calls [param on_hash] (tick: int, hash: int) every 60 ticks.
## Returns "" when every recorded hash matches, else the first difference.
static func play(replay: Dictionary, on_hash: Callable = Callable()) -> String:
	var fmt: int = to_int(replay.get("format", 0))
	if not READABLE_FORMATS.has(fmt):
		return "unknown replay format %d (this build reads formats 1 and 2)" % fmt
	var stage_path: String = replay.get("stage", "")
	if not ResourceLoader.exists(stage_path):
		return "unknown stage %s" % stage_path
	var stage: StageData = load(stage_path)
	var config: SimConfig = load(SIM_CONFIG_PATH)
	var capacity: int = to_int(replay.get("capacity", 0))
	var state_strings: Array = replay.get("state", [])
	var start_state: WorldState = WorldState.from_canonical(_ints(state_strings), capacity)
	if start_state == null:
		return "the start state could not be read"
	var sim := GameSimulation.new(config, stage, GameDefs.new(), 0)
	sim.restore(Snapshot.new(start_state))
	sim.debug_enabled = true
	var start_tick: int = to_int(replay.get("start_tick", 0))
	var ticks: Array = replay.get("ticks", [])
	var rules: Dictionary = replay.get("rules", {})
	var hashes: Dictionary = replay.get("hashes", {})
	var debug: Dictionary = replay.get("debug", {})
	for n: int in range(ticks.size()):
		var tick: int = start_tick + n + 1
		var key: String = str(tick)
		if rules.has(key):
			var values: Array = rules[key]
			_apply_rules(sim, _ints(values))
		if debug.has(key):
			var entry: Array = debug[key]
			var commands: PackedInt64Array = _ints(entry)
			for c: int in range(0, commands.size() - 1, 2):
				sim.queue_debug(commands[c], commands[c + 1])
		var frames: Dictionary = {}
		var row: Array = ticks[n]
		for slot: int in range(mini(row.size(), SLOTS)):
			var packed: int = to_int(row[slot])
			if packed != 0:
				frames[slot] = InputFrame.from_packed(packed)
		sim.tick(frames)
		if tick % HASH_EVERY == 0:
			var h: int = sim.state_hash()
			if on_hash.is_valid():
				on_hash.call(tick, h)
			if hashes.has(key):
				var expected: String = hashes[key]
				if str(h) != expected:
					return "hash differs at tick %d" % tick
	return ""


static func _apply_rules(sim: GameSimulation, values: PackedInt64Array) -> void:
	var hitstop: int = values[V1_RULE_COUNT] if values.size() > V1_RULE_COUNT else 100
	sim.set_rules(values[0] != 0, hitstop)
	for slot: int in range(SLOTS):
		var a := PlayerAssists.new()
		a.simplified_combos = values[1 + slot * 3] != 0
		a.damage_taken_pct = values[2 + slot * 3]
		a.defence_window = values[3 + slot * 3]
		sim.set_player_assists(slot, a)


func _take_snapshot() -> void:
	var state: WorldState = _sim.get_state()
	_snapshots.append(
		{"tick": state.tick, "capacity": state.capacity(), "state": state.canonical()}
	)


## Drops snapshots the input buffer no longer covers (one must remain).
func _forget_old() -> void:
	var oldest_start: int = oldest_tick() - 1
	while _snapshots.size() > 1:
		var t: int = _snapshots[0]["tick"]
		if t >= oldest_start:
			break
		_snapshots.remove_at(0)


static func _strings(values: PackedInt64Array) -> Array[String]:
	var out: Array[String] = []
	for v: int in values:
		out.append(str(v))
	return out


static func _ints(values: Array) -> PackedInt64Array:
	var out := PackedInt64Array()
	for v: Variant in values:
		if v is String:
			var s: String = v
			out.append(s.to_int())
		else:
			out.append(to_int(v))
	return out


## An integer from a JSON value (number or decimal string).
static func to_int(v: Variant) -> int:
	if v is int:
		var i: int = v
		return i
	if v is float:
		var f: float = v
		return int(f)
	if v is String:
		var s: String = v
		return s.to_int()
	return 0
