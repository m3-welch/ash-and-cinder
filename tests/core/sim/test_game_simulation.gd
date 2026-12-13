extends GdUnitTestSuite
## Example tests for GameSimulation (BR-DET-05, BR-SET-04, U1 test boxes).

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const TEST_FLOOR: StageData = preload("res://data/stages/test_floor.tres")


func _sim(seed_value: int = 1) -> GameSimulation:
	return GameSimulation.new(SIM_CONFIG, TEST_FLOOR, GameDefs.new(), seed_value)


func test_box_appears_on_first_input_at_its_spawn_point() -> void:
	var sim := _sim()
	var r: TickResult = sim.tick({1: InputFrame.new()})
	assert_int(r.count_of(GameSimulation.EV_PLAYER_SPAWNED)).is_equal(1)
	var box: SimEntity = sim.get_state().player_box(1)
	assert_object(box).is_not_null()
	assert_int(Fx.to_px_floor(box.x)).is_equal(TEST_FLOOR.spawn_points[1].x)
	assert_int(Fx.to_px_floor(box.z)).is_equal(TEST_FLOOR.spawn_points[1].y)


func test_box_moves_one_and_a_half_pixels_per_tick() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.new()})
	var start_x: int = sim.get_state().player_box(0).x
	for i: int in range(4):
		sim.tick({0: InputFrame.make(1, 0, 0)})
	assert_int(sim.get_state().player_box(0).x - start_x).is_equal(4 * SIM_CONFIG.box_speed)


func test_diagonal_moves_full_speed_on_both_axes() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.new()})
	var b: SimEntity = sim.get_state().player_box(0)
	var x0: int = b.x
	var z0: int = b.z
	sim.tick({0: InputFrame.make(1, -1, 0)})
	assert_int(b.x - x0).is_equal(SIM_CONFIG.box_speed)
	assert_int(b.z - z0).is_equal(-SIM_CONFIG.box_speed)


func test_box_stays_inside_the_floor() -> void:
	var sim := _sim()
	var hits: int = 0
	for i: int in range(400):
		hits += sim.tick({0: InputFrame.make(-1, 1, 0)}).count_of(GameSimulation.EV_HIT_BOUNDS)
	var b: SimEntity = sim.get_state().player_box(0)
	assert_int(b.x).is_equal(Fx.from_px(TEST_FLOOR.floor_min_x))
	assert_int(b.z).is_equal(Fx.from_px(TEST_FLOOR.floor_max_z))
	assert_int(hits).is_greater(0)


func test_idle_slot_stops_moving() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.make(1, 0, 0)})
	var x: int = sim.get_state().player_box(0).x
	sim.tick({})
	assert_int(sim.get_state().player_box(0).x).is_equal(x)


func test_snapshot_is_independent_of_later_ticks() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.make(1, 0, 0)})
	var snap: Snapshot = sim.snapshot()
	var x_at_snap: int = snap.state.player_box(0).x
	for i: int in range(10):
		sim.tick({0: InputFrame.make(1, 0, 0)})
	assert_int(snap.state.player_box(0).x).is_equal(x_at_snap)
	sim.restore(snap)
	sim.tick({0: InputFrame.make(1, 0, 0)})
	assert_int(snap.state.player_box(0).x).is_equal(x_at_snap)


func test_rules_and_assists_change_the_state_hash() -> void:
	var sim := _sim()
	var h0: int = sim.state_hash()
	sim.set_rules(true)
	assert_int(sim.state_hash()).is_not_equal(h0)
	var a := PlayerAssists.new()
	a.damage_taken_pct = 50
	sim.set_player_assists(2, a)
	assert_int(sim.get_state().assists[2].damage_taken_pct).is_equal(50)
	a.damage_taken_pct = 75
	assert_int(sim.get_state().assists[2].damage_taken_pct).is_equal(50)


func test_pool_full_is_reported_not_crashed() -> void:
	var cfg: SimConfig = SIM_CONFIG.duplicate()
	cfg.max_entities = 1
	var sim := GameSimulation.new(cfg, TEST_FLOOR, GameDefs.new(), 1)
	var r: TickResult = sim.tick({0: InputFrame.new(), 1: InputFrame.new()})
	assert_int(r.count_of(GameSimulation.EV_POOL_FULL)).is_equal(1)
	assert_int(sim.get_state().entity_count).is_equal(1)


func test_input_frame_packs_and_unpacks() -> void:
	var f := InputFrame.make(
		-1, 1, InputFrame.BTN_LIGHT | InputFrame.BTN_TEAM, InputFrame.BTN_LIGHT, 0
	)
	var g: InputFrame = InputFrame.from_packed(f.to_packed())
	assert_bool(g.equals(f)).is_true()
	assert_bool(f.to_packed() & InputFrame.PRESENT_BIT != 0).is_true()
