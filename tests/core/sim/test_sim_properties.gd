extends PbtTestSuite
## Property tests for the simulation core: P4, P5, P11 and InputFrame packing.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const STRESS_FLOOR: StageData = preload("res://data/stages/stress_floor.tres")


func _make(seed_value: int) -> GameSimulation:
	return GameSimulation.new(SIM_CONFIG, STRESS_FLOOR, GameDefs.new(), seed_value)


## P4 (PBT-02): restoring a snapshot and replaying the same inputs reproduces the hashes.
func test_p4_snapshot_restore_round_trip() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputGen.stream(60), Gen.int_range(0, 60)],
		func(seed_value: int, ticks: Array, split_at: int) -> String:
			var script: InputScript = InputScript.from_ticks(ticks)
			var k: int = mini(split_at, script.size())
			var reference: Array[int] = SimTestHarness.hashes(_make(seed_value), script)
			var sim: GameSimulation = _make(seed_value)
			for i: int in range(k):
				sim.tick(script.at(i))
			var snap: Snapshot = sim.snapshot()
			for i: int in range(k, script.size()):
				sim.tick(script.at(i))
			sim.restore(snap)
			for i: int in range(k, script.size()):
				sim.tick(script.at(i))
				if sim.state_hash() != reference[i]:
					return "tick %d differs after restore at %d" % [i + 1, k]
			return "",
		"P4 snapshot round-trip"
	)


## P5 (BR-DET-04): same seed and inputs give equal hashes at every tick.
func test_p5_same_seed_same_inputs_same_hashes() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputGen.stream(80)],
		func(seed_value: int, ticks: Array) -> String:
			return SimTestHarness.check_deterministic(
				func() -> GameSimulation: return _make(seed_value), InputScript.from_ticks(ticks)
			),
		"P5 determinism"
	)


## P11 (BR-DET-02): range_i stays in range, and a seed always gives the same sequence.
func test_p11_rng_range_and_repeatability() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), Gen.int_range(-1000, 1000), Gen.int_range(0, 5000)],
		func(seed_value: int, lo: int, span: int) -> String:
			var a := SimRng.new(seed_value)
			var b := SimRng.new(seed_value)
			for i: int in range(50):
				var v: int = a.range_i(lo, lo + span)
				if v < lo or v > lo + span:
					return "value %d outside [%d, %d]" % [v, lo, lo + span]
				if b.range_i(lo, lo + span) != v:
					return "sequences differ at draw %d" % i
			return "",
		"P11 rng"
	)


func test_input_frame_packing_round_trip() -> void:
	assert_property(
		[InputGen.frame()],
		func(f: InputFrame) -> bool:
			return f.is_valid() and InputFrame.from_packed(f.to_packed()).equals(f),
		"InputFrame packing"
	)
