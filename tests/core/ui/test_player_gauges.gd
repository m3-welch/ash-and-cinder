extends GdUnitTestSuite
## PlayerGauges and the combat debug keys (US-11, US-36; playtest gate controls).


func test_segments_split_full_and_filling() -> void:
	assert_object(PlayerGauges.segments(0, 1000)).is_equal(Vector2i(0, 0))
	assert_object(PlayerGauges.segments(999, 1000)).is_equal(Vector2i(0, 999))
	assert_object(PlayerGauges.segments(1000, 1000)).is_equal(Vector2i(1, 0))
	assert_object(PlayerGauges.segments(2500, 1000)).is_equal(Vector2i(2, 500))
	assert_object(PlayerGauges.segments(3000, 1000)).is_equal(Vector2i(3, 0))


func test_each_player_has_its_own_corner_on_screen() -> void:
	var seen: Dictionary = {}
	for slot: int in range(4):
		var c: Vector2i = PlayerGauges.corner(slot)
		assert_bool(seen.has(c)).is_false()
		seen[c] = true
		var r := Rect2i(c, PlayerGauges.SIZE)
		assert_bool(Rect2i(Vector2i.ZERO, ScreenScale.NATIVE).encloses(r)).is_true()


func test_not_ready_shakes_only_that_players_meter() -> void:
	var fx := CombatFixture.make(2)
	var g: PlayerGauges = auto_free(PlayerGauges.new())
	g.show_state(fx.world())
	var r: TickResult = fx.sim.tick({0: InputFrame.make(0, 0, 0, InputFrame.BTN_SUPER, 0)})
	g.on_events(r)
	assert_bool(g.is_shaking(0)).is_true()
	assert_bool(g.is_shaking(1)).is_false()
	for i: int in range(PlayerGauges.SHAKE_FRAMES):
		g.show_state(fx.world())
	assert_bool(g.is_shaking(0)).is_false()


func test_gauges_only_read_the_state() -> void:
	var fx := CombatFixture.make(2, 2)
	fx.p(0).meter = 2500
	var r: TickResult = fx.sim.tick({0: InputFrame.make(0, 0, 0, InputFrame.BTN_TEAM, 0)})
	var hash_before: int = fx.sim.state_hash()
	var g: PlayerGauges = auto_free(PlayerGauges.new())
	add_child(g)
	g.show_state(fx.world())
	g.on_events(r)
	await get_tree().process_frame
	assert_int(fx.sim.state_hash()).is_equal(hash_before)


func test_debug_notice_describes_the_new_defence_mode() -> void:
	var fx := CombatFixture.make(1)
	fx.sim.queue_debug(GameSimulation.CMD_CYCLE_DEFENCE, 0)
	fx.tick()
	var e: SimEvent = fx.last(CombatEvents.DEBUG_APPLIED)
	var text: String = CombatDebugKeys.describe(fx.world(), e.payload)
	var parry: String = Loc.t("debug.defence.parry")
	assert_str(text).is_equal(Loc.t("debug.defence", {"n": 1, "mode": parry}))


func test_debug_notice_for_dummy_mode_and_count() -> void:
	var fx := CombatFixture.make(1, 2)
	fx.sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_MODE)
	fx.tick()
	var mode: SimEvent = fx.last(CombatEvents.DEBUG_APPLIED)
	assert_str(CombatDebugKeys.describe(fx.world(), mode.payload)).is_equal(
		Loc.t("debug.dummy_mode", {"mode": Loc.t("debug.dummy.block")})
	)
	fx.sim.queue_debug(GameSimulation.CMD_CYCLE_DUMMY_COUNT)
	fx.tick()
	var count: SimEvent = fx.last(CombatEvents.DEBUG_APPLIED)
	assert_str(CombatDebugKeys.describe(fx.world(), count.payload)).is_equal(
		Loc.t("debug.dummies", {"count": 3})
	)


func test_dummy_mode_letters_are_translated() -> void:
	for key: String in FighterLayer.MODE_KEYS:
		assert_str(Loc.t(key)).is_not_equal(key)
	for key: String in CombatDebugKeys.MODE_KEYS:
		assert_str(Loc.t(key)).is_not_equal(key)
