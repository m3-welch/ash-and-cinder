extends GdUnitTestSuite
## MoveCompiler (PAT-RES-06): a valid kit compiles to the expected table, and each validation
## rule rejects a bad example with a finding that names the field.


static func _move(id: StringName, kind: MoveDef.Kind = MoveDef.Kind.LIGHT) -> MoveDef:
	var m := MoveDef.new()
	m.id = id
	m.kind = kind
	m.startup = 4
	m.active = 3
	m.recovery = 10
	m.damage = 30
	var h := HitboxDef.new()
	h.from_tick = 4
	h.to_tick = 6
	h.offset_x = 16
	h.offset_y = 20
	h.width = 18
	h.height = 12
	m.hitboxes = [h]
	return m


static func _dummy_kit() -> FighterKit:
	var k := FighterKit.new()
	k.id = &"test_dummy"
	k.is_player_kit = false
	k.can_jump = false
	k.light = _move(&"test_strike", MoveDef.Kind.ENEMY)
	return k


static func _compile(kits: Array[FighterKit]) -> PackedStringArray:
	var findings := PackedStringArray()
	MoveCompiler.compile(kits, findings)
	return findings


static func _joined(findings: PackedStringArray) -> String:
	return "\n".join(findings)


func test_valid_kit_compiles_with_its_numbers_in_fixed_point() -> void:
	var findings := PackedStringArray()
	var table: MoveTable = MoveCompiler.compile([_dummy_kit()], findings)
	assert_array(Array(findings)).is_empty()
	var k: int = table.kit_index(&"test_dummy")
	assert_int(k).is_greater_equal(0)
	var light: int = table.get_kit(k, MoveTable.KIT_LIGHT)
	assert_int(table.get_move(light, MoveTable.M_TOTAL)).is_equal(17)
	assert_int(table.row_count(light)).is_equal(1)
	assert_int(table.row(light, 0, MoveTable.R_W)).is_equal(Fx.from_px(18))
	assert_int(table.get_kit(k, MoveTable.KIT_HEAVY)).is_equal(-1)


func test_move_ids_are_numbered_in_sorted_order() -> void:
	var a: FighterKit = _dummy_kit()
	a.light.id = &"b_strike"
	var b: FighterKit = _dummy_kit()
	b.id = &"a_kit"
	b.light = _move(&"a_strike", MoveDef.Kind.ENEMY)
	var t1: MoveTable = MoveCompiler.compile([a, b], PackedStringArray())
	var t2: MoveTable = MoveCompiler.compile([b, a], PackedStringArray())
	assert_int(t1.move_index(&"a_strike")).is_equal(0)
	assert_int(t2.move_index(&"a_strike")).is_equal(0)
	assert_int(t1.kit_index(&"a_kit")).is_equal(t2.kit_index(&"a_kit"))


func test_startup_below_one_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.startup = 0
	assert_str(_joined(_compile([k]))).contains("startup must be at least 1")


func test_cancel_window_outside_the_move_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.cancel_from = 10
	k.light.cancel_to = 40
	assert_str(_joined(_compile([k]))).contains("cancel window must be inside the move")


func test_half_set_cancel_window_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.cancel_from = 10
	k.light.cancel_to = -1
	assert_str(_joined(_compile([k]))).contains("cancel_from and cancel_to")


func test_invulnerable_frames_outside_the_move_are_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.invuln_from = 0
	k.light.invuln_to = 99
	assert_str(_joined(_compile([k]))).contains("invulnerable frames must be inside")


func test_hitbox_outside_the_active_frames_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.hitboxes[0].from_tick = 2
	assert_str(_joined(_compile([k]))).contains("must be inside the active frames 4 to 6")


func test_hitbox_without_size_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light.hitboxes[0].width = 0
	assert_str(_joined(_compile([k]))).contains("must have a size above 0")


func test_duplicate_move_ids_are_rejected() -> void:
	var a: FighterKit = _dummy_kit()
	var b: FighterKit = _dummy_kit()
	b.id = &"other"
	b.light = _move(&"test_strike", MoveDef.Kind.ENEMY)
	assert_str(_joined(_compile([a, b]))).contains("is also used by")


func test_looping_light_string_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	var second: MoveDef = _move(&"test_second")
	k.light.next_in_string = second
	second.next_in_string = k.light
	assert_str(_joined(_compile([k]))).contains("the light string loops")


func test_player_kit_missing_moves_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.is_player_kit = true
	var text: String = _joined(_compile([k]))
	assert_str(text).contains("heavy is missing")
	assert_str(text).contains("super_move is missing")
	assert_str(text).not_contains("air_light is missing")
	k.can_jump = true
	assert_str(_joined(_compile([k]))).contains("air_light is missing")


func test_throw_with_a_hitbox_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.light = _move(&"test_throw", MoveDef.Kind.THROW)
	assert_str(_joined(_compile([k]))).contains("throws have no hitboxes")


func test_too_long_auto_combo_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	var combo: Array[MoveDef] = []
	for i: int in range(MoveTable.AUTO_MAX + 1):
		combo.append(k.light)
	k.auto_combo = combo
	assert_str(_joined(_compile([k]))).contains("auto_combo has more than")


func test_kit_without_health_or_size_is_rejected() -> void:
	var k: FighterKit = _dummy_kit()
	k.health = 0
	k.hurt_width = 0
	var text: String = _joined(_compile([k]))
	assert_str(text).contains("health must be above 0")
	assert_str(text).contains("hurt_width and hurt_height must be above 0")
