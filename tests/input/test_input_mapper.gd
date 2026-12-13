extends PbtTestSuite
## InputMapper: dead zone and 8 directions (BR-INP-03), edges (BR-INP-04, P8) and
## hold-instead-of-mash (BR-INP-08, P9).

const DZ: float = 0.3


func test_inside_the_dead_zone_is_neutral() -> void:
	assert_object(InputMapper.quantise(Vector2(0.2, 0.2), DZ)).is_equal(Vector2i.ZERO)
	assert_object(InputMapper.quantise(Vector2.ZERO, DZ)).is_equal(Vector2i.ZERO)


func test_stick_up_is_further_away() -> void:
	assert_object(InputMapper.quantise(Vector2(0.0, -1.0), DZ)).is_equal(Vector2i(0, -1))
	assert_object(InputMapper.quantise(Vector2(0.0, 0.9), DZ)).is_equal(Vector2i(0, 1))


func test_diagonals_and_snapping() -> void:
	assert_object(InputMapper.quantise(Vector2(0.7, 0.7), DZ)).is_equal(Vector2i(1, 1))
	assert_object(InputMapper.quantise(Vector2(-0.7, -0.7), DZ)).is_equal(Vector2i(-1, -1))
	assert_object(InputMapper.quantise(Vector2(0.9, 0.2), DZ)).is_equal(Vector2i(1, 0))
	assert_object(InputMapper.quantise(Vector2(-0.95, 0.3), DZ)).is_equal(Vector2i(-1, 0))


func test_dpad_wins_per_axis() -> void:
	assert_object(InputMapper.combine(Vector2i(-1, 0), Vector2i(1, 1))).is_equal(Vector2i(-1, 1))
	assert_object(InputMapper.digital(true, true, false, true)).is_equal(Vector2i(0, 1))


func test_press_and_release_edges() -> void:
	var m := InputMapper.new(8)
	var a: InputFrame = m.step(Vector2i.ZERO, InputFrame.BTN_JUMP, false)
	assert_int(a.pressed).is_equal(InputFrame.BTN_JUMP)
	var b: InputFrame = m.step(Vector2i.ZERO, InputFrame.BTN_JUMP, false)
	assert_int(b.pressed).is_equal(0)
	var c: InputFrame = m.step(Vector2i.ZERO, 0, false)
	assert_int(c.released).is_equal(InputFrame.BTN_JUMP)


func test_hold_to_mash_pulses_every_interval() -> void:
	var m := InputMapper.new(8)
	var pulses: Array[int] = []
	for t: int in range(30):
		var f: InputFrame = m.step(Vector2i.ZERO, InputFrame.BTN_LIGHT, true)
		if f.pressed & InputFrame.BTN_LIGHT:
			pulses.append(t)
	assert_array(pulses).is_equal([0, 8, 16, 24])


func test_hold_to_mash_off_gives_one_press() -> void:
	var m := InputMapper.new(8)
	var count: int = 0
	for t: int in range(30):
		if m.step(Vector2i.ZERO, InputFrame.BTN_LIGHT, false).pressed:
			count += 1
	assert_int(count).is_equal(1)


func test_hold_to_mash_ignores_other_buttons() -> void:
	var m := InputMapper.new(4)
	var count: int = 0
	for t: int in range(20):
		if m.step(Vector2i.ZERO, InputFrame.BTN_HEAVY, true).pressed:
			count += 1
	assert_int(count).is_equal(1)


## P8: pressed implies held, released implies not held, never both.
func test_p8_edges_are_consistent() -> void:
	assert_property(
		[InputGen.held_masks(40), Gen.boolean()],
		func(masks: Array[int], mash: bool) -> String:
			var m := InputMapper.new(8)
			for t: int in range(masks.size()):
				var f: InputFrame = m.step(Vector2i.ZERO, masks[t], mash)
				if f.pressed & ~f.held:
					return "pressed without held at %d" % t
				if f.released & f.held:
					return "released while held at %d" % t
				if f.pressed & f.released:
					return "pressed and released together at %d" % t
			return "",
		"P8 edges"
	)


## P9: extra LIGHT presses happen only while LIGHT is held, at most one per interval.
func test_p9_mash_pulses_are_spaced_and_held() -> void:
	assert_property(
		[InputGen.held_masks(40), Gen.int_range(1, 12)],
		func(masks: Array[int], interval: int) -> String:
			var m := InputMapper.new(interval)
			var prev_held: int = 0
			var last_light_press: int = -1000
			for t: int in range(masks.size()):
				var f: InputFrame = m.step(Vector2i.ZERO, masks[t], true)
				var real: bool = (masks[t] & ~prev_held & InputFrame.BTN_LIGHT) != 0
				var light: bool = (f.pressed & InputFrame.BTN_LIGHT) != 0
				if light and not real:
					if not (masks[t] & InputFrame.BTN_LIGHT):
						return "pulse while not held at %d" % t
					if t - last_light_press < interval:
						return "pulses %d and %d closer than %d" % [last_light_press, t, interval]
				if (
					(f.pressed & ~InputFrame.BTN_LIGHT)
					!= (masks[t] & ~prev_held & ~InputFrame.BTN_LIGHT)
				):
					return "other buttons changed at %d" % t
				if light:
					last_light_press = t
				prev_held = masks[t]
			return "",
		"P9 hold-to-mash"
	)
