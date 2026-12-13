class_name GoldenScript
extends RefCounted
## A readable input script for golden replays (PAT-DET-05), stored as JSON:
##   {"stage": path, "seed": int, "ticks": int, "players": int,
##    "steps": [{"at": tick, "slot": s, "for": n, "dir": [dx, dz], "hold": ["DEFEND"]},
##              {"at": tick, "slot": s, "press": ["LIGHT", "HEAVY"], "dir": [dx, dz]}, ...],
##    "debug": [{"at": tick, "command": "CYCLE_DEFENCE", "argument": 0}, ...],
##    "rules": [{"at": tick, "friendly_fire": bool}, ...]}
## A "for" step holds a direction and buttons for n ticks; a "press" step presses buttons for
## one tick (with that direction). Ticks count from 0 (the first call to tick()). Every player
## slot sends input on every tick, so all players join on the first tick.

const BUTTONS: Dictionary = {
	"LIGHT": InputFrame.BTN_LIGHT,
	"HEAVY": InputFrame.BTN_HEAVY,
	"JUMP": InputFrame.BTN_JUMP,
	"DODGE": InputFrame.BTN_DODGE,
	"SUPER": InputFrame.BTN_SUPER,
	"DEFEND": InputFrame.BTN_DEFEND,
	"TEAM": InputFrame.BTN_TEAM,
}
const COMMANDS: Dictionary = {
	"CYCLE_DEFENCE": GameSimulation.CMD_CYCLE_DEFENCE,
	"CYCLE_DUMMY_MODE": GameSimulation.CMD_CYCLE_DUMMY_MODE,
	"CYCLE_DUMMY_COUNT": GameSimulation.CMD_CYCLE_DUMMY_COUNT,
}


static func load_file(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var script: Dictionary = parsed if parsed is Dictionary else {}
	return script


static func _mask(names: Array) -> int:
	var m: int = 0
	for n: Variant in names:
		var bit: int = BUTTONS.get(str(n), 0)
		m |= bit
	return m


## Per-tick inputs: an Array of Dictionaries (slot -> InputFrame), with press and release
## edges following from the held buttons.
static func expand(script: Dictionary) -> Array[Dictionary]:
	var ticks: int = ReplayRecorder.to_int(script.get("ticks", 0))
	var players: int = ReplayRecorder.to_int(script.get("players", 1))
	var held: Array[PackedInt32Array] = []
	var dir_x: Array[PackedInt32Array] = []
	var dir_z: Array[PackedInt32Array] = []
	for s: int in range(players):
		var h := PackedInt32Array()
		h.resize(ticks)
		held.append(h)
		var dx := PackedInt32Array()
		dx.resize(ticks)
		dir_x.append(dx)
		var dz := PackedInt32Array()
		dz.resize(ticks)
		dir_z.append(dz)
	var steps: Array = script.get("steps", [])
	for step: Dictionary in steps:
		var at: int = ReplayRecorder.to_int(step.get("at", 0))
		var slot: int = ReplayRecorder.to_int(step.get("slot", 0))
		if slot < 0 or slot >= players:
			continue
		var length: int = ReplayRecorder.to_int(step.get("for", 1))
		var dir: Array = step.get("dir", [0, 0])
		var hold: Array = step.get("hold", [])
		var press: Array = step.get("press", [])
		var mask: int = _mask(hold) | _mask(press)
		for t: int in range(at, mini(at + length, ticks)):
			held[slot][t] |= mask
			dir_x[slot][t] = ReplayRecorder.to_int(dir[0])
			dir_z[slot][t] = ReplayRecorder.to_int(dir[1])
	var out: Array[Dictionary] = []
	for t: int in range(ticks):
		var frames: Dictionary = {}
		for s: int in range(players):
			var now: int = held[s][t]
			var before: int = held[s][t - 1] if t > 0 else 0
			frames[s] = InputFrame.make(dir_x[s][t], dir_z[s][t], now, now & ~before, before & ~now)
		out.append(frames)
	return out


## Debug commands by tick: tick -> Array of [command, argument].
static func debug_by_tick(script: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var entries: Array = script.get("debug", [])
	for e: Dictionary in entries:
		var at: int = ReplayRecorder.to_int(e.get("at", 0))
		var command: int = COMMANDS.get(str(e.get("command", "")), 0)
		var argument: int = ReplayRecorder.to_int(e.get("argument", 0))
		if not out.has(at):
			out[at] = []
		var list: Array = out[at]
		list.append([command, argument])
	return out


## Friendly-fire changes by tick: tick -> bool.
static func rules_by_tick(script: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var entries: Array = script.get("rules", [])
	for e: Dictionary in entries:
		var on: bool = e.get("friendly_fire", false)
		out[ReplayRecorder.to_int(e.get("at", 0))] = on
	return out


## Plays [param script] on a new simulation, recording it. [param on_tick] (optional) is called
## with each TickResult and the simulation. Returns {"sim": GameSimulation, "replay": Dictionary}.
static func play(script: Dictionary, on_tick: Callable = Callable()) -> Dictionary:
	var stage_path: String = script.get("stage", "")
	var seed_value: int = ReplayRecorder.to_int(script.get("seed", 0))
	var config: SimConfig = load(ReplayRecorder.SIM_CONFIG_PATH)
	var stage: StageData = load(stage_path)
	var sim := GameSimulation.new(config, stage, GameDefs.new(), seed_value)
	sim.debug_enabled = true
	var frames: Array[Dictionary] = expand(script)
	var debug: Dictionary = debug_by_tick(script)
	var rules: Dictionary = rules_by_tick(script)
	var rec := ReplayRecorder.new(frames.size() + 1, frames.size() + 1)
	rec.start(sim, stage_path, seed_value)
	for t: int in range(frames.size()):
		if rules.has(t):
			var ff: bool = rules[t]
			sim.set_rules(ff)
		if debug.has(t):
			var list: Array = debug[t]
			for c: Array in list:
				var command: int = c[0]
				var argument: int = c[1]
				sim.queue_debug(command, argument)
		var result: TickResult = sim.tick(frames[t])
		rec.on_tick(result.tick, frames[t])
		if on_tick.is_valid():
			on_tick.call(result, sim)
	return {"sim": sim, "replay": rec.to_replay()}
