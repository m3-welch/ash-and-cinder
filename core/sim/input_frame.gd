class_name InputFrame
extends RefCounted
## One player's input for one simulation tick (domain-entities §1).
##
## Directions are digital, already quantised to 8 ways. Buttons are bitmasks using the BTN_*
## flags. The simulation defines this contract; the input layer (input/) fills it in.

const BTN_LIGHT: int = 1 << 0
const BTN_HEAVY: int = 1 << 1
const BTN_JUMP: int = 1 << 2
const BTN_DODGE: int = 1 << 3
const BTN_SUPER: int = 1 << 4
const BTN_DEFEND: int = 1 << 5
const BTN_TEAM: int = 1 << 6
const BTN_PAUSE: int = 1 << 7
const BUTTON_COUNT: int = 8
const ALL_BUTTONS: int = (1 << BUTTON_COUNT) - 1

## Bit 31 of a packed frame marks "present"; an absent slot packs to 0.
const PRESENT_BIT: int = 1 << 31

var dir_x: int = 0
var dir_z: int = 0
var held: int = 0
var pressed: int = 0
var released: int = 0


static func make(
	p_dir_x: int, p_dir_z: int, p_held: int, p_pressed: int = 0, p_released: int = 0
) -> InputFrame:
	var f := InputFrame.new()
	f.dir_x = p_dir_x
	f.dir_z = p_dir_z
	f.held = p_held
	f.pressed = p_pressed
	f.released = p_released
	return f


## True when the fields are within the ranges the simulation accepts.
func is_valid() -> bool:
	return (
		dir_x >= -1
		and dir_x <= 1
		and dir_z >= -1
		and dir_z <= 1
		and (held & ~ALL_BUTTONS) == 0
		and (pressed & ~ALL_BUTTONS) == 0
		and (released & ~ALL_BUTTONS) == 0
	)


## Packs into one int: dirs (2 bits each), held, pressed, released (8 bits each), present bit.
func to_packed() -> int:
	return (
		(dir_x + 1)
		| ((dir_z + 1) << 2)
		| (held << 4)
		| (pressed << 12)
		| (released << 20)
		| PRESENT_BIT
	)


static func from_packed(v: int) -> InputFrame:
	var f := InputFrame.new()
	f.dir_x = (v & 3) - 1
	f.dir_z = ((v >> 2) & 3) - 1
	f.held = (v >> 4) & ALL_BUTTONS
	f.pressed = (v >> 12) & ALL_BUTTONS
	f.released = (v >> 20) & ALL_BUTTONS
	return f


func equals(other: InputFrame) -> bool:
	return to_packed() == other.to_packed()


func copy() -> InputFrame:
	return InputFrame.make(dir_x, dir_z, held, pressed, released)


func _to_string() -> String:
	return (
		"InputFrame(x=%d z=%d held=%d pressed=%d released=%d)"
		% [dir_x, dir_z, held, pressed, released]
	)
