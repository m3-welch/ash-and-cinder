extends GdUnitTestSuite
## ActionStateMachine examples (BR-ACT, BR-DGE, BR-DEF state changes, BR-ASST-03).

const L: int = InputFrame.BTN_LIGHT
const H: int = InputFrame.BTN_HEAVY


func _move(fx: CombatFixture, id: StringName) -> int:
	return fx.moves().move_index(id)


func test_light_press_starts_the_first_light() -> void:
	var fx := CombatFixture.make(1)
	fx.tap(0, L)
	var f: Fighter = fx.p(0)
	assert_int(f.state).is_equal(FighterState.ATTACK)
	assert_int(f.move_id).is_equal(_move(fx, &"standin_light_1"))
	assert_int(f.combo_index).is_equal(1)


func test_buffered_light_continues_the_string_in_the_cancel_window() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, L)
	fx.run(2)
	fx.tap(0, L)  # move tick 3: buffered until the window opens at 7
	assert_int(f.move_id).is_equal(_move(fx, &"standin_light_1"))
	fx.run(4)
	assert_int(f.move_id).is_equal(_move(fx, &"standin_light_2"))
	assert_int(f.combo_index).is_equal(2)


func test_light_string_ends_after_three_and_resets() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, L)
	fx.run(6)
	fx.tap(0, L)
	fx.run(7)
	fx.tap(0, L)
	assert_int(f.move_id).is_equal(_move(fx, &"standin_light_3"))
	assert_int(f.combo_index).is_equal(3)
	fx.settle(f)
	fx.tap(0, L)
	assert_int(f.move_id).is_equal(_move(fx, &"standin_light_1"))


func test_press_outside_the_window_expires() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, H)  # heavy: 36 ticks, no cancel window
	fx.run(3)
	fx.tap(0, L)  # far too early to be buffered to the end
	fx.settle(f)
	assert_int(fx.count(CombatEvents.ATTACK_STARTED)).is_equal(1)


func test_heavy_in_a_light_window_becomes_the_launcher() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, L)
	fx.run(6)
	fx.tap(0, H)
	assert_int(f.move_id).is_equal(_move(fx, &"standin_launcher"))


func test_chord_during_light_start_up_becomes_a_grab_whiff() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, L)
	fx.tap(0, H)
	assert_int(f.state).is_equal(FighterState.GRAB_WHIFF)
	assert_int(fx.count(CombatEvents.WHIFFED)).is_equal(1)
	fx.run(fx.cfg().grab_whiff_ticks)
	assert_int(f.state).is_equal(FighterState.IDLE)


func test_one_air_attack_per_jump_and_landing_recovery() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, InputFrame.BTN_JUMP)
	assert_int(f.state).is_equal(FighterState.JUMP)
	fx.run(2)
	fx.tap(0, L)
	assert_int(f.state).is_equal(FighterState.AIR_ATTACK)
	fx.run(20)
	assert_int(f.state).is_equal(FighterState.JUMP)
	fx.tap(0, L)
	assert_int(f.state).is_equal(FighterState.JUMP)
	fx.tap(0, H)
	assert_int(f.state).is_equal(FighterState.JUMP)
	for i: int in range(60):
		if f.state != FighterState.JUMP:
			break
		fx.tick()
	assert_int(f.state).is_equal(FighterState.IDLE)
	assert_int(f.y).is_equal(0)


func test_air_attack_landing_has_landing_lag() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, InputFrame.BTN_JUMP)
	fx.run(18)
	fx.tap(0, H)  # air heavy: lands before it ends
	for i: int in range(40):
		if f.y == 0:
			break
		fx.tick()
	assert_int(f.state).is_equal(FighterState.IDLE)
	assert_int(f.landing_lag).is_greater(0)
	fx.tap(0, L)
	assert_int(f.state).is_equal(FighterState.IDLE)


func test_dodge_without_direction_is_a_backstep_with_cooldown() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	var x0: int = f.x
	fx.tap(0, InputFrame.BTN_DODGE)
	assert_int(f.state).is_equal(FighterState.DODGE)
	assert_int(f.dodge_dx).is_equal(-1)
	fx.settle(f)
	assert_int(f.x).is_less(x0)
	assert_int(f.dodge_cooldown).is_greater(0)
	fx.tap(0, InputFrame.BTN_DODGE)
	assert_int(f.state).is_equal(FighterState.IDLE)
	assert_int(fx.count(CombatEvents.DODGE_STARTED)).is_equal(1)


func test_dodge_is_invulnerable_after_start_up_only() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	var ctx := CombatCtx.new(fx.world(), fx.moves(), fx.cfg())
	fx.tap(0, InputFrame.BTN_DODGE)
	assert_bool(ctx.hurtbox_active(f)).is_true()
	fx.run(fx.cfg().dodge_startup)
	assert_bool(ctx.hurtbox_active(f)).is_false()
	fx.run(fx.cfg().dodge_invuln)
	assert_bool(ctx.hurtbox_active(f)).is_true()


func test_holding_defend_blocks_and_release_returns_to_idle() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.hold(0, InputFrame.BTN_DEFEND)
	fx.run(3)
	assert_int(f.state).is_equal(FighterState.BLOCK)
	fx.hold(0, 0)
	fx.tick()
	assert_int(f.state).is_equal(FighterState.IDLE)


func test_parry_window_then_recovery() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.defence_mode = FighterKit.Defence.PARRY
	fx.tap(0, InputFrame.BTN_DEFEND)
	assert_int(f.state).is_equal(FighterState.PARRY)
	fx.run(5)
	assert_int(f.state).is_equal(FighterState.PARRY)
	fx.tick()
	assert_int(f.state).is_equal(FighterState.PARRY_RECOVERY)
	fx.run(fx.cfg().parry_recovery)
	assert_int(f.state).is_equal(FighterState.IDLE)


func test_parry_window_widens_with_the_defence_assist() -> void:
	var fx := CombatFixture.make(1)
	var a := PlayerAssists.new()
	a.defence_window = 2
	fx.sim.set_player_assists(0, a)
	var f: Fighter = fx.p(0)
	f.defence_mode = FighterKit.Defence.PARRY
	fx.tap(0, InputFrame.BTN_DEFEND)
	fx.run(11)
	assert_int(f.state).is_equal(FighterState.PARRY)
	fx.tick()
	assert_int(f.state).is_equal(FighterState.PARRY_RECOVERY)


func test_super_without_meter_reports_not_ready() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.tap(0, InputFrame.BTN_SUPER)
	assert_int(f.state).is_equal(FighterState.IDLE)
	assert_int(fx.count(CombatEvents.SUPER_NOT_READY)).is_equal(1)


func test_super_cancels_a_light_from_its_first_active_frame() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.meter = 1000
	fx.tap(0, L)
	fx.run(3)
	fx.tap(0, InputFrame.BTN_SUPER)
	assert_int(f.state).is_equal(FighterState.SUPER)
	assert_int(f.meter).is_equal(0)


func test_simplified_combos_run_the_auto_combo_from_one_press() -> void:
	var fx := CombatFixture.make(1)
	var a := PlayerAssists.new()
	a.simplified_combos = true
	fx.sim.set_player_assists(0, a)
	var f: Fighter = fx.p(0)
	fx.tap(0, L)
	fx.settle(f)
	var started: Array[int] = []
	for e: SimEvent in fx.events:
		if e.type == CombatEvents.ATTACK_STARTED:
			var m: int = e.payload["move"]
			started.append(m)
	(
		assert_array(started)
		. is_equal(
			[
				_move(fx, &"standin_light_1"),
				_move(fx, &"standin_light_2"),
				_move(fx, &"standin_launcher"),
			]
		)
	)


func test_walking_turns_the_fighter() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	fx.hold(0, 0, -1, 0)
	fx.tick()
	assert_int(f.facing).is_equal(-1)
	assert_int(f.state).is_equal(FighterState.WALK)
	fx.hold(0, 0, 0, 0)
	fx.tick()
	assert_int(f.state).is_equal(FighterState.IDLE)


func test_fighter_that_cannot_dodge_sidesteps() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.can_dodge = false
	var z0: int = f.z
	fx.tap(0, InputFrame.BTN_DODGE, 0, 1)
	assert_int(f.state).is_equal(FighterState.SIDESTEP)
	fx.settle(f)
	assert_int(f.z).is_greater(z0)


func test_fighter_that_cannot_jump_ignores_jump() -> void:
	var fx := CombatFixture.make(1)
	var f: Fighter = fx.p(0)
	f.can_jump = false
	fx.tap(0, InputFrame.BTN_JUMP)
	assert_int(f.state).is_equal(FighterState.IDLE)
	assert_int(f.y).is_equal(0)
