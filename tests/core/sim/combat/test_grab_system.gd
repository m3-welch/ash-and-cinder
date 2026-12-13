extends PbtTestSuite
## GrabSystem examples (BR-GRB-01 to 08, BR-HIT-10) and P23.

const L: int = InputFrame.BTN_LIGHT
const H: int = InputFrame.BTN_HEAVY
const CHORD: int = InputFrame.BTN_LIGHT | InputFrame.BTN_HEAVY


## Player 1 at x 100 facing right; dummy 1 [param gap_px] in front; dummy 2 further on.
func _grab_setup(gap_px: int = 24, dummies: int = 1) -> CombatFixture:
	var fx := CombatFixture.make(1, dummies)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 100 + gap_px, 160, -1)
	if dummies > 1:
		CombatFixture.place(fx.d(1), 170, 160, -1)
	return fx


func _assert_linked(holder: Fighter, target: Fighter) -> void:
	assert_int(holder.state).is_equal(FighterState.GRABBING)
	assert_int(target.state).is_equal(FighterState.HELD)
	assert_int(holder.holding).is_equal(target.id)
	assert_int(target.held_by).is_equal(holder.id)


func _assert_free(holder: Fighter, target: Fighter) -> void:
	assert_int(holder.holding).is_equal(-1)
	assert_int(target.held_by).is_equal(-1)
	assert_int(target.state).is_not_equal(FighterState.HELD)


func test_chord_grabs_an_opponent_in_reach() -> void:
	var fx := _grab_setup()
	fx.tap(0, CHORD)
	_assert_linked(fx.p(0), fx.d(0))
	assert_int(fx.count(CombatEvents.GRAB_STARTED)).is_equal(1)


func test_chord_in_either_order_within_three_ticks() -> void:
	var fx := _grab_setup()
	fx.tap(0, H)
	fx.run(2)
	fx.tap(0, L)
	_assert_linked(fx.p(0), fx.d(0))


func test_grab_reach_is_twelve_px_past_the_bodies() -> void:
	var fx := _grab_setup(32)
	fx.tap(0, CHORD)
	_assert_linked(fx.p(0), fx.d(0))
	fx = _grab_setup(33)
	fx.tap(0, CHORD)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)


func test_no_target_behind_whiffs_for_16_ticks() -> void:
	var fx := _grab_setup(-24)
	fx.tap(0, CHORD)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)
	fx.run(fx.cfg().grab_whiff_ticks - 1)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)
	fx.tick()
	assert_int(fx.p(0).state).is_equal(FighterState.IDLE)


func test_ungrabbable_target_is_never_grabbed() -> void:
	var fx := _grab_setup()
	fx.d(0).grabbable = false
	fx.tap(0, CHORD)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)


func test_invulnerable_target_is_not_grabbed() -> void:
	var fx := _grab_setup()
	fx.d(0).invuln = 5
	fx.tap(0, CHORD)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)


func test_teammates_are_never_grabbed_even_with_friendly_fire() -> void:
	var fx := CombatFixture.make(2)
	fx.sim.set_rules(true)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.p(1), 124, 160, -1)
	fx.tap(0, CHORD)
	assert_int(fx.p(0).state).is_equal(FighterState.GRAB_WHIFF)
	assert_int(fx.p(1).held_by).is_equal(-1)


func test_hold_breaks_after_90_ticks() -> void:
	var fx := _grab_setup()
	fx.tap(0, CHORD)
	fx.run(fx.cfg().grab_hold_ticks - 1)
	_assert_linked(fx.p(0), fx.d(0))
	fx.run(2)
	_assert_free(fx.p(0), fx.d(0))
	assert_int(fx.count(CombatEvents.GRAB_BROKEN)).is_equal(1)


func test_three_strikes_then_release() -> void:
	var fx := _grab_setup()
	var d: Fighter = fx.d(0)
	fx.tap(0, CHORD)
	for i: int in range(2):
		fx.tap(0, L)
		fx.run(20)
	_assert_linked(fx.p(0), d)
	fx.tap(0, L)
	fx.run(10)
	_assert_free(fx.p(0), d)
	assert_int(fx.count(CombatEvents.HIT_LANDED)).is_equal(3)
	assert_int(d.health).is_equal(d.health_max - 60)


func test_forward_throw_damages_and_the_body_hits_another_opponent_once() -> void:
	var fx := _grab_setup(24, 2)
	var thrown: Fighter = fx.d(0)
	var other: Fighter = fx.d(1)
	fx.tap(0, CHORD)
	fx.tap(0, H)
	assert_int(thrown.state).is_equal(FighterState.THROWN)
	assert_int(thrown.health).is_equal(thrown.health_max - 80)
	assert_str(str(fx.last(CombatEvents.THROWN).payload["direction"])).is_equal("forward")
	for i: int in range(80):
		if thrown.state == FighterState.KNOCKDOWN:
			break
		fx.tick()
	assert_int(thrown.state).is_equal(FighterState.KNOCKDOWN)
	assert_int(other.health).is_equal(other.health_max - 50)
	assert_int(thrown.x).is_greater(Fx.from_px(150))


func test_back_throw_turns_the_thrower_around() -> void:
	var fx := _grab_setup()
	fx.tap(0, CHORD)
	fx.tap(0, H, -1, 0)
	assert_int(fx.p(0).facing).is_equal(-1)
	assert_int(fx.d(0).vx).is_less(0)
	assert_str(str(fx.last(CombatEvents.THROWN).payload["direction"])).is_equal("back")


func test_up_and_down_throws_move_in_depth() -> void:
	var fx := _grab_setup()
	fx.tap(0, CHORD)
	fx.tap(0, H, 0, -1)
	assert_int(fx.d(0).vz).is_less(0)
	fx = _grab_setup()
	fx.tap(0, CHORD)
	fx.tap(0, H, 0, 1)
	assert_int(fx.d(0).vz).is_greater(0)


func test_being_hit_while_holding_ends_the_grab() -> void:
	var fx := CombatFixture.make(2, 1)
	fx.sim.set_rules(true)
	CombatFixture.place(fx.p(0), 100, 160)
	CombatFixture.place(fx.d(0), 124, 160, -1)
	CombatFixture.place(fx.p(1), 76, 160, 1)
	fx.tap(0, CHORD)
	_assert_linked(fx.p(0), fx.d(0))
	fx.tap(1, L)
	fx.run(4)
	_assert_free(fx.p(0), fx.d(0))
	assert_int(fx.p(0).state).is_equal(FighterState.HITSTUN)


## P23: grab links are always symmetric, and no hold lasts longer than 90 ticks.
func test_p23_grab_links_symmetric_and_bounded() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(16, 3)],
		func(seed_value: int, ticks: Array) -> String:
			var fx := CombatFixture.make(3, 6, StageData.DummyMode.ATTACK, seed_value)
			fx.sim.set_rules(true)
			var w: WorldState = fx.world()
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				fx.sim.tick(inputs)
				for i: int in range(w.fighter_count):
					var f: Fighter = w.fighters[i]
					if f.holding >= 0:
						var h: Fighter = w.by_id(f.holding)
						if h == null or h.held_by != f.id:
							return "tick %d: %d holds %d, not linked back" % [t, f.id, f.holding]
						if f.hold_tick > fx.cfg().grab_hold_ticks:
							return "tick %d: hold of %d ticks" % [t, f.hold_tick]
						if f.state != FighterState.GRABBING or h.state != FighterState.HELD:
							return "tick %d: holding without grab states" % t
					if f.held_by >= 0:
						var g: Fighter = w.by_id(f.held_by)
						if g == null or g.holding != f.id:
							return "tick %d: %d held by %d, not linked back" % [t, f.id, f.held_by]
					elif f.state == FighterState.HELD:
						return "tick %d: %d HELD by nobody" % [t, f.id]
			return "",
		"P23 grab links",
		Pbt.FIGHT_RUNS
	)
