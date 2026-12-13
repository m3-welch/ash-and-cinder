extends PbtTestSuite
## Dummies (BR-DUM-01 to 03), tick order and hit-stop freezing, and P18 and P20.


func test_stand_dummy_never_acts() -> void:
	var fx := CombatFixture.make(1, 1, StageData.DummyMode.STAND)
	fx.run(300)
	assert_int(fx.count(CombatEvents.ATTACK_STARTED)).is_equal(0)
	assert_int(fx.d(0).state).is_equal(FighterState.IDLE)


func test_block_dummy_blocks() -> void:
	var fx := CombatFixture.make(1, 1, StageData.DummyMode.BLOCK)
	fx.run(2)
	assert_int(fx.d(0).state).is_equal(FighterState.BLOCK)


func test_attack_dummy_faces_the_player_and_strikes_every_90_ticks() -> void:
	var fx := CombatFixture.make(1, 1, StageData.DummyMode.ATTACK)
	CombatFixture.place(fx.p(0), 300, 160)
	CombatFixture.place(fx.d(0), 200, 160, -1)
	fx.run(181)
	var strikes: int = fx.count(CombatEvents.ATTACK_STARTED)
	assert_int(strikes).is_between(2, 3)
	assert_int(fx.d(0).facing).is_equal(1)
	var strike: int = fx.moves().move_index(&"dummy_strike")
	assert_int(fx.last(CombatEvents.ATTACK_STARTED).payload["move"]).is_equal(strike)
	assert_int(fx.moves().get_move(strike, MoveTable.M_STARTUP)).is_equal(14)


func test_attack_dummy_hits_a_player_in_reach() -> void:
	var fx := CombatFixture.make(1, 1, StageData.DummyMode.ATTACK)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	fx.run(200)
	assert_int(fx.p(0).health).is_less(fx.p(0).health_max)


func test_dummy_refills_after_120_ticks_without_a_hit() -> void:
	var fx := CombatFixture.make(1, 1)
	var d: Fighter = fx.d(0)
	d.health = 100
	d.last_hit_tick = fx.world().tick
	fx.run(fx.cfg().dummy_refill_ticks - 1)
	assert_int(d.health).is_equal(100)
	fx.tick()
	assert_int(d.health).is_equal(d.health_max)


func test_player_at_zero_health_is_knocked_down_and_refilled() -> void:
	var fx := CombatFixture.make(1, 1, StageData.DummyMode.ATTACK)
	var f: Fighter = fx.p(0)
	CombatFixture.place(f, 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	f.health = 1
	for i: int in range(200):
		if f.ko:
			break
		fx.tick()
	assert_bool(f.ko).is_true()
	for i: int in range(200):
		if not f.ko:
			break
		fx.tick()
	assert_bool(f.ko).is_false()
	assert_int(f.health).is_equal(f.health_max)


func test_hitstop_freezes_both_fighters() -> void:
	var fx := CombatFixture.make(1, 1)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	fx.tap(0, InputFrame.BTN_LIGHT)
	fx.run(4)
	var f: Fighter = fx.p(0)
	var tick_at_hit: int = f.move_tick
	var stun_at_hit: int = fx.d(0).stun
	fx.run(5)
	assert_int(f.move_tick).is_equal(tick_at_hit)
	assert_int(fx.d(0).stun).is_equal(stun_at_hit)
	fx.tick()
	assert_int(f.move_tick).is_equal(tick_at_hit + 1)
	assert_int(fx.d(0).stun).is_equal(stun_at_hit - 1)


func test_events_of_a_tick_are_in_system_order() -> void:
	var fx := CombatFixture.make(1, 1)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	fx.tap(0, InputFrame.BTN_LIGHT)
	fx.run(3)
	fx.clear_events()
	fx.tick()
	var types: Array[StringName] = []
	for e: SimEvent in fx.events:
		types.append(e.type)
	assert_array(types).contains_exactly(
		[CombatEvents.METER_CHANGED, CombatEvents.METER_CHANGED, CombatEvents.HIT_LANDED]
	)


## P18: with fighters, moves, grabs and meter in the state, snapshot and restore round-trip,
## and the same seed and inputs give the same hash at every tick.
func test_p18_combat_snapshot_and_determinism() -> void:
	assert_property(
		[FighterStateGen.reached(10, 3), Gen.int_range(0, 120)],
		func(recipe: Dictionary, split_at: int) -> String:
			var ticks: Array = recipe["ticks"]
			var seed_value: int = recipe["seed"]
			var make: Callable = func() -> GameSimulation:
				var f := CombatFixture.make(3, 4, StageData.DummyMode.ATTACK, seed_value)
				f.sim.set_rules(true)
				return f.sim
			var script: InputScript = InputScript.from_ticks(ticks)
			var verdict: String = SimTestHarness.check_deterministic(make, script)
			if not verdict.is_empty():
				return verdict
			var first: GameSimulation = make.call()
			var reference: Array[int] = SimTestHarness.hashes(first, script)
			var sim: GameSimulation = make.call()
			var k: int = mini(split_at, script.size())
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
			var back := WorldState.from_canonical(sim.get_state().canonical(), 64)
			if StateHasher.hash_state(back) != sim.state_hash():
				return "canonical round-trip changed the hash"
			return "",
		"P18 combat determinism",
		Pbt.FIGHT_RUNS
	)


## P20: from any reachable state, with no input, every fighter is back to IDLE within 400
## ticks (no stuck states).
func test_p20_no_stuck_states() -> void:
	assert_property(
		[FighterStateGen.reached(12, 3)],
		func(recipe: Dictionary) -> String:
			var fx: CombatFixture = FighterStateGen.play(
				recipe, 3, 3, StageData.DummyMode.STAND, true
			)
			var w: WorldState = fx.world()
			for t: int in range(400):
				var all_idle: bool = true
				for i: int in range(w.fighter_count):
					if w.fighters[i].state != FighterState.IDLE:
						all_idle = false
						break
				if all_idle:
					return ""
				fx.sim.tick({0: InputFrame.new(), 1: InputFrame.new(), 2: InputFrame.new()})
			for i: int in range(w.fighter_count):
				var f: Fighter = w.fighters[i]
				if f.state != FighterState.IDLE:
					return "fighter %d stuck in %s" % [f.id, FighterState.name_of(f.state)]
			return "",
		"P20 no stuck states",
		Pbt.FIGHT_RUNS
	)
