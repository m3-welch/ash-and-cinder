extends PbtTestSuite
## Movement and camera (BR-MOV-01 to 06): examples and P16.


func test_walk_speed_is_one_and_a_half_px_along_and_one_px_in_depth() -> void:
	assert_int(CombatFixture.SIM_CONFIG.walk_speed_x).is_equal(Fx.from_px(1) + (Fx.ONE >> 1))
	assert_int(CombatFixture.SIM_CONFIG.walk_speed_z).is_equal(Fx.from_px(1))


func test_jump_apex_is_32_px_after_16_ticks_and_lands_after_32() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, InputFrame.BTN_JUMP)
	var top: int = 0
	var air_ticks: int = 1
	while f.y > 0 and air_ticks < 100:
		top = maxi(top, f.y)
		fx.tick()
		air_ticks += 1
	assert_int(top).is_equal(Fx.from_px(32))
	assert_int(air_ticks).is_equal(32)


func test_jump_keeps_take_off_depth_and_speed() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, InputFrame.BTN_JUMP, 1, 0)
	var z0: int = f.z
	var vx0: int = f.vx
	fx.hold(0, 0, -1, -1)
	fx.run(10)
	assert_int(f.z).is_equal(z0)
	assert_int(f.vx).is_equal(vx0)
	assert_int(f.vx).is_equal(CombatFixture.SIM_CONFIG.walk_speed_x)


func test_camera_follows_the_midpoint_of_the_players() -> void:
	var fx := CombatFixture.make(2, 0, StageData.DummyMode.STAND, 1, 1000)
	fx.world().camera_x = Fx.from_px(350)
	CombatFixture.place(fx.p(0), 400, 160)
	CombatFixture.place(fx.p(1), 300, 170)
	fx.tick()
	assert_int(fx.world().camera_x).is_equal(Fx.from_px(350))


func test_camera_stays_inside_the_stage() -> void:
	var fx := CombatFixture.make(1, 0, StageData.DummyMode.STAND, 1, 1000)
	fx.tick()
	assert_int(fx.world().camera_x).is_equal(Fx.from_px(192))
	fx.hold(0, 0, 1, 0)
	fx.run(700)
	assert_int(fx.world().camera_x).is_equal(Fx.from_px(1000 - 192))
	assert_int(fx.p(0).x).is_equal(fx.world().max_x)


func test_players_cannot_leave_the_view() -> void:
	var fx := CombatFixture.make(2, 0, StageData.DummyMode.STAND, 1, 1000)
	fx.hold(0, 0, 1, 0)
	fx.hold(1, 0, -1, 0)
	fx.run(400)
	var w: WorldState = fx.world()
	var half: int = CombatCtx.VIEW_HALF - fx.cfg().camera_margin
	assert_int(fx.p(0).x - fx.p(1).x).is_less_equal(half * 2)
	for f: Fighter in w.players():
		assert_int(absi(f.x - w.camera_x)).is_less_equal(half)


func test_draw_order_is_depth_then_id() -> void:
	var fx := CombatFixture.make(2, 2)
	CombatFixture.place(fx.d(0), 200, 170)
	CombatFixture.place(fx.d(1), 220, 150)
	CombatFixture.place(fx.p(0), 100, 170)
	CombatFixture.place(fx.p(1), 120, 150)
	var order := PackedInt32Array()
	FighterLayer.draw_order(fx.world(), order)
	var ids: Array[int] = []
	for i: int in order:
		ids.append(fx.world().fighters[i].id)
	assert_array(ids).is_equal([fx.d(1).id, fx.p(1).id, fx.d(0).id, fx.p(0).id])


func test_knockback_slows_with_friction() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.vx = 640
	f.stun = 20
	f.state = FighterState.HITSTUN
	var x0: int = f.x
	fx.run(15)
	assert_int(f.vx).is_equal(0)
	assert_int(f.x).is_greater(x0)


## P16: for any inputs, fighters stay on the floor and players stay inside the view.
func test_p16_fighters_stay_in_bounds() -> void:
	assert_property(
		[Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(12, 3)],
		func(seed_value: int, ticks: Array) -> String:
			var fx := CombatFixture.make(3, 3, StageData.DummyMode.ATTACK, seed_value, 640)
			var w: WorldState = fx.world()
			var half: int = CombatCtx.VIEW_HALF - fx.cfg().camera_margin
			for t: int in range(ticks.size()):
				var inputs: Dictionary = ticks[t]
				var r: TickResult = fx.sim.tick(inputs)
				for i: int in range(w.fighter_count):
					var f: Fighter = w.fighters[i]
					if f.x < w.min_x or f.x > w.max_x or f.z < w.min_z or f.z > w.max_z:
						return "tick %d: fighter %d left the floor" % [r.tick, f.id]
					if f.is_player() and absi(f.x - w.camera_x) > half:
						return "tick %d: player %d left the view" % [r.tick, f.slot]
			return "",
		"P16 bounds",
		Pbt.FIGHT_RUNS
	)
