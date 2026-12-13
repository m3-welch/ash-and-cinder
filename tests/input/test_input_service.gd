extends GdUnitTestSuite
## InputService reads each slot's own device only (BR-INP-06) with that slot's bindings.

var _svc: Node


func before_test() -> void:
	var script: GDScript = load("res://services/input_service.gd")
	_svc = script.new()
	add_child(_svc)


func after_test() -> void:
	_release_all()
	_svc.free()


func _press_joy(device: int, button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _press_key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _release_all() -> void:
	_press_joy(0, JOY_BUTTON_X, false)
	_press_joy(1, JOY_BUTTON_X, false)
	_press_key(KEY_J, false)
	_press_key(KEY_E, false)


func _slots() -> SlotManager:
	return _svc.get("slots")


func _sample(slot: int) -> InputFrame:
	return _svc.call("sample", slot)


func test_each_slot_reads_only_its_own_pad() -> void:
	_slots().try_join(DeviceRef.joypad(0))
	_slots().try_join(DeviceRef.joypad(1))
	_press_joy(1, JOY_BUTTON_X, true)
	assert_int(_sample(0).held).is_equal(0)
	assert_int(_sample(1).held).is_equal(InputFrame.BTN_LIGHT)


func test_keyboard_slot_uses_its_own_bindings() -> void:
	_slots().try_join(DeviceRef.keyboard())
	var kb: BindingSet = BindingSet.default_keyboard()
	kb.rebind(GameAction.LIGHT, KEY_E)
	_svc.call("apply_slot_settings", 0, kb, BindingSet.default_joypad(), false)
	_press_key(KEY_J, true)
	assert_int(_sample(0).held & InputFrame.BTN_LIGHT).is_equal(0)
	_press_key(KEY_E, true)
	assert_int(_sample(0).held & InputFrame.BTN_LIGHT).is_equal(InputFrame.BTN_LIGHT)


func test_empty_slot_gives_a_neutral_frame() -> void:
	var f: InputFrame = _sample(3)
	assert_int(f.to_packed()).is_equal(InputFrame.new().to_packed())


func test_menu_meaning_of_events() -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	var a: StringName = _svc.call("menu_action_of", e)
	assert_str(String(a)).is_equal("accept")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_ESCAPE
	k.pressed = true
	var b: StringName = _svc.call("menu_action_of", k)
	assert_str(String(b)).is_equal("pause")


func test_prompt_labels_follow_the_family_and_bindings() -> void:
	assert_str(ButtonNames.joypad_label(ButtonNames.Family.PLAYSTATION, JOY_BUTTON_A)).is_equal(
		"Cross"
	)
	assert_str(ButtonNames.joypad_label(ButtonNames.Family.NINTENDO, JOY_BUTTON_A)).is_equal("B")
	(
		assert_str(
			ButtonNames.joypad_label(
				ButtonNames.Family.STEAM_DECK, GameAction.axis_code(JOY_AXIS_TRIGGER_RIGHT)
			)
		)
		. is_equal("R2")
	)
	assert_int(ButtonNames.family_for("Steam Deck Controller")).is_equal(
		ButtonNames.Family.STEAM_DECK
	)
	assert_int(ButtonNames.family_for("DualSense Wireless Controller")).is_equal(
		ButtonNames.Family.PLAYSTATION
	)
