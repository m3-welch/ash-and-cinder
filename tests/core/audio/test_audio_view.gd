extends GdUnitTestSuite
## AudioView (PAT-PRF-10, BR-FX-04): a sound per event kind, the pool's priority take-back,
## and the per-frame copy limit.


func _view() -> AudioView:
	var v: AudioView = auto_free(AudioView.new())
	add_child(v)
	return v


func test_every_combat_event_kind_has_a_sound_or_is_listed_silent() -> void:
	var script: GDScript = load("res://core/sim/combat/combat_events.gd")
	var consts: Dictionary = script.get_script_constant_map()
	for key: String in consts:
		var kind: StringName = consts[key]
		var e := SimEvent.new(kind, 1, {})
		var sound: StringName = AudioView.sound_for(e)
		if AudioView.SILENT.has(kind):
			assert_str(String(sound)).override_failure_message("%s is silent" % kind).is_empty()
		else:
			(
				assert_bool(AudioView.PRIORITY.has(sound))
				. override_failure_message("%s has no sound" % kind)
				. is_true()
			)


func test_hit_types_sound_different() -> void:
	var light := SimEvent.new(CombatEvents.HIT_LANDED, 1, {"heavy": false})
	var heavy := SimEvent.new(CombatEvents.HIT_LANDED, 1, {"heavy": true})
	var block := SimEvent.new(CombatEvents.HIT_BLOCKED, 1, {})
	var parry := SimEvent.new(CombatEvents.HIT_PARRIED, 1, {})
	var sounds: Array[StringName] = [
		AudioView.sound_for(light),
		AudioView.sound_for(heavy),
		AudioView.sound_for(block),
		AudioView.sound_for(parry),
	]
	for i: int in range(sounds.size()):
		for j: int in range(i + 1, sounds.size()):
			assert_str(String(sounds[i])).is_not_equal(String(sounds[j]))


func test_at_most_three_copies_per_frame() -> void:
	var v: AudioView = _view()
	for i: int in range(5):
		v.play(&"hit_light")
	assert_int(v.playing_count()).is_equal(3)
	v.begin_frame()
	v.play(&"hit_light")
	assert_int(v.playing_count()).is_equal(4)


func test_full_pool_takes_back_the_oldest_lowest_priority() -> void:
	var v: AudioView = _view()
	var first_whiff: int = v.play(&"whiff")
	for i: int in range(AudioView.POOL - 1):
		v.begin_frame()
		v.play(&"hit_light" if i % 2 == 0 else &"whiff")
	assert_int(v.playing_count()).is_equal(AudioView.POOL)
	v.begin_frame()
	var slot: int = v.play(&"super")
	assert_int(slot).is_equal(first_whiff)
	assert_str(String(v.playing_sound(slot))).is_equal("super")


func test_full_pool_of_higher_priority_refuses_a_lower_one() -> void:
	var v: AudioView = _view()
	for i: int in range(AudioView.POOL):
		v.begin_frame()
		v.play(&"super" if i % 2 == 0 else &"team")
	v.begin_frame()
	assert_int(v.play(&"whiff")).is_equal(-1)
	assert_int(v.playing_count()).is_equal(AudioView.POOL)


func test_events_play_their_sounds() -> void:
	var v: AudioView = _view()
	var r := TickResult.new()
	r.add(CombatEvents.HIT_LANDED, {"heavy": true})
	r.add(CombatEvents.METER_CHANGED, {})
	r.add(CombatEvents.SUPER_NOT_READY, {})
	v.on_events(r)
	assert_int(v.playing_count()).is_equal(2)


func test_every_sound_has_a_listed_file() -> void:
	var manifest: String = FileAccess.get_file_as_string("res://assets/manifest.csv")
	for sound: StringName in AudioView.PRIORITY:
		var path: String = "%s/%s.ogg" % [AudioView.FOLDER, sound]
		(
			assert_bool(ResourceLoader.exists(path))
			. override_failure_message("no file " + path)
			. is_true()
		)
		var stream: AudioStream = load(path)
		assert_object(stream).is_not_null()
		var row: String = path.trim_prefix("res://") + ","
		assert_str(manifest).override_failure_message("not in the manifest: " + path).contains(row)


func test_stop_all_frees_every_player() -> void:
	var view: AudioView = auto_free(AudioView.new())
	add_child(view)
	view.play(&"hit_light")
	view.play(&"super")
	view.stop_all()
	assert_int(view.playing_count()).is_equal(0)
