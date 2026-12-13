extends PbtTestSuite
## BindingSet: default layouts (BR-INP-09), swap on conflict (BR-INP-05), fixed pause
## (BR-INP-07), save form, and the P7 invariants.


func test_default_joypad_layout_matches_the_design() -> void:
	var b: BindingSet = BindingSet.default_joypad()
	assert_bool(b.is_valid()).is_true()
	assert_int(b.input_for(GameAction.JUMP)).is_equal(JOY_BUTTON_A)
	assert_int(b.input_for(GameAction.LIGHT)).is_equal(JOY_BUTTON_X)
	assert_int(b.input_for(GameAction.HEAVY)).is_equal(JOY_BUTTON_Y)
	assert_int(b.input_for(GameAction.DODGE)).is_equal(JOY_BUTTON_B)
	assert_int(b.input_for(GameAction.SUPER)).is_equal(JOY_BUTTON_RIGHT_SHOULDER)
	assert_int(b.input_for(GameAction.DEFEND)).is_equal(JOY_BUTTON_LEFT_SHOULDER)
	assert_int(b.input_for(GameAction.TEAM)).is_equal(GameAction.axis_code(JOY_AXIS_TRIGGER_RIGHT))
	assert_int(b.input_for(GameAction.PAUSE)).is_equal(JOY_BUTTON_START)


func test_default_keyboard_layout_matches_the_design() -> void:
	var b: BindingSet = BindingSet.default_keyboard()
	assert_bool(b.is_valid()).is_true()
	var expected: Dictionary = {
		GameAction.MOVE_UP: KEY_W,
		GameAction.MOVE_LEFT: KEY_A,
		GameAction.MOVE_DOWN: KEY_S,
		GameAction.MOVE_RIGHT: KEY_D,
		GameAction.JUMP: KEY_SPACE,
		GameAction.LIGHT: KEY_J,
		GameAction.HEAVY: KEY_K,
		GameAction.DODGE: KEY_L,
		GameAction.SUPER: KEY_I,
		GameAction.DEFEND: KEY_U,
		GameAction.TEAM: KEY_O,
		GameAction.PAUSE: KEY_ESCAPE,
	}
	for action: int in expected:
		assert_int(b.input_for(action)).is_equal(expected[action])


func test_rebind_to_a_used_input_swaps() -> void:
	var b: BindingSet = BindingSet.default_keyboard()
	var r: RebindResult = b.rebind(GameAction.LIGHT, KEY_K)
	assert_int(r.status).is_equal(RebindResult.Status.SWAPPED)
	assert_int(r.other_action).is_equal(GameAction.HEAVY)
	assert_int(b.input_for(GameAction.LIGHT)).is_equal(KEY_K)
	assert_int(b.input_for(GameAction.HEAVY)).is_equal(KEY_J)
	assert_bool(b.is_valid()).is_true()


func test_rebind_to_a_free_input() -> void:
	var b: BindingSet = BindingSet.default_joypad()
	var r: RebindResult = b.rebind(GameAction.TEAM, JOY_BUTTON_RIGHT_STICK)
	assert_int(r.status).is_equal(RebindResult.Status.OK)
	assert_int(b.input_for(GameAction.TEAM)).is_equal(JOY_BUTTON_RIGHT_STICK)


func test_pause_and_its_input_are_fixed() -> void:
	var b: BindingSet = BindingSet.default_joypad()
	assert_int(b.rebind(GameAction.PAUSE, JOY_BUTTON_BACK).status).is_equal(
		RebindResult.Status.REFUSED_FIXED
	)
	assert_int(b.rebind(GameAction.LIGHT, JOY_BUTTON_START).status).is_equal(
		RebindResult.Status.REFUSED_FIXED
	)
	assert_bool(b.equals(BindingSet.default_joypad())).is_true()


func test_invalid_inputs_are_refused() -> void:
	var b: BindingSet = BindingSet.default_joypad()
	assert_int(b.rebind(GameAction.LIGHT, 999).status).is_equal(RebindResult.Status.REFUSED_INVALID)
	assert_int(b.rebind(GameAction.LIGHT, GameAction.axis_code(JOY_AXIS_LEFT_X)).status).is_equal(
		RebindResult.Status.REFUSED_INVALID
	)


func test_save_form_round_trips_and_accepts_json_numbers() -> void:
	var b: BindingSet = BindingSet.default_keyboard()
	b.rebind(GameAction.JUMP, KEY_E)
	var parsed: Variant = JSON.parse_string(JSON.stringify(b.to_data()))
	var c: BindingSet = BindingSet.from_data(GameAction.KIND_KEYBOARD, parsed)
	assert_object(c).is_not_null()
	assert_bool(c.equals(b)).is_true()


func test_broken_save_form_is_rejected() -> void:
	var d: Dictionary = BindingSet.default_keyboard().to_data()
	d["light"] = d["heavy"]
	assert_object(BindingSet.from_data(GameAction.KIND_KEYBOARD, d)).is_null()
	assert_object(BindingSet.from_data(GameAction.KIND_KEYBOARD, "nope")).is_null()
	var e: Dictionary = BindingSet.default_keyboard().to_data()
	e.erase("team")
	assert_object(BindingSet.from_data(GameAction.KIND_KEYBOARD, e)).is_null()


## P7 (stateful): after any sequence of rebinds, the invariants hold after every step, and
## each result matches what a simple model of the set expects.
func test_p7_rebind_sequences_keep_the_invariants() -> void:
	assert_property(
		[RebindGen.device_kind(), RebindGen.requests(40)],
		func(kind: int, reqs: Array) -> String:
			var b: BindingSet = BindingSet.default_for(kind)
			for r: Array in reqs:
				var action: int = r[0]
				var index: int = r[1]
				var code: int = RebindGen.code_for(kind, index)
				var prev: BindingSet = b.copy()
				var res: RebindResult = b.rebind(action, code)
				if not b.is_valid():
					return "invariants broken after rebind %d -> %d" % [action, code]
				if res.changed() and b.input_for(action) != code:
					return "action %d not bound to %d" % [action, code]
				if res.status == RebindResult.Status.SWAPPED:
					if b.input_for(res.other_action) != prev.input_for(action):
						return "swap did not move the old input"
				if not res.changed() and not b.equals(prev):
					return "refused rebind changed the set"
			return "",
		"P7 rebind invariants"
	)
