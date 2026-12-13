extends GdUnitTestSuite
## Golden replay (PAT-DET-05, U1-NFR-DET-03): the committed replay must reproduce every
## recorded hash and the final hash. A failure names the first tick that differs. If a
## simulation change is meant to change results, run tools/update_golden.sh and say why in
## the commit message.

const GOLDEN: String = "res://tests/golden/u1_boxes.replay.json"
const U2_GOLDEN: String = "res://tests/golden/u2_combat.replay.json"
const U2_SCRIPT: String = "res://tests/golden/u2_combat.inputs.json"
## The U2 golden must cover each of these (U2 plan Step 18). Moves count when they start or hit.
const COVERAGE_MOVES: Array[StringName] = [
	&"standin_light_1",
	&"standin_light_2",
	&"standin_light_3",
	&"standin_heavy",
	&"standin_launcher",
	&"standin_air_light",
	&"standin_air_heavy",
	&"standin_grab_strike",
	&"standin_super",
	&"standin_team",
]
const COVERAGE_THROWS: Array[StringName] = [&"forward", &"back", &"up", &"down"]


func _load(path: String = GOLDEN) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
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


func test_u2_golden_replay_matches() -> void:
	var replay: Dictionary = _load(U2_GOLDEN)
	var ticks: Array = replay["ticks"]
	assert_int(ticks.size()).is_greater_equal(1200)
	var last: Array[int] = [0]
	var err: String = ReplayRecorder.play(replay, func(_t: int, h: int) -> void: last[0] = h)
	assert_str(err).override_failure_message("u2 golden replay: " + err).is_empty()
	var final_hash: String = replay["final_hash"]
	assert_str(str(last[0])).is_equal(final_hash)


func test_u2_golden_inputs_match_the_script() -> void:
	var replay: Dictionary = _load(U2_GOLDEN)
	var ticks: Array = replay["ticks"]
	var frames: Array[Dictionary] = GoldenScript.expand(GoldenScript.load_file(U2_SCRIPT))
	assert_int(ticks.size()).is_equal(frames.size())
	for t: int in range(frames.size()):
		var row: Array = ticks[t]
		for slot: int in range(2):
			var f: InputFrame = frames[t][slot]
			assert_int(ReplayRecorder.to_int(row[slot])).is_equal(f.to_packed())


func test_u2_golden_covers_the_checklist() -> void:
	var script: Dictionary = GoldenScript.load_file(U2_SCRIPT)
	assert_int(ReplayRecorder.to_int(script["players"])).is_equal(2)
	var seen: Dictionary = {}
	var on_tick: Callable = func(r: TickResult, sim: GameSimulation) -> void:
		var w: WorldState = sim.get_state()
		for i: int in range(w.fighter_count):
			if w.fighters[i].untouchable:
				seen["juggle_cap"] = true
		for e: SimEvent in r.events:
			seen[e.type] = true
			if e.type == CombatEvents.HIT_LANDED or e.type == CombatEvents.ATTACK_STARTED:
				var move: int = e.payload.get("move", -1)
				if move >= 0:
					seen["move_%d" % move] = true
			if e.type == CombatEvents.THROWN:
				seen["throw_" + str(e.payload["direction"])] = true
	var played: Dictionary = GoldenScript.play(script, on_tick)
	var sim: GameSimulation = played["sim"]
	var dummies: int = 0
	var w: WorldState = sim.get_state()
	for i: int in range(w.fighter_count):
		if w.fighters[i].kind == Fighter.KIND_DUMMY:
			dummies += 1
	assert_int(dummies).is_equal(2)
	for m: StringName in COVERAGE_MOVES:
		var index: int = sim.get_moves().move_index(m)
		(
			assert_bool(seen.has("move_%d" % index))
			. override_failure_message("u2 golden never uses %s" % m)
			. is_true()
		)
	for d: StringName in COVERAGE_THROWS:
		var key: String = "throw_" + String(d)
		(
			assert_bool(seen.has(key))
			. override_failure_message("u2 golden has no %s throw" % d)
			. is_true()
		)
	for ev: StringName in [
		CombatEvents.GRAB_STARTED,
		CombatEvents.HIT_PARRIED,
		CombatEvents.LAUNCHED,
		CombatEvents.SUPER_STARTED,
		CombatEvents.TEAM_ATTACK_STARTED,
	]:
		assert_bool(seen.has(ev)).override_failure_message("u2 golden has no %s" % ev).is_true()
	(
		assert_bool(seen.has("juggle_cap"))
		. override_failure_message("u2 golden never caps a juggle")
		. is_true()
	)
