extends GdUnitTestSuite
## Tick-cost benchmark (U2-NFR-PRF-02): on the u2_stress stage (4 stand-ins on scripted
## inputs with attacks, grabs and jumps, and 40 attacking dummies) the median tick must be
## under 2 ms on the CI runner.

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const STRESS: StageData = preload("res://data/stages/u2_stress.tres")
const TICKS: int = 600
const MEDIAN_BUDGET_USEC: int = 2000


func test_median_tick_is_under_two_ms() -> void:
	var sim := GameSimulation.new(SIM_CONFIG, STRESS, GameDefs.new(), 1234)
	var times: Array[int] = []
	for t: int in range(TICKS):
		var inputs: Dictionary = {}
		for slot: int in range(4):
			var dx: int = Fx.floor_mod(Fx.floor_div(t, 40) + slot, 3) - 1
			var dz: int = 1 if Fx.floor_mod(Fx.floor_div(t, 25), 2) == 0 else -1
			inputs[slot] = InputFrame.make(dx, dz, 0, stress_buttons(t, slot), 0)
		var start: int = Time.get_ticks_usec()
		sim.tick(inputs)
		times.append(Time.get_ticks_usec() - start)
	times.sort()
	var median: int = times[TICKS >> 1]
	print("Sim benchmark: median tick %d us, worst %d us" % [median, times[-1]])
	assert_int(sim.get_state().fighter_count).is_equal(44)
	assert_int(median).is_less(MEDIAN_BUDGET_USEC)


## Buttons a stress player presses on tick [param t]: a light string, heavies, launchers,
## grabs, jumps and dodges, offset per slot so the four players do different things.
static func stress_buttons(t: int, slot: int) -> int:
	var phase: int = Fx.floor_mod(t + slot * 11, 48)
	match phase:
		0, 6, 12:
			return InputFrame.BTN_LIGHT
		20:
			return InputFrame.BTN_HEAVY
		28:
			return InputFrame.BTN_LIGHT | InputFrame.BTN_HEAVY
		36:
			return InputFrame.BTN_JUMP
		40:
			return InputFrame.BTN_LIGHT
		44:
			return InputFrame.BTN_DODGE
	return 0
