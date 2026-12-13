extends GdUnitTestSuite
## DebugOverlay and BugReporter: absent without the playtest tag (BR-DBG-01), toggling,
## session lock, and bug report contents.

const OVERLAY: PackedScene = preload("res://core/debug/debug_overlay.tscn")

var _dir: String


func before_test() -> void:
	_dir = "user://test_tmp/debug_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(_dir)


func after_test() -> void:
	_remove_tree(_dir)
	DirAccess.remove_absolute("user://test_tmp")


func _remove_tree(path: String) -> void:
	for d: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(d))
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _overlay(enabled: int) -> DebugOverlay:
	var o: DebugOverlay = OVERLAY.instantiate()
	o.enabled_override = enabled
	o.reporter = BugReporter.new(_dir)
	return o


func test_enabled_only_with_playtest_tag_or_debug_build() -> void:
	assert_bool(DebugOverlay.enabled_for(false, false)).is_false()
	assert_bool(DebugOverlay.enabled_for(true, false)).is_true()
	assert_bool(DebugOverlay.enabled_for(false, true)).is_true()


func test_overlay_removes_itself_without_the_tag() -> void:
	var o: DebugOverlay = _overlay(0)
	add_child(o)
	await get_tree().process_frame
	assert_bool(is_instance_valid(o)).is_false()
	assert_bool(GameSession.tick_observers.is_empty()).is_true()
	assert_bool(FileAccess.file_exists(_dir.path_join(BugReporter.LOCK_FILE))).is_false()


func test_overlay_toggles_and_observes_ticks() -> void:
	var o: DebugOverlay = _overlay(1)
	add_child(o)
	assert_int(GameSession.tick_observers.size()).is_equal(1)
	assert_bool(o.overlay_visible()).is_false()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F3
	ev.pressed = true
	o._input(ev)
	assert_bool(o.overlay_visible()).is_true()
	o.free()
	assert_bool(GameSession.tick_observers.is_empty()).is_true()


func test_session_lock_detects_an_unclean_exit() -> void:
	var r := BugReporter.new(_dir)
	assert_bool(r.begin_session()).is_false()
	assert_bool(r.begin_session()).is_true()
	r.end_session()
	assert_bool(r.begin_session()).is_false()
	r.end_session()


func test_report_folder_contents() -> void:
	var r := BugReporter.new(_dir)
	var shot := Image.create(4, 4, false, Image.FORMAT_RGB8)
	var folder: String = r.write_report({"format": 1}, {"settings": {}}, shot, false, "case")
	assert_str(folder).is_equal(_dir.path_join("bug_reports/case"))
	for f: String in ["replay.json", "settings.json", "build.json", "log.txt", "screenshot.png"]:
		(
			assert_bool(FileAccess.file_exists(folder.path_join(f)))
			. override_failure_message(f)
			. is_true()
		)
	var build: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(folder.path_join("build.json"))
	)
	var info: Dictionary = build
	assert_str(str(info["version"])).is_equal("0.1.0")


func test_log_tail_keeps_the_last_lines() -> void:
	var path: String = _dir.path_join("x.log")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	for i: int in range(10):
		f.store_line("line %d" % i)
	f.close()
	var tail: PackedStringArray = BugReporter.log_tail(path, 3)
	assert_array(Array(tail)).is_equal(["line 8", "line 9", ""])


func test_launch_settings_are_parsed_and_validated() -> void:
	SettingsService.use_model(SettingsModel.new())
	assert_bool(DebugOverlay.parse_setting_value("true")).is_true()
	assert_int(DebugOverlay.parse_setting_value("75")).is_equal(75)
	assert_str(DebugOverlay.parse_setting_value("en")).is_equal("en")
	var args := PackedStringArray(["--set=rules.friendly_fire=true", "--set=no.such=1", "--other"])
	assert_int(DebugOverlay.apply_launch_settings(args)).is_equal(1)
	assert_bool(SettingsService.get_value("rules.friendly_fire")).is_true()
	SettingsService.use_model(SettingsModel.new())


func test_launch_stage_loads_only_named_stages() -> void:
	var stress: StageData = DebugOverlay.launch_stage(PackedStringArray(["--stage=u2_stress"]))
	assert_object(stress).is_not_null()
	assert_int(stress.dummy_count).is_equal(40)
	assert_object(DebugOverlay.launch_stage(PackedStringArray(["--other"]))).is_null()
	for bad: String in ["--stage=", "--stage=no_such_stage", "--stage=../config/sim_config"]:
		assert_object(DebugOverlay.launch_stage(PackedStringArray([bad]))).is_null()
