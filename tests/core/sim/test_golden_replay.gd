extends GdUnitTestSuite
## Golden replay (PAT-DET-05, U1-NFR-DET-03): the committed replay must reproduce every
## recorded hash and the final hash. A failure names the first tick that differs. If a
## simulation change is meant to change results, run tools/update_golden.sh and say why in
## the commit message.

const GOLDEN: String = "res://tests/golden/u1_boxes.replay.json"


func _load() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	var replay: Dictionary = parsed
	return replay


func test_golden_replay_matches() -> void:
	var replay: Dictionary = _load()
	var hashes: Dictionary = replay["hashes"]
	var ticks: Array = replay["ticks"]
	assert_int(ticks.size()).is_equal(1200)
	assert_int(hashes.size()).is_equal(20)
	var last: Array[int] = [0]
	var err: String = ReplayRecorder.play(replay, func(_t: int, h: int) -> void: last[0] = h)
	assert_str(err).override_failure_message("golden replay: " + err).is_empty()
	var final_hash: String = replay["final_hash"]
	assert_str(str(last[0])).is_equal(final_hash)


func test_golden_inputs_match_the_generator() -> void:
	var replay: Dictionary = _load()
	var ticks: Array = replay["ticks"]
	var script: GDScript = load("res://tools/make_golden.gd")
	for t: int in [0, 59, 60, 61, 500, 1199]:
		var frames: Dictionary = script.call("inputs", t)
		var row: Array = ticks[t]
		for slot: int in range(4):
			var expected: int = 0
			if frames.has(slot):
				var f: InputFrame = frames[slot]
				expected = f.to_packed()
			assert_int(ReplayRecorder.to_int(row[slot])).is_equal(expected)
