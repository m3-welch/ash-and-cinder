extends GdUnitTestSuite
## Release builds leave the debug tools out (U2 logical-components §3): the Linux Release
## preset excludes the combat debug keys and the stress stage, nothing that ships names them,
## and a release session spawns no training dummies.

const PRESETS: String = "res://export_presets.cfg"
const DEBUG_KEYS: String = "core/debug/combat_debug_keys.gd"
const STRESS_STAGE: String = "data/stages/u2_stress.tres"
const TEST_FLOOR: StageData = preload("res://data/stages/test_floor.tres")
## Folders that are never exported (the exclude filter of both presets).
const NOT_SHIPPED: Array[String] = [
	"tests/", "tools/", "addons/gdUnit4/", "aidlc-docs/", "reports/"
]


func _preset_value(preset_name: String, key: String) -> String:
	var cfg := ConfigFile.new()
	assert_int(cfg.load(PRESETS)).is_equal(OK)
	for section: String in cfg.get_sections():
		if (
			cfg.has_section_key(section, "name")
			and str(cfg.get_value(section, "name")) == preset_name
		):
			return str(cfg.get_value(section, key, ""))
	return ""


func _filters(preset_name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part: String in _preset_value(preset_name, "exclude_filter").split(","):
		out.append(part.strip_edges())
	return out


func test_release_preset_excludes_debug_keys_and_stress_stage() -> void:
	var release: PackedStringArray = _filters("Linux Release")
	assert_bool(release.has(DEBUG_KEYS)).is_true()
	assert_bool(release.has(STRESS_STAGE)).is_true()
	assert_str(_preset_value("Linux Release", "custom_features")).not_contains("playtest")


func test_playtest_preset_keeps_debug_tools() -> void:
	var playtest: PackedStringArray = _filters("Linux Playtest")
	assert_bool(playtest.has(DEBUG_KEYS)).is_false()
	assert_bool(playtest.has(STRESS_STAGE)).is_false()


func test_nothing_shipped_names_the_excluded_files() -> void:
	var found: PackedStringArray = []
	_scan("res://", found)
	(
		assert_array(Array(found))
		. override_failure_message(
			"shipped files that need a release-excluded file: %s" % ", ".join(found)
		)
		. is_empty()
	)


func _scan(dir_path: String, found: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		var rel: String = (dir_path + sub + "/").trim_prefix("res://")
		if sub.begins_with(".") or NOT_SHIPPED.has(rel):
			continue
		_scan(dir_path + sub + "/", found)
	for file: String in dir.get_files():
		var rel_file: String = (dir_path + file).trim_prefix("res://")
		if rel_file == DEBUG_KEYS or rel_file == STRESS_STAGE:
			continue
		if not (file.ends_with(".gd") or file.ends_with(".tscn") or file.ends_with(".tres")):
			continue
		var text: String = FileAccess.get_file_as_string(dir_path + file)
		var names_keys: bool = text.contains("CombatDebugKeys") or text.contains(DEBUG_KEYS)
		# main.gd loads the debug keys by path only when debug tools are on.
		if rel_file == "core/app/main.gd":
			names_keys = text.contains("CombatDebugKeys.") or text.contains(": CombatDebugKeys")
		if names_keys or text.contains(STRESS_STAGE):
			found.append(rel_file)


func test_release_session_has_no_dummies() -> void:
	assert_int(TEST_FLOOR.dummy_count).is_greater(0)
	var release: StageData = GameSession.play_stage(TEST_FLOOR, false)
	assert_int(release.dummy_count).is_equal(0)
	assert_int(TEST_FLOOR.dummy_count).is_greater(0)
	assert_object(GameSession.play_stage(TEST_FLOOR, true)).is_same(TEST_FLOOR)


func test_main_scene_has_no_debug_keys_node() -> void:
	var text: String = FileAccess.get_file_as_string("res://core/app/main.tscn")
	assert_str(text).not_contains(DEBUG_KEYS)
