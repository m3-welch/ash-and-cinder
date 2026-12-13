extends GdUnitTestSuite
## Tick-cost benchmark (U2-NFR-PRF-02): on the u2_stress stage (4 stand-ins on scripted
## inputs with attacks, grabs and jumps, and 40 attacking dummies) the median tick must be
## under 2 ms on the CI runner.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const TICKS: int = 600
const MEDIAN_BUDGET_USEC: int = 2000


func test_median_tick_is_under_two_ms() -> void:
	var stage: StageData = load(StressInputs.STAGE_PATH)
	var sim := GameSimulation.new(SIM_CONFIG, stage, GameDefs.new(), 1234)
	var times: Array[int] = []
	for t: int in range(TICKS):
		var inputs: Dictionary = StressInputs.inputs(t)
		var start: int = Time.get_ticks_usec()
		sim.tick(inputs)
		times.append(Time.get_ticks_usec() - start)
	times.sort()
	var median: int = times[TICKS >> 1]
	print("Sim benchmark: median tick %d us, worst %d us" % [median, times[-1]])
	assert_int(sim.get_state().fighter_count).is_equal(44)
	assert_int(median).is_less(MEDIAN_BUDGET_USEC)
