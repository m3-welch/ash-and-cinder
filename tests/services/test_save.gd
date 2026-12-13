extends PbtTestSuite
## Saving and loading (BR-SAVE-01 to 09, U1-NFR-REL-01, REL-02, REL-05, PRF-09) and the
## properties P1 to P3.

const PATH: String = "mem://profile.save"

const SAVE_SERVICE_SCRIPT: GDScript = preload("res://services/save_service.gd")

var _svc: Node
var _fs: FakeSaveFs


func before_test() -> void:
	var script: GDScript = SAVE_SERVICE_SCRIPT
	_svc = script.new()
	_fs = FakeSaveFs.new()
	_svc.set("fs", _fs)
	_svc.set("dir_path", "mem://")
	add_child(_svc)


func after_test() -> void:
	_svc.free()


func _load() -> SaveLoadResult:
	return _svc.call("load_profile")


func _save(p: ProfileData) -> Error:
	return _svc.call("save_profile", p)


func _custom_profile() -> ProfileData:
	var p := ProfileData.new()
	p.settings.set_value("audio.master", 12)
	p.settings.rebind(2, GameAction.KIND_JOYPAD, GameAction.LIGHT, JOY_BUTTON_LEFT_STICK)
	return p


func test_envelope_format() -> void:
	var text: String = SaveCodec.encode(ProfileData.defaults()).get_string_from_utf8()
	assert_str(text).starts_with('{"magic":"ASHC","format_version":1,"checksum":"')
	var root: Dictionary = JSON.parse_string(text)
	assert_str(root["checksum"]).has_length(64)
	assert_bool(root["data"] is Dictionary).is_true()


func test_missing_profile_loads_defaults_without_notice() -> void:
	var r: SaveLoadResult = _load()
	assert_int(r.status).is_equal(SaveLoadResult.Status.MISSING)
	assert_str(r.notice_key).is_empty()
	assert_bool(r.profile.equals(ProfileData.defaults())).is_true()


func test_saved_profile_loads_back() -> void:
	assert_int(_save(_custom_profile())).is_equal(OK)
	var r: SaveLoadResult = _load()
	assert_int(r.status).is_equal(SaveLoadResult.Status.OK)
	assert_bool(r.profile.equals(_custom_profile())).is_true()


func test_damaged_profile_is_kept_and_backup_is_used() -> void:
	_save(ProfileData.defaults())
	_save(_custom_profile())
	var bytes: PackedByteArray = _fs.files[PATH]
	bytes[bytes.size() - 5] = 0x21
	_fs.files[PATH] = bytes
	var r: SaveLoadResult = _load()
	assert_int(r.status).is_equal(SaveLoadResult.Status.DAMAGED)
	assert_str(r.notice_key).is_equal(SaveLoadResult.NOTICE_DAMAGED)
	assert_bool(r.from_backup).is_true()
	assert_bool(r.profile.equals(ProfileData.defaults())).is_true()
	assert_bool(_fs.files.has(PATH + ".damaged")).is_true()
	var kept: PackedByteArray = _fs.files[PATH + ".damaged"]
	assert_bool(kept == bytes).is_true()


func test_damaged_profile_without_backup_loads_defaults() -> void:
	_fs.files[PATH] = "not a save".to_utf8_buffer()
	var r: SaveLoadResult = _load()
	assert_int(r.status).is_equal(SaveLoadResult.Status.DAMAGED)
	assert_bool(r.from_backup).is_false()
	assert_bool(r.profile.equals(ProfileData.defaults())).is_true()


func test_newer_version_is_never_loaded() -> void:
	var data_text: String = JSON.stringify(_custom_profile().to_dict(), "", true)
	var text: String = (
		'{"magic":"ASHC","format_version":2,"checksum":"%s","data":%s}'
		% [data_text.sha256_text(), data_text]
	)
	_fs.files[PATH] = text.to_utf8_buffer()
	var r: SaveLoadResult = _load()
	assert_int(r.status).is_equal(SaveLoadResult.Status.TOO_NEW)
	assert_str(r.notice_key).is_equal(SaveLoadResult.NOTICE_TOO_NEW)
	assert_bool(r.profile.equals(ProfileData.defaults())).is_true()
	assert_bool(_fs.files.has(PATH + ".damaged")).is_true()


func test_older_version_is_migrated_step_by_step() -> void:
	# A pretend version 0 that stored the master volume under another key.
	var old: Dictionary = _custom_profile().to_dict()
	var s: Dictionary = old["settings"]
	s["volume"] = s["audio.master"]
	s.erase("audio.master")
	var data_text: String = JSON.stringify(old, "", true)
	var text: String = (
		'{"magic":"ASHC","format_version":0,"checksum":"%s","data":%s}'
		% [data_text.sha256_text(), data_text]
	)
	var v0_to_v1: Callable = func(d: Dictionary) -> Dictionary:
		var st: Dictionary = d["settings"]
		st["audio.master"] = st["volume"]
		st.erase("volume")
		return d
	var r: SaveLoadResult = SaveCodec.decode(text.to_utf8_buffer(), {0: v0_to_v1}, 1)
	# Version 0 is below the first real version, so the codec treats it as damaged...
	assert_int(r.status).is_equal(SaveLoadResult.Status.DAMAGED)
	# ...but the same migration chain works between real versions (1 -> 2 here).
	var text2: String = text.replace('"format_version":0', '"format_version":1')
	var r2: SaveLoadResult = SaveCodec.decode(text2.to_utf8_buffer(), {1: v0_to_v1}, 2)
	assert_int(r2.status).is_equal(SaveLoadResult.Status.OK)
	assert_int(r2.profile.settings.get_value("audio.master")).is_equal(12)


func test_missing_migration_is_damaged() -> void:
	var text: String = SaveCodec.encode(ProfileData.defaults()).get_string_from_utf8()
	var r: SaveLoadResult = SaveCodec.decode(text.to_utf8_buffer(), {}, 3)
	assert_int(r.status).is_equal(SaveLoadResult.Status.DAMAGED)


func test_failure_at_each_write_step_keeps_the_old_file() -> void:
	for step: String in ["write", "copy", "rename"]:
		_fs.files.clear()
		_fs.fail_on = ""
		_save(ProfileData.defaults())
		var old: PackedByteArray = _fs.files[PATH]
		_fs.fail_on = step
		var notices: Array = []
		var on_notice: Callable = func(key: String) -> void: notices.append(key)
		_svc.connect("notice", on_notice)
		assert_int(_save(_custom_profile())).is_not_equal(OK)
		_svc.disconnect("notice", on_notice)
		var now: PackedByteArray = _fs.files[PATH]
		assert_bool(now == old).is_true()
		assert_bool(_fs.files.has(PATH + ".tmp")).is_false()
		assert_array(notices).is_equal([SaveLoadResult.NOTICE_WRITE_FAILED])
	_fs.fail_on = ""
	assert_int(_save(_custom_profile())).is_equal(OK)
	assert_bool(_load().profile.equals(_custom_profile())).is_true()


func test_real_files_save_under_50_ms() -> void:
	var script: GDScript = SAVE_SERVICE_SCRIPT
	var svc: Node = script.new()
	svc.set("dir_path", "user://test_save_%d" % Time.get_ticks_usec())
	add_child(svc)
	var start: int = Time.get_ticks_usec()
	var err: Error = svc.call("save_profile", _custom_profile())
	var elapsed: int = Time.get_ticks_usec() - start
	var r: SaveLoadResult = svc.call("load_profile")
	var dir: String = svc.get("dir_path")
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	svc.free()
	assert_int(err).is_equal(OK)
	assert_int(r.status).is_equal(SaveLoadResult.Status.OK)
	assert_int(elapsed).is_less(50000)


func test_invalid_utf8_is_rejected_quietly() -> void:
	assert_bool(SaveCodec.is_valid_utf8(PackedByteArray([0x41, 0xC3, 0xA9]))).is_true()
	assert_bool(SaveCodec.is_valid_utf8(PackedByteArray([0x41, 0xC3]))).is_false()
	assert_bool(SaveCodec.is_valid_utf8(PackedByteArray([0xFF]))).is_false()
	assert_bool(SaveCodec.is_valid_utf8(PackedByteArray([0xED, 0xA0, 0x80]))).is_false()


## P1 (PBT-02): decode(encode(p)) == p for any valid profile.
func test_p1_encode_decode_round_trip() -> void:
	assert_property(
		[ProfileGen.profile()],
		func(p: ProfileData) -> String:
			var r: SaveLoadResult = SaveCodec.decode(SaveCodec.encode(p))
			if r.status != SaveLoadResult.Status.OK:
				return "status %d (%s)" % [r.status, r.reason]
			if r.repaired_values != 0:
				return "%d values repaired" % r.repaired_values
			return "" if r.profile.equals(p) else "profile changed",
		"P1 save round-trip",
		50
	)


## P2 (PBT-03): any single-byte damage is rejected (never loads changed data, never crashes).
func test_p2_single_byte_damage_is_rejected() -> void:
	assert_property(
		[ProfileGen.profile(), DamageGen.single_byte()],
		func(p: ProfileData, damage: Array) -> String:
			var bytes: PackedByteArray = DamageGen.apply(SaveCodec.encode(p), damage)
			var r: SaveLoadResult = SaveCodec.decode(bytes)
			if r.status == SaveLoadResult.Status.OK:
				return "damaged file loaded as OK"
			if not r.profile.equals(ProfileData.defaults()):
				return "damaged file produced non-default data"
			return "",
		"P2 byte damage"
	)


## P3: decoding a current-version file needs no migration and changes nothing; a chain of
## migrations from an older version always ends with a valid profile.
func test_p3_migration_is_identity_for_current_and_valid_for_older() -> void:
	var identity: Callable = func(d: Dictionary) -> Dictionary: return d
	assert_property(
		[ProfileGen.profile(), Gen.int_range(1, 4)],
		func(p: ProfileData, steps: int) -> String:
			var bytes: PackedByteArray = SaveCodec.encode(p)
			var same: SaveLoadResult = SaveCodec.decode(bytes)
			if not same.profile.equals(p):
				return "current version changed on load"
			var chain: Dictionary = {}
			for v: int in range(1, 1 + steps):
				chain[v] = identity
			var older: SaveLoadResult = SaveCodec.decode(bytes, chain, 1 + steps)
			if older.status != SaveLoadResult.Status.OK:
				return "migration chain of %d failed: %s" % [steps, older.reason]
			for k: String in SettingsSchema.all_keys():
				if not SettingsSchema.is_valid(k, older.profile.settings.get_value(k)):
					return "invalid %s after migration" % k
			return "",
		"P3 migration",
		50
	)
