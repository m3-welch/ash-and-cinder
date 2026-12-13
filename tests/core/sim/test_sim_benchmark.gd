extends GdUnitTestSuite
## Tick-cost benchmark (U1-NFR-PRF-02): with the synthetic stress floor (4 players and
## 40 stand-in entities), the median tick must be under 2 ms on the CI runner.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const STRESS_FLOOR: StageData = preload("res://data/stages/stress_floor.tres")
const TICKS: int = 600
const MEDIAN_BUDGET_USEC: int = 2000


func test_median_tick_is_under_two_ms() -> void:
	var sim := GameSimulation.new(SIM_CONFIG, STRESS_FLOOR, GameDefs.new(), 1234)
	var times: Array[int] = []
	for t: int in range(TICKS):
		var inputs: Dictionary = {}
		for slot: int in range(4):
			var dx: int = Fx.floor_mod(Fx.floor_div(t, 40) + slot, 3) - 1
			var dz: int = 1 if Fx.floor_mod(Fx.floor_div(t, 25), 2) == 0 else -1
			inputs[slot] = InputFrame.make(dx, dz, 0)
		var start: int = Time.get_ticks_usec()
		sim.tick(inputs)
		times.append(Time.get_ticks_usec() - start)
	times.sort()
	var median: int = times[TICKS >> 1]
	print("Sim benchmark: median tick %d us, worst %d us" % [median, times[-1]])
	assert_int(sim.get_state().entity_count).is_equal(44)
	assert_int(median).is_less(MEDIAN_BUDGET_USEC)
