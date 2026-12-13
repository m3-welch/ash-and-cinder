extends GdUnitTestSuite
## Every fighter kit shipped in data/fighters/ compiles with no findings (PAT-RES-06), and the
## stand-in's frame data matches the functional design (domain-entities §3).

const FIGHTERS: String = "res://data/fighters"


static func _all_kits() -> Array[FighterKit]:
	var kits: Array[FighterKit] = []
	for folder: String in DirAccess.get_directories_at(FIGHTERS):
		var path: String = "%s/%s/kit.tres" % [FIGHTERS, folder]
		if ResourceLoader.exists(path):
			var kit: FighterKit = load(path)
			kits.append(kit)
	return kits


func test_every_kit_in_data_compiles_cleanly() -> void:
	var kits: Array[FighterKit] = _all_kits()
	assert_int(kits.size()).is_greater_equal(2)
	var findings := PackedStringArray()
	MoveCompiler.compile(kits, findings)
	assert_array(Array(findings)).is_empty()


func test_game_defs_kits_compile_cleanly() -> void:
	var findings := PackedStringArray()
	var table: MoveTable = MoveCompiler.compile(GameDefs.new().all_kits(), findings)
	assert_array(Array(findings)).is_empty()
	assert_int(table.kit_index(&"standin")).is_greater_equal(0)
	assert_int(table.kit_index(&"dummy")).is_greater_equal(0)


func test_stand_in_frame_data_matches_the_design() -> void:
	var kit: FighterKit = GameDefs.new().player_kit
	assert_int(kit.light.startup).is_equal(4)
	assert_int(kit.light.next_in_string.startup).is_equal(5)
	assert_int(kit.light.next_in_string.next_in_string.startup).is_equal(6)
	assert_int(kit.heavy.startup).is_equal(12)
	assert_bool(kit.launcher.launches).is_true()
	assert_int(kit.super_move.damage).is_greater(0)
	assert_int(kit.defence).is_equal(FighterKit.Defence.BLOCK)
	assert_int(kit.auto_combo.size()).is_equal(3)


func test_dummy_kit_is_slow_and_cannot_jump_or_dodge() -> void:
	var kit: FighterKit = GameDefs.new().dummy_kit
	assert_bool(kit.is_player_kit).is_false()
	assert_bool(kit.can_jump).is_false()
	assert_bool(kit.can_dodge).is_false()
	assert_int(kit.light.startup).is_equal(14)
