extends GdUnitTestSuite
## ReplayRecorder (PAT-RES-04): buffer size and wrap, snapshots, and replays that reproduce
## the recorded hashes, also through JSON.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const STRESS_PATH: String = "res://data/stages/stress_floor.tres"


func _sim(seed_value: int) -> GameSimulation:
	var stage: StageData = load(STRESS_PATH)
	return GameSimulation.new(SIM_CONFIG, stage, GameDefs.new(), seed_value)


## Runs [param ticks] ticks of a varied two-player script while recording.
func _record(rec: ReplayRecorder, sim: GameSimulation, ticks: int, from_tick: int = 0) -> void:
	for t: int in range(from_tick, from_tick + ticks):
		var frames: Dictionary = {
			0: InputFrame.make(((t >> 4) % 3) - 1, ((t >> 5) % 3) - 1, 0, 0, 0),
			2: InputFrame.make(((t >> 3) % 3) - 1, 0, t & 1, 0, 0),
		}
		var result: TickResult = sim.tick(frames)
		rec.on_tick(result.tick, frames)


func test_full_size_buffer_is_ten_minutes_at_about_1_2_mb() -> void:
	var rec := ReplayRecorder.new()
	assert_int(rec.capacity_ticks).is_equal(36000)
	assert_int(rec.buffer_bytes()).is_equal(36000 * 4 * 8)


func test_replay_reproduces_the_hashes() -> void:
	var sim: GameSimulation = _sim(1234)
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 1234)
	_record(rec, sim, 600)
	var replay: Dictionary = rec.to_replay()
	assert_int(replay["start_tick"]).is_equal(0)
	var ticks: Array = replay["ticks"]
	assert_int(ticks.size()).is_equal(600)
	var seen: Array[int] = []
	var err: String = ReplayRecorder.play(replay, func(t: int, _h: int) -> void: seen.append(t))
	assert_str(err).is_empty()
	assert_int(seen.size()).is_equal(10)


func test_wrapped_buffer_starts_from_a_covered_snapshot() -> void:
	var sim: GameSimulation = _sim(99)
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 99)
	_record(rec, sim, 2500)
	assert_int(rec.oldest_tick()).is_equal(1501)
	assert_int(rec.newest_tick()).is_equal(2500)
	assert_array(rec.snapshot_ticks()).is_equal([1500, 1800, 2100, 2400])
	var replay: Dictionary = rec.to_replay()
	assert_int(replay["start_tick"]).is_equal(1500)
	var ticks: Array = replay["ticks"]
	assert_int(ticks.size()).is_equal(1000)
	assert_str(ReplayRecorder.play(replay)).is_empty()


func test_replay_survives_json_and_rule_changes() -> void:
	var sim: GameSimulation = _sim(7)
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 7)
	_record(rec, sim, 100)
	sim.set_rules(true)
	var a := PlayerAssists.new()
	a.damage_taken_pct = 50
	sim.set_player_assists(2, a)
	_record(rec, sim, 200, 100)
	var parsed: Variant = JSON.parse_string(JSON.stringify(rec.to_replay()))
	var replay: Dictionary = parsed
	assert_str(ReplayRecorder.play(replay)).is_empty()
	# Without the rule change, the state differs (the hashes cover rules).
	var rules: Dictionary = replay["rules"]
	rules.clear()
	assert_str(ReplayRecorder.play(replay)).is_not_empty()


func test_tampered_inputs_are_reported() -> void:
	var sim: GameSimulation = _sim(5)
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 5)
	_record(rec, sim, 120)
	var replay: Dictionary = rec.to_replay()
	var ticks: Array = replay["ticks"]
	ticks[10] = [0, 0, 0, 0]
	assert_str(ReplayRecorder.play(replay)).is_equal("hash differs at tick 60")


func test_world_state_canonical_round_trip() -> void:
	var sim: GameSimulation = _sim(3)
	_record(ReplayRecorder.new(10, 10), sim, 50)
	var state: WorldState = sim.get_state()
	var back: WorldState = WorldState.from_canonical(state.canonical(), state.capacity())
	assert_object(back).is_not_null()
	assert_int(StateHasher.hash_state(back)).is_equal(StateHasher.hash_state(state))
	assert_object(WorldState.from_canonical(PackedInt64Array([1, 2, 3]), 8)).is_null()
