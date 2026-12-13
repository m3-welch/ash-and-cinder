class_name InputBuffer
extends RefCounted
## The input buffer inside the simulation (SIM-05, BR-BUF-01 to 04).
##
## For each button it keeps the tick of the last press and whether that press is used up. A
## press stays usable for SimConfig.buffer_ticks ticks and can be used once. The state lives
## in the Fighter record, so buffering is part of every snapshot and identical on every
## machine. Button indices follow InputFrame's BTN_* bits.

const LIGHT: int = 0
const HEAVY: int = 1
const JUMP: int = 2
const DODGE: int = 3
const SUPER: int = 4
const DEFEND: int = 5
const TEAM: int = 6


## Records this tick's input for [param f].
static func push(f: Fighter, frame: InputFrame, tick: int) -> void:
	f.in_dir_x = frame.dir_x
	f.in_dir_z = frame.dir_z
	f.in_held = frame.held
	for b: int in range(Fighter.BUTTONS):
		if (frame.pressed & (1 << b)) != 0:
			f.press_tick[b] = tick
			f.consumed &= ~(1 << b)


## A tick with no input (absent slot or released controls).
static func push_empty(f: Fighter) -> void:
	f.in_dir_x = 0
	f.in_dir_z = 0
	f.in_held = 0


static func is_held(f: Fighter, button: int) -> bool:
	return (f.in_held & (1 << button)) != 0


## True when [param button] was pressed within the last [param window] ticks and not used.
static func pressed_within(f: Fighter, button: int, window: int, now: int) -> bool:
	if (f.consumed & (1 << button)) != 0:
		return false
	var age: int = now - f.press_tick[button]
	return age >= 0 and age < window


## Uses the press if there is one (BR-BUF-02).
static func consume_if_pressed(f: Fighter, button: int, window: int, now: int) -> bool:
	if not pressed_within(f, button, window, now):
		return false
	f.consumed |= 1 << button
	return true


static func consume(f: Fighter, button: int) -> void:
	f.consumed |= 1 << button


## The grab chord (BR-GRB-01): both buttons pressed within [param window] ticks of now, within
## [param chord] ticks of each other, and at least one of the presses not yet used. Uses both.
static func consume_chord(
	f: Fighter, a: int, b: int, chord: int, window: int, now: int
) -> bool:
	var ta: int = f.press_tick[a]
	var tb: int = f.press_tick[b]
	var age_a: int = now - ta
	var age_b: int = now - tb
	if age_a < 0 or age_a >= window or age_b < 0 or age_b >= window:
		return false
	if absi(ta - tb) > chord:
		return false
	var both_used: int = (1 << a) | (1 << b)
	if (f.consumed & both_used) == both_used:
		return false
	f.consumed |= both_used
	return true

