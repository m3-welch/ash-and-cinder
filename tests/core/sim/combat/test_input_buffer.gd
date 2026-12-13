extends PbtTestSuite
## InputBuffer (BR-BUF-01 to 04, BR-GRB-01): examples and P17 against a list model.

const WINDOW: int = 8
const CHORD: int = 3


static func _push(f: Fighter, pressed: int, tick: int) -> void:
	InputBuffer.push(f, InputFrame.make(0, 0, pressed, pressed, 0), tick)


func test_press_counts_for_the_buffer_window() -> void:
	var f := Fighter.new()
	_push(f, InputFrame.BTN_LIGHT, 10)
	assert_bool(InputBuffer.pressed_within(f, InputBuffer.LIGHT, WINDOW, 17)).is_true()
	assert_bool(InputBuffer.pressed_within(f, InputBuffer.LIGHT, WINDOW, 18)).is_false()


func test_press_is_used_once() -> void:
	var f := Fighter.new()
	_push(f, InputFrame.BTN_HEAVY, 5)
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, WINDOW, 6)).is_true()
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, WINDOW, 7)).is_false()


func test_new_press_replaces_a_used_one() -> void:
	var f := Fighter.new()
	_push(f, InputFrame.BTN_LIGHT, 5)
	InputBuffer.consume(f, InputBuffer.LIGHT)
	_push(f, InputFrame.BTN_LIGHT, 9)
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, WINDOW, 9)).is_true()


func test_held_is_the_latest_frame() -> void:
	var f := Fighter.new()
	InputBuffer.push(f, InputFrame.make(1, -1, InputFrame.BTN_DEFEND, 0, 0), 1)
	assert_bool(InputBuffer.is_held(f, InputBuffer.DEFEND)).is_true()
	assert_int(f.in_dir_x).is_equal(1)
	assert_int(f.in_dir_z).is_equal(-1)
	InputBuffer.push_empty(f)
	assert_bool(InputBuffer.is_held(f, InputBuffer.DEFEND)).is_false()
	assert_int(f.in_dir_x).is_equal(0)


func test_chord_in_either_order_within_three_ticks() -> void:
	var f := Fighter.new()
	_push(f, InputFrame.BTN_HEAVY, 10)
	_push(f, InputFrame.BTN_LIGHT, 13)
	(
		assert_bool(
			InputBuffer.consume_chord(f, InputBuffer.LIGHT, InputBuffer.HEAVY, CHORD, WINDOW, 13)
		)
		. is_true()
	)
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, WINDOW, 13)).is_false()
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, WINDOW, 13)).is_false()


func test_chord_too_far_apart_is_not_a_chord() -> void:
	var f := Fighter.new()
	_push(f, InputFrame.BTN_LIGHT, 10)
	_push(f, InputFrame.BTN_HEAVY, 14)
	(
		assert_bool(
			InputBuffer.consume_chord(f, InputBuffer.LIGHT, InputBuffer.HEAVY, CHORD, WINDOW, 14)
		)
		. is_false()
	)


func test_chord_uses_a_light_already_spent_on_start_up() -> void:
	# The first press started a light; the chord turns that start-up into a grab (Q5a).
	var f := Fighter.new()
	_push(f, InputFrame.BTN_LIGHT, 10)
	assert_bool(InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, WINDOW, 10)).is_true()
	_push(f, InputFrame.BTN_HEAVY, 12)
	(
		assert_bool(
			InputBuffer.consume_chord(f, InputBuffer.LIGHT, InputBuffer.HEAVY, CHORD, WINDOW, 12)
		)
		. is_true()
	)


## P17: against a simple model, a press is used at most once and never after its window.
func test_p17_buffer_matches_a_list_model() -> void:
	assert_property(
		[InputStreamGen.buffer_ops(60)],
		func(ops: Array) -> String:
			var f := Fighter.new()
			# Model: per button, the tick of its latest press (or none) and whether it is used.
			var press: Array[int] = []
			var used: Array[bool] = []
			for b: int in range(Fighter.BUTTONS):
				press.append(Fighter.NO_PRESS)
				used.append(true)
			var now: int = 0
			for o: Array in ops:
				var kind: int = o[0]
				var a: int = o[1]
				var b: int = o[2]
				var mask: int = o[3]
				match kind:
					InputStreamGen.OP_PUSH:
						now += 1
						_push(f, mask, now)
						for k: int in range(Fighter.BUTTONS):
							if mask & (1 << k):
								press[k] = now
								used[k] = false
					InputStreamGen.OP_WAIT:
						now += 3
						InputBuffer.push_empty(f)
					InputStreamGen.OP_CONSUME:
						var live: bool = (
							not used[a] and now - press[a] >= 0 and now - press[a] < WINDOW
						)
						var got: bool = InputBuffer.consume_if_pressed(f, a, WINDOW, now)
						if got != live:
							return "consume %d at %d: buffer %s, model %s" % [a, now, got, live]
						if got:
							used[a] = true
					InputStreamGen.OP_CHORD:
						if a == b:
							continue
						var in_a: bool = now - press[a] >= 0 and now - press[a] < WINDOW
						var in_b: bool = now - press[b] >= 0 and now - press[b] < WINDOW
						var ok: bool = (
							in_a
							and in_b
							and absi(press[a] - press[b]) <= CHORD
							and not (used[a] and used[b])
						)
						var got_c: bool = InputBuffer.consume_chord(f, a, b, CHORD, WINDOW, now)
						if got_c != ok:
							return "chord %d+%d at %d: buffer %s, model %s" % [a, b, now, got_c, ok]
						if got_c:
							used[a] = true
							used[b] = true
			return "",
		"P17 input buffer model"
	)
