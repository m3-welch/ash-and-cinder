extends PbtTestSuite
## Settings: schema and defaults, validation (BR-SET-01, P6), per-slot keys (BR-SET-02),
## rule settings (BR-SET-04) and debounced saving (BR-SAVE-05).

var _svc: Node
var _writes: int = 0


func before_test() -> void:
	var script: GDScript = load("res://services/settings_service.gd")
	_svc = script.new()
	add_child(_svc)
	_writes = 0
	_svc.set("save_writer", func() -> void: _writes += 1)


func after_test() -> void:
	_svc.set("save_writer", Callable())
	_svc.free()


func test_schema_has_the_21_designed_settings() -> void:
	assert_int(SettingsSchema.ENTRIES.size()).is_equal(21)
	# 15 global keys + 6 per-slot keys for each of 4 slots.
	assert_int(SettingsSchema.all_keys().size()).is_equal(15 + 6 * 4)


func test_defaults() -> void:
	var m := SettingsModel.new()
	assert_int(m.get_value("audio.master")).is_equal(80)
	assert_str(m.get_value("content.blood")).is_equal("FULL")
	assert_bool(m.get_value("rules.friendly_fire")).is_false()
	assert_bool(m.get_value("slot3.hold_to_mash")).is_false()
	var kb: BindingSet = m.get_value("slot0.bindings.keyboard")
	assert_bool(kb.equals(BindingSet.default_keyboard())).is_true()


func test_invalid_values_are_refused_and_change_nothing() -> void:
	var m := SettingsModel.new()
	assert_bool(m.set_value("audio.master", 101)).is_false()
	assert_bool(m.set_value("audio.master", 50.0)).is_false()
	assert_bool(m.set_value("content.blood", "SOME")).is_false()
	assert_bool(m.set_value("slot4.hold_to_mash", true)).is_false()
	assert_bool(m.set_value("nope", 1)).is_false()
	assert_int(m.get_value("audio.master")).is_equal(80)
	assert_bool(m.set_value("audio.master", 0)).is_true()
	assert_int(m.get_value("audio.master")).is_equal(0)


func test_per_slot_settings_are_independent() -> void:
	var m := SettingsModel.new()
	m.set_value("slot1.hold_to_mash", true)
	m.set_value("slot2.assist.damage_taken", "LOW")
	assert_bool(m.slot_bool(0, "hold_to_mash")).is_false()
	assert_bool(m.slot_bool(1, "hold_to_mash")).is_true()
	assert_int(m.player_assists(2).damage_taken_pct).is_equal(50)
	assert_int(m.player_assists(1).damage_taken_pct).is_equal(100)


func test_rebind_through_the_model_is_per_slot() -> void:
	var m := SettingsModel.new()
	var r: RebindResult = m.rebind(1, GameAction.KIND_JOYPAD, GameAction.JUMP, JOY_BUTTON_X)
	assert_int(r.status).is_equal(RebindResult.Status.SWAPPED)
	assert_int(m.bindings(1, GameAction.KIND_JOYPAD).input_for(GameAction.JUMP)).is_equal(
		JOY_BUTTON_X
	)
	assert_int(m.bindings(0, GameAction.KIND_JOYPAD).input_for(GameAction.JUMP)).is_equal(
		JOY_BUTTON_A
	)


func test_save_form_round_trip_through_json() -> void:
	var m := SettingsModel.new()
	m.set_value("audio.sfx", 33)
	m.rebind(0, GameAction.KIND_KEYBOARD, GameAction.LIGHT, KEY_E)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(m.to_data()))
	var fixes: Array = []
	var n: SettingsModel = SettingsModel.from_data(parsed, fixes)
	assert_bool(n.equals(m)).is_true()
	assert_array(fixes).is_equal([0])


func test_bad_saved_values_fall_back_one_by_one() -> void:
	var d: Dictionary = SettingsModel.new().to_data()
	d["audio.master"] = 999
	d["access.flash"] = 40
	d.erase("locale")
	d["slot0.bindings.joypad"] = {"light": 1}
	var fixes: Array = []
	var m: SettingsModel = SettingsModel.from_data(d, fixes)
	assert_int(m.get_value("audio.master")).is_equal(80)
	assert_int(m.get_value("access.flash")).is_equal(40)
	assert_str(m.get_value("locale")).is_equal("en")
	assert_array(fixes).is_equal([3])


func test_service_emits_changes_and_debounces_writes() -> void:
	var seen: Array = []
	_svc.connect("setting_changed", func(key: String, _v: Variant) -> void: seen.append(key))
	assert_bool(_svc.call("set_value", "audio.music", 10)).is_true()
	assert_bool(_svc.call("set_value", "audio.music", 999)).is_false()
	_svc.call("set_value", "audio.music", 20)
	assert_array(seen).is_equal(["audio.music", "audio.music"])
	# The debounce clock starts "ready", so the first write happens on the next advance.
	_svc.call("advance", 0.0)
	assert_int(_writes).is_equal(1)
	_svc.call("set_value", "audio.music", 30)
	_svc.call("advance", 0.5)
	assert_int(_writes).is_equal(1)
	_svc.call("advance", 0.6)
	assert_int(_writes).is_equal(2)
	_svc.call("advance", 5.0)
	assert_int(_writes).is_equal(2)
	_svc.call("set_value", "audio.music", 40)
	_svc.call("flush")
	assert_int(_writes).is_equal(3)


func test_rule_settings_are_flagged_for_the_simulation() -> void:
	assert_bool(SettingsSchema.is_rule("rules.friendly_fire")).is_true()
	assert_bool(SettingsSchema.is_rule("access.hitstop")).is_true()
	(
		assert_bool(SettingsSchema.is_rule(SettingsSchema.name_of("slot2.assist.damage_taken")))
		. is_true()
	)
	assert_bool(SettingsSchema.is_rule("audio.master")).is_false()


## P6: after any sequence of set_value calls, every stored value is valid, and a call
## returns true exactly when the value was accepted.
func test_p6_values_always_stay_valid() -> void:
	assert_property(
		[Gen.array_of(SettingsGen.request(), 1, 30)],
		func(reqs: Array) -> String:
			var m := SettingsModel.new()
			for r: Array in reqs:
				var key: String = r[0]
				var ok: bool = m.set_value(key, r[1])
				if ok != SettingsSchema.is_valid(key, r[1]):
					return "set_value(%s, %s) returned %s" % [key, str(r[1]), ok]
				for k: String in SettingsSchema.all_keys():
					if not SettingsSchema.is_valid(k, m.get_value(k)):
						return "%s became invalid: %s" % [k, str(m.get_value(k))]
			return "",
		"P6 settings validity"
	)
