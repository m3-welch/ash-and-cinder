extends GdUnitTestSuite
## ReplayRecorder (PAT-RES-04): buffer size and wrap, snapshots, and replays that reproduce
## the recorded hashes, also through JSON; format 2 (hit-stop rule and debug commands) and
## reading format 1.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const STRESS_PATH: String = "res://data/stages/stress_floor.tres"


func _sim(seed_value: int) -> GameSimulation:
	var stage: StageData = load(STRESS_PATH)
	return GameSimulation.new(SIM_CONFIG, stage, GameDefs.new(), seed_value)


## Runs [param ticks] ticks of a varied two-player script while recording.
func _record(rec: ReplayRecorder, sim: GameSimulation, ticks: int, from_tick: int = 0) -> void:
	for t: int in range(from_tick, from_tick + ticks):
		var light: int = InputFrame.BTN_LIGHT if t % 7 == 0 else 0
		var heavy: int = InputFrame.BTN_HEAVY if t % 23 == 0 else 0
		var frames: Dictionary = {
			0: InputFrame.make(((t >> 4) % 3) - 1, ((t >> 5) % 3) - 1, heavy, heavy, 0),
			2: InputFrame.make(((t >> 3) % 3) - 1, 0, light, light, 0),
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
	for t: int in range(5, 40):
		ticks[t] = [0, 0, 0, 0]
	assert_str(ReplayRecorder.play(replay)).is_equal("hash differs at tick 60")


func test_world_state_canonical_round_trip() -> void:
	var sim: GameSimulation = _sim(3)
	_record(ReplayRecorder.new(10, 10), sim, 50)
	var state: WorldState = sim.get_state()
	var back: WorldState = WorldState.from_canonical(state.canonical(), state.capacity())
	assert_object(back).is_not_null()
	assert_int(StateHasher.hash_state(back)).is_equal(StateHasher.hash_state(state))
	assert_object(WorldState.from_canonical(PackedInt64Array([1, 2, 3]), 8)).is_null()


func test_format_2_records_the_hitstop_rule_and_debug_commands() -> void:
	var sim: GameSimulation = _sim(11)
	sim.debug_enabled = true
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 11)
	_record(rec, sim, 50)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	_record(rec, sim, 50, 50)
	sim.set_rules(false, 40)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE)
	_record(rec, sim, 100, 100)
	var parsed: Variant = JSON.parse_string(JSON.stringify(rec.to_replay()))
	var replay: Dictionary = parsed
	assert_int(ReplayRecorder.to_int(replay["format"])).is_equal(2)
	var debug: Dictionary = replay["debug"]
	assert_int(debug.size()).is_equal(2)
	assert_str(ReplayRecorder.play(replay)).is_empty()
	debug.clear()
	assert_str(ReplayRecorder.play(replay)).is_not_empty()


func test_format_1_replays_still_play() -> void:
	var sim: GameSimulation = _sim(13)
	var rec := ReplayRecorder.new(1000, 300)
	rec.start(sim, STRESS_PATH, 13)
	_record(rec, sim, 60)
	sim.set_rules(true)
	_record(rec, sim, 120, 60)
	var parsed: Variant = JSON.parse_string(JSON.stringify(rec.to_replay()))
	var replay: Dictionary = parsed
	replay["format"] = 1
	replay.erase("debug")
	var rules: Dictionary = replay["rules"]
	for key: String in rules:
		var values: Array = rules[key]
		values.resize(ReplayRecorder.V1_RULE_COUNT)
	assert_str(ReplayRecorder.play(replay)).is_empty()


func test_unknown_format_is_refused_with_a_message() -> void:
	var replay: Dictionary = {"format": 3}
	assert_str(ReplayRecorder.play(replay)).contains("unknown replay format 3")


func test_state_from_an_older_build_is_refused_with_a_message() -> void:
	var sim: GameSimulation = _sim(17)
	var rec := ReplayRecorder.new(100, 100)
	rec.start(sim, STRESS_PATH, 17)
	_record(rec, sim, 10)
	var replay: Dictionary = rec.to_replay()
	var state: Array = replay["state"]
	state.resize(state.size() - 7)
	assert_str(ReplayRecorder.play(replay)).is_equal("the start state could not be read")


func test_debug_commands_change_only_what_they_should() -> void:
	var a: GameSimulation = _sim(19)
	var b: GameSimulation = _sim(19)
	b.debug_enabled = true
	var frames: Dictionary = {0: InputFrame.make(1, 0, 0, 0, 0)}
	for t: int in range(5):
		a.tick(frames)
		b.tick(frames)
	b.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	a.tick(frames)
	b.tick(frames)
	var fa: Fighter = a.get_state().player(0)
	var fb: Fighter = b.get_state().player(0)
	assert_int(fb.defence_mode).is_not_equal(fa.defence_mode)
	fb.defence_mode = fa.defence_mode
	assert_int(b.state_hash()).is_equal(a.state_hash())
