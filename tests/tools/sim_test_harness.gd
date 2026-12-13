class_name SimTestHarness
extends RefCounted
## Runs GameSimulation headless from scripted or generated inputs (TOOL-01).


## Runs [param ticks] ticks (or the whole script when ticks < 0) and returns every result.
static func run(sim: GameSimulation, script: InputScript, ticks: int = -1) -> Array[TickResult]:
	var n: int = script.size() if ticks < 0 else ticks
	var out: Array[TickResult] = []
	for i: int in range(n):
		out.append(sim.tick(script.at(i)))
	return out


## Hash after every tick.
static func hashes(sim: GameSimulation, script: InputScript, ticks: int = -1) -> Array[int]:
	var n: int = script.size() if ticks < 0 else ticks
	var out: Array[int] = []
	for i: int in range(n):
		sim.tick(script.at(i))
		out.append(sim.state_hash())
	return out


## Empty when two simulations from [param make_sim] agree at every tick; otherwise the first
## tick that differs (BR-DET-04).
static func check_deterministic(make_sim: Callable, script: InputScript, ticks: int = -1) -> String:
	var a: GameSimulation = make_sim.call()
	var b: GameSimulation = make_sim.call()
	var n: int = script.size() if ticks < 0 else ticks
	for i: int in range(n):
		a.tick(script.at(i))
		b.tick(script.at(i))
		if a.state_hash() != b.state_hash():
			return "hashes differ first at tick %d" % (i + 1)
	return ""
