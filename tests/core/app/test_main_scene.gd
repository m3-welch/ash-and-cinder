extends GdUnitTestSuite
## Scene smoke test: boot to the title, join a keyboard and a pad, move, pause and resume.

const MAIN: PackedScene = preload("res://core/app/main.tscn")

var _main: Node
var _kb: DeviceRef = DeviceRef.keyboard()
var _pad: DeviceRef = DeviceRef.joypad(0, "", "Test Pad")


func before_test() -> void:
	SaveService.fs = FakeSaveFs.new()
	SettingsService.use_model(SettingsModel.new())
	InputService.slots.clear()
	_main = MAIN.instantiate()
	add_child(_main)


func after_test() -> void:
	if GameSession.flow.state == AppFlow.State.PAUSED:
		GameSession.quit_to_title()
	elif GameSession.flow.state == AppFlow.State.PLAYING:
		GameSession.pause(0)
		GameSession.quit_to_title()
	_main.free()
	SettingsService.save_writer = Callable()
	SettingsService.use_model(SettingsModel.new())
	SaveService.fs = SaveFs.new()
	InputService.slots.clear()


func _shell() -> ShellUi:
	return _main.get_node("ScreenRoot/ShellUi")


func test_boot_join_move_pause() -> void:
	assert_int(GameSession.flow.state).is_equal(AppFlow.State.TITLE)
	assert_str(_shell().visible_panel()).is_equal(ShellUi.PANEL_TITLE)
	GameSession.handle_menu_event(_kb, InputService.MENU_ACCEPT)
	GameSession.handle_menu_event(_pad, InputService.MENU_ACCEPT)
	assert_str(_shell().visible_panel()).is_equal(ShellUi.PANEL_JOIN)
	assert_str(_shell().join_slot_text(0)).contains(Loc.t("device.keyboard"))
	assert_str(_shell().join_slot_text(1)).contains("Test Pad")
	GameSession.handle_menu_event(_kb, InputService.MENU_ACCEPT)
	assert_int(GameSession.flow.state).is_equal(AppFlow.State.PLAYING)
	assert_str(_shell().visible_panel()).is_equal(ShellUi.PANEL_NONE)
	# Move player 1 right by pressing the bound key, then run ticks.
	GameSession.step_tick()
	var box: Fighter = GameSession.sim.get_state().player(0)
	var start_x: int = box.x
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_D
	ev.keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	for i: int in range(10):
		GameSession.step_tick()
	var up := InputEventKey.new()
	up.physical_keycode = KEY_D
	up.keycode = KEY_D
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	assert_int(box.x).is_greater(start_x)
	await get_tree().process_frame
	var fighters: FighterLayer = _main.get_node(
		"ScreenRoot/GameArea/GameViewport/WorldRoot/CameraView/FighterLayer"
	)
	assert_object(fighters.state).is_same(GameSession.sim.get_state())
	GameSession.handle_menu_event(_pad, InputService.MENU_PAUSE)
	assert_str(_shell().visible_panel()).is_equal(ShellUi.PANEL_PAUSE)
	GameSession.handle_menu_event(_pad, InputService.MENU_ACCEPT)
	assert_int(GameSession.flow.state).is_equal(AppFlow.State.PLAYING)


func test_second_keyboard_is_refused_with_a_message() -> void:
	GameSession.handle_menu_event(_kb, InputService.MENU_ACCEPT)
	GameSession.join_refused.emit(_kb, SlotManager.JoinResult.REFUSED_KEYBOARD)
	assert_str(_shell().join_message()).is_equal(Loc.t("join.keyboard_taken"))


func test_save_notice_shows_on_the_title() -> void:
	_shell().set_notice(SaveLoadResult.NOTICE_DAMAGED)
	assert_str(_shell().notice_text()).is_equal(Loc.t("notice.save_damaged"))


func test_scaler_sizes_the_game_area() -> void:
	var root: ScreenScaler = _main.get_node("ScreenRoot")
	root.apply_window(Vector2i(1280, 800))
	var area: SubViewportContainer = _main.get_node("ScreenRoot/GameArea")
	assert_vector(area.position).is_equal(Vector2(64, 76))
	assert_vector(area.size).is_equal(Vector2(1152, 648))
	assert_int(area.stretch_shrink).is_equal(3)
	var vp: SubViewport = area.get_node("GameViewport")
	assert_vector(Vector2(vp.size)).is_equal(Vector2(384, 216))
