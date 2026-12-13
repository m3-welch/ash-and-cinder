extends PbtTestSuite
## HitSearch (BR-HIT-01 to 03, 06): examples and P14 against the brute-force oracle.

const L: int = InputFrame.BTN_LIGHT


func _search(fx: CombatFixture) -> PackedStringArray:
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	var s := HitSearch.new()
	s.find(ctx)
	return HitOracle.from_search(s)


## Player 1 in the first light's first active frame, facing a dummy [param gap_px] away.
func _light_on_dummy(gap_px: int, depth_px: int = 0) -> CombatFixture:
	var fx := CombatFixture.make(1, 1)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 100 + gap_px, 160 + depth_px, -1)
	fx.tap(0, L)
	var f: Fighter = fx.p(0)
	f.move_tick = fx.moves().get_move(f.move_id, MoveTable.M_STARTUP)
	return fx


func test_light_reaches_a_target_in_front() -> void:
	assert_int(_search(_light_on_dummy(24)).size()).is_equal(1)


func test_light_misses_a_target_out_of_reach() -> void:
	assert_int(_search(_light_on_dummy(40)).size()).is_equal(0)


func test_light_misses_a_target_behind() -> void:
	assert_int(_search(_light_on_dummy(-24)).size()).is_equal(0)


func test_depth_tolerance_is_eight_px() -> void:
	assert_int(_search(_light_on_dummy(24, 8)).size()).is_equal(1)
	assert_int(_search(_light_on_dummy(24, 9)).size()).is_equal(0)


func test_move_that_cannot_hit_airborne_misses_a_target_in_the_air() -> void:
	var fx := _light_on_dummy(24)
	fx.d(0).y = Fx.from_px(8)
	assert_int(_search(fx).size()).is_equal(1)
	var id: int = fx.p(0).move_id
	var row: PackedInt32Array = fx.moves().moves[id]
	row[MoveTable.M_FLAGS] &= ~MoveTable.F_HITS_AIRBORNE
	fx.moves().moves[id] = row
	assert_int(_search(fx).size()).is_equal(0)
	fx.d(0).y = 0
	assert_int(_search(fx).size()).is_equal(1)


func test_candidates_come_in_attacker_row_target_order() -> void:
	var fx := CombatFixture.make(2, 2)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	CombatFixture.place(fx.d(1), 126, 162, -1)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.p(1), 150, 160, -1)
	fx.hold(0, L)
	fx.hold(1, L)
	fx.tick()
	for f: Fighter in fx.world().players():
		f.move_tick = fx.moves().get_move(f.move_id, MoveTable.M_STARTUP)
	var found: PackedStringArray = _search(fx)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	assert_array(Array(found)).is_equal(Array(HitOracle.candidates(ctx)))
	assert_int(found.size()).is_equal(4)


## P14: on states reached by playing random inputs, the sweep finds exactly the oracle's
## pairs, and every pair overlaps on x and y within 8 px of depth.
func test_p14_sweep_matches_the_oracle() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(10, 4)],
		func(seed_value: int, ticks: Array) -> String:
			var fx := CombatFixture.make(4, 8, StageData.DummyMode.ATTACK, seed_value)
			var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
			var search := HitSearch.new()
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				fx.sim.tick(inputs)
				ctx.world = fx.world()
				search.find(ctx)
				var got: PackedStringArray = HitOracle.from_search(search)
				var want: PackedStringArray = HitOracle.candidates(ctx)
				if got != want:
					return "tick %d: sweep %s, oracle %s" % [t, got, want]
			return "",
		"P14 hit search",
		Pbt.FIGHT_RUNS
	)
