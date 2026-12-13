extends GdUnitTestSuite
## Example tests for GameSimulation (BR-DET-05, BR-SET-04, spawning, tick order, debug).

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const TEST_FLOOR: StageData = preload("res://data/stages/test_floor.tres")


func _sim(seed_value: int = 1) -> GameSimulation:
	return GameSimulation.new(SIM_CONFIG, TEST_FLOOR, GameDefs.new(), seed_value)


func test_fighter_appears_on_first_input_at_its_spawn_point() -> void:
	var sim := _sim()
	var r: TickResult = sim.tick({1: InputFrame.new()})
	assert_int(r.count_of(GameSimulation.EV_PLAYER_SPAWNED)).is_equal(1)
	var f: Fighter = sim.get_state().player(1)
	assert_object(f).is_not_null()
	assert_int(Fx.to_px_floor(f.x)).is_equal(TEST_FLOOR.spawn_points[1].x)
	assert_int(Fx.to_px_floor(f.z)).is_equal(TEST_FLOOR.spawn_points[1].y)
	assert_int(f.team).is_equal(Fighter.TEAM_PLAYERS)
	assert_int(f.health).is_equal(f.health_max)
	assert_int(f.health_max).is_greater(0)


func test_stage_dummies_spawn_at_their_points() -> void:
	var sim := _sim()
	var w: WorldState = sim.get_state()
	assert_int(w.dummy_count()).is_equal(TEST_FLOOR.dummy_count)
	var d: Fighter = w.fighters[0]
	assert_int(d.kind).is_equal(Fighter.KIND_DUMMY)
	assert_int(d.team).is_equal(Fighter.TEAM_ENEMIES)
	assert_int(Fx.to_px_floor(d.x)).is_equal(TEST_FLOOR.dummy_points[0].x)


func test_walking_moves_at_walk_speed() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.new()})
	var f: Fighter = sim.get_state().player(0)
	var x0: int = f.x
	var z0: int = f.z
	for i: int in range(4):
		sim.tick({0: InputFrame.make(1, -1, 0)})
	assert_int(f.x - x0).is_equal(4 * SIM_CONFIG.walk_speed_x)
	assert_int(z0 - f.z).is_equal(4 * SIM_CONFIG.walk_speed_z)
	assert_int(f.state).is_equal(FighterState.WALK)


func test_fighter_stays_inside_the_floor() -> void:
	var sim := _sim()
	for i: int in range(400):
		sim.tick({0: InputFrame.make(-1, 1, 0)})
	var w: WorldState = sim.get_state()
	var f: Fighter = w.player(0)
	assert_int(f.x).is_greater_equal(w.min_x)
	assert_int(f.z).is_equal(w.max_z)


func test_idle_slot_stops_moving() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.make(1, 0, 0)})
	sim.tick({0: InputFrame.make(1, 0, 0)})
	var x: int = sim.get_state().player(0).x
	sim.tick({})
	sim.tick({})
	assert_int(sim.get_state().player(0).x).is_equal(x)


func test_snapshot_is_independent_of_later_ticks() -> void:
	var sim := _sim()
	sim.tick({0: InputFrame.make(1, 0, 0)})
	var snap: Snapshot = sim.snapshot()
	var x_at_snap: int = snap.state.player(0).x
	var h_at_snap: int = StateHasher.hash_state(snap.state)
	for i: int in range(10):
		sim.tick({0: InputFrame.make(1, 0, 0)})
	assert_int(snap.state.player(0).x).is_equal(x_at_snap)
	sim.restore(snap)
	assert_int(sim.state_hash()).is_equal(h_at_snap)
	sim.tick({0: InputFrame.make(1, 0, 0)})
	assert_int(snap.state.player(0).x).is_equal(x_at_snap)


func test_canonical_round_trip_keeps_the_hash() -> void:
	var sim := _sim()
	for i: int in range(30):
		var pressed: int = InputFrame.BTN_LIGHT if i % 6 == 0 else 0
		sim.tick({0: InputFrame.make(1, 0, pressed, pressed, 0)})
	var w: WorldState = sim.get_state()
	var back: WorldState = WorldState.from_canonical(w.canonical(), SIM_CONFIG.max_entities)
	assert_int(StateHasher.hash_state(back)).is_equal(sim.state_hash())


func test_rules_and_assists_change_the_state_hash() -> void:
	var sim := _sim()
	var h0: int = sim.state_hash()
	sim.set_rules(true)
	assert_int(sim.state_hash()).is_not_equal(h0)
	var h1: int = sim.state_hash()
	sim.set_rules(true, 50)
	assert_int(sim.state_hash()).is_not_equal(h1)
	var a := PlayerAssists.new()
	a.damage_taken_pct = 50
	sim.set_player_assists(2, a)
	assert_int(sim.get_state().assists[2].damage_taken_pct).is_equal(50)
	a.damage_taken_pct = 75
	assert_int(sim.get_state().assists[2].damage_taken_pct).is_equal(50)


func test_pool_full_is_reported_not_crashed() -> void:
	var cfg: SimConfig = SIM_CONFIG.duplicate()
	cfg.max_entities = 3
	var sim := GameSimulation.new(cfg, TEST_FLOOR, GameDefs.new(), 1)
	var r: TickResult = sim.tick({0: InputFrame.new(), 1: InputFrame.new()})
	assert_int(r.count_of(GameSimulation.EV_POOL_FULL)).is_equal(1)
	assert_int(sim.get_state().fighter_count).is_equal(3)


func test_debug_commands_are_refused_unless_enabled() -> void:
	var sim := _sim()
	assert_bool(sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE)).is_false()
	sim.debug_enabled = true
	assert_bool(sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE)).is_true()
	var r: TickResult = sim.tick({})
	assert_int(r.count_of(CombatEvents.DEBUG_APPLIED)).is_equal(1)
	assert_int(sim.get_state().fighters[0].dummy_mode).is_equal(StageData.DummyMode.BLOCK)
	assert_int(sim.get_state().fighters[0].defence_mode).is_equal(FighterKit.Defence.BLOCK)


func test_debug_cycles_defence_and_dummy_count() -> void:
	var sim := _sim()
	sim.debug_enabled = true
	sim.tick({0: InputFrame.new()})
	var f: Fighter = sim.get_state().player(0)
	assert_int(f.defence_mode).is_equal(FighterKit.Defence.BLOCK)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	sim.tick({0: InputFrame.new()})
	assert_int(f.defence_mode).is_equal(FighterKit.Defence.PARRY)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	sim.tick({0: InputFrame.new()})
	assert_int(f.defence_mode).is_equal(FighterKit.Defence.SUPER_ARMOUR)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	sim.tick({0: InputFrame.new()})
	assert_int(f.defence_mode).is_equal(FighterKit.Defence.BLOCK)
	var w: WorldState = sim.get_state()
	for i: int in range(2):
		sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_COUNT)
		sim.tick({})
	assert_int(w.dummy_count()).is_equal(4)
	sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_COUNT)
	sim.tick({})
	assert_int(w.dummy_count()).is_equal(0)
	assert_object(w.player(0)).is_not_null()


func test_input_frame_packs_and_unpacks() -> void:
	var f := InputFrame.make(
		-1, 1, InputFrame.BTN_LIGHT | InputFrame.BTN_TEAM, InputFrame.BTN_LIGHT, 0
	)
	var g: InputFrame = InputFrame.from_packed(f.to_packed())
	assert_bool(g.equals(f)).is_true()
	assert_bool(f.to_packed() & InputFrame.PRESENT_BIT != 0).is_true()
