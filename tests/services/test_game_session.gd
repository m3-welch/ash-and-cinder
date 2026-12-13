extends GdUnitTestSuite
## GameSession: joining, ticking only while playing, pause and disconnect handling, and rule
## settings reaching the simulation on the next tick (BR-LOOP, BR-FLOW, BR-SET-04).

var _gs: Node
var _kb: DeviceRef = DeviceRef.keyboard()
var _pad0: DeviceRef = DeviceRef.joypad(0)
var _pad1: DeviceRef = DeviceRef.joypad(1)


func before_test() -> void:
	SettingsService.use_model(SettingsModel.new())
	SettingsService.save_writer = Callable()
	InputService.slots.clear()
	var script: GDScript = load("res://services/game_session.gd")
	_gs = script.new()
	add_child(_gs)
	_gs.call("boot")


func after_test() -> void:
	InputService.slots.clear()
	SettingsService.use_model(SettingsModel.new())
	_gs.free()


func _event(dev: DeviceRef, action: StringName) -> void:
	_gs.call("handle_menu_event", dev, action)


func _state() -> AppFlow.State:
	var f: AppFlow = _gs.get("flow")
	return f.state


func _sim() -> GameSimulation:
	return _gs.get("sim")


func _to_playing() -> void:
	_event(_kb, InputService.MENU_ACCEPT)
	_event(_pad0, InputService.MENU_ACCEPT)
	_event(_kb, InputService.MENU_ACCEPT)


func test_boot_shows_the_title() -> void:
	assert_int(_state()).is_equal(AppFlow.State.TITLE)


func test_title_then_join_then_play() -> void:
	_event(_kb, InputService.MENU_ACCEPT)
	assert_int(_state()).is_equal(AppFlow.State.JOIN)
	assert_int(InputService.slots.slot_of(_kb)).is_equal(0)
	_event(_pad0, InputService.MENU_ACCEPT)
	assert_int(InputService.slots.slot_of(_pad0)).is_equal(1)
	_event(_pad0, InputService.MENU_PAUSE)
	assert_int(_state()).is_equal(AppFlow.State.PLAYING)
	assert_object(_sim()).is_not_null()


func test_ticks_only_while_playing() -> void:
	_gs.call("_physics_process", 1.0 / 60.0)
	_to_playing()
	_gs.call("_physics_process", 1.0 / 60.0)
	_gs.call("_physics_process", 1.0 / 60.0)
	assert_int(_sim().get_state().tick).is_equal(2)
	_event(_kb, InputService.MENU_PAUSE)
	assert_int(_state()).is_equal(AppFlow.State.PAUSED)
	_gs.call("_physics_process", 1.0 / 60.0)
	assert_int(_sim().get_state().tick).is_equal(2)
	_event(_kb, InputService.MENU_PAUSE)
	assert_int(_state()).is_equal(AppFlow.State.PLAYING)


func test_each_joined_player_gets_a_box() -> void:
	_to_playing()
	_gs.call("step_tick")
	assert_int(_sim().get_state().players().size()).is_equal(2)


func test_disconnect_pauses_and_needs_a_controller_to_resume() -> void:
	_to_playing()
	InputService.slots.disconnect_joypad(0)
	_gs.call("_on_slot_disconnected", 1)
	assert_int(_state()).is_equal(AppFlow.State.PAUSED)
	var f: AppFlow = _gs.get("flow")
	assert_int(f.pause_reason).is_equal(AppFlow.PauseReason.DISCONNECT)
	_event(_kb, InputService.MENU_ACCEPT)
	assert_int(_state()).is_equal(AppFlow.State.PAUSED)
	_event(_pad1, InputService.MENU_ACCEPT)
	assert_int(InputService.slots.slot_of(_pad1)).is_equal(1)
	assert_int(_state()).is_equal(AppFlow.State.PAUSED)
	_event(_kb, InputService.MENU_ACCEPT)
	assert_int(_state()).is_equal(AppFlow.State.PLAYING)


func test_quit_from_the_pause_menu() -> void:
	_to_playing()
	_event(_kb, InputService.MENU_PAUSE)
	_event(_kb, InputService.MENU_DOWN)
	_event(_kb, InputService.MENU_ACCEPT)
	assert_int(_state()).is_equal(AppFlow.State.TITLE)
	assert_object(_sim()).is_null()
	assert_array(InputService.slots.active_slots()).is_empty()


func test_pause_menu_has_three_lines_that_wrap() -> void:
	var gs: GDScript = _gs.get_script()
	var resume: int = gs.get("PAUSE_RESUME")
	var quit: int = gs.get("PAUSE_QUIT")
	var desktop: int = gs.get("PAUSE_DESKTOP")
	assert_int(gs.call("next_pause_selection", resume, 1, true)).is_equal(quit)
	assert_int(gs.call("next_pause_selection", quit, 1, true)).is_equal(desktop)
	assert_int(gs.call("next_pause_selection", desktop, 1, true)).is_equal(resume)
	assert_int(gs.call("next_pause_selection", resume, -1, true)).is_equal(desktop)
	# Without Resume (a controller is missing), only the two quit lines are offered.
	assert_int(gs.call("next_pause_selection", resume, 1, false)).is_equal(desktop)
	assert_int(gs.call("next_pause_selection", desktop, 1, false)).is_equal(quit)
	assert_int(gs.call("next_pause_selection", quit, -1, false)).is_equal(desktop)


func test_pause_menu_moves_to_quit_to_desktop() -> void:
	_to_playing()
	_event(_kb, InputService.MENU_PAUSE)
	_event(_kb, InputService.MENU_DOWN)
	_event(_kb, InputService.MENU_DOWN)
	var desktop: int = _gs.get("PAUSE_DESKTOP")
	assert_int(_gs.get("pause_selection")).is_equal(desktop)
	_event(_kb, InputService.MENU_UP)
	_event(_kb, InputService.MENU_UP)
	_event(_kb, InputService.MENU_ACCEPT)
	assert_int(_state()).is_equal(AppFlow.State.PLAYING)


func test_rule_settings_reach_the_sim_for_the_next_tick() -> void:
	_to_playing()
	assert_bool(_sim().get_state().friendly_fire).is_false()
	SettingsService.set_value("rules.friendly_fire", true)
	assert_bool(_sim().get_state().friendly_fire).is_true()
	SettingsService.set_value("slot1.assist.damage_taken", "REDUCED")
	assert_int(_sim().get_state().assists[1].damage_taken_pct).is_equal(75)


func test_per_slot_bindings_reach_the_input_service() -> void:
	SettingsService.rebind(0, GameAction.KIND_KEYBOARD, GameAction.LIGHT, KEY_E)
	assert_int(InputService.bindings_for(0).input_for(GameAction.LIGHT)).is_equal(KEY_E)


func test_tick_rate_and_catch_up_cap_are_set() -> void:
	assert_int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")).is_equal(60)
	assert_int(ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame")).is_equal(
		4
	)
