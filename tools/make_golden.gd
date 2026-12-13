extends SceneTree
## Writes the golden replays (PAT-DET-05), with the state hash every 60 ticks:
## - tests/golden/u1_boxes.replay.json: a fixed seed and a generated four-player input script
##   on the stress floor;
## - tests/golden/u2_combat.replay.json: tests/golden/u2_combat.inputs.json played on the test
##   floor (every move, grab and throws, juggle to the cap, parry, super, team attack).
## Run through tools/update_golden.sh, and only when a change to the simulation is meant to
## change results.

const OUT: String = "res://tests/golden/u1_boxes.replay.json"
const STAGE: String = "res://data/stages/stress_floor.tres"
const SEED: int = 20261213
const TICKS: int = 1200
const U2_SCRIPT: String = "res://tests/golden/u2_combat.inputs.json"
const U2_OUT: String = "res://tests/golden/u2_combat.replay.json"


static func inputs(t: int) -> Dictionary:
	var frames: Dictionary = {}
	for slot: int in range(4):
		if t < slot * 30:
			continue
		var phase: int = (t + slot * 17) >> 5
		var dx: int = (phase % 3) - 1
		var dz: int = ((phase >> 1) % 3) - 1
		var held: int = GameAction.bit(GameAction.LIGHT) if (t >> 3) % 4 == slot else 0
		frames[slot] = InputFrame.make(dx, dz, held, 0, 0)
	return frames


func _initialize() -> void:
	var config: SimConfig = load(ReplayRecorder.SIM_CONFIG_PATH)
	var stage: StageData = load(STAGE)
	var sim := GameSimulation.new(config, stage, GameDefs.new(), SEED)
	var rec := ReplayRecorder.new(TICKS + 1, TICKS + 1)
	rec.start(sim, STAGE, SEED)
	for t: int in range(TICKS):
		var frames: Dictionary = inputs(t)
		var result: TickResult = sim.tick(frames)
		rec.on_tick(result.tick, frames)
	var replay: Dictionary = rec.to_replay()
	replay["final_hash"] = str(sim.state_hash())
	_write(OUT, replay)
	var played: Dictionary = GoldenScript.play(GoldenScript.load_file(U2_SCRIPT))
	var u2_sim: GameSimulation = played["sim"]
	var u2: Dictionary = played["replay"]
	u2["final_hash"] = str(u2_sim.state_hash())
	_write(U2_OUT, u2)
	quit(0)


static func _write(path: String, replay: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(replay, "", false) + "\n")
	f.close()
	var ticks: Array = replay["ticks"]
	print(
		(
			"make_golden: wrote %s (%d ticks, final hash %s)"
			% [path, ticks.size(), replay["final_hash"]]
		)
	)
