class_name GameAction
extends RefCounted
## Gameplay actions and their binding rules (domain-entities §1, BR-INP-07, BR-INP-09).
##
## The eight button actions map one-to-one to InputFrame's BTN_* bits. The four MOVE_*
## actions are digital directions (keys on a keyboard, the d-pad on a pad); on a pad the left
## stick also always moves. Menu navigation is separate (see InputService), so remapping can
## never lock a player out of menus.

enum {
	LIGHT,
	HEAVY,
	JUMP,
	DODGE,
	SUPER,
	DEFEND,
	TEAM,
	PAUSE,
	MOVE_LEFT,
	MOVE_RIGHT,
	MOVE_UP,
	MOVE_DOWN,
}

const COUNT: int = 12
const BUTTON_COUNT: int = 8
const NAMES: Array[String] = [
	"light",
	"heavy",
	"jump",
	"dodge",
	"super",
	"defend",
	"team",
	"pause",
	"move_left",
	"move_right",
	"move_up",
	"move_down",
]

const KIND_KEYBOARD: int = 0
const KIND_JOYPAD: int = 1

## Joypad trigger axes are bound as codes AXIS_BASE + axis * 2 + 1 (positive direction).
const AXIS_BASE: int = 1000
## Highest standard joypad button index (SDL layout, JOY_BUTTON_SDL_MAX - 1).
const MAX_JOY_BUTTON: int = 20

## Inputs that always pause and can never be rebound (BR-INP-07).
const FIXED_KEYBOARD_PAUSE: int = KEY_ESCAPE
const FIXED_JOYPAD_PAUSE: int = JOY_BUTTON_START


static func is_button(action: int) -> bool:
	return action >= 0 and action < BUTTON_COUNT


## InputFrame bit for a button action.
static func bit(action: int) -> int:
	assert(is_button(action), "GameAction.bit: not a button action")
	return 1 << action


static func action_name(action: int) -> String:
	return NAMES[action]


static func from_name(action_text: String) -> int:
	return NAMES.find(action_text)


static func is_fixed_action(action: int) -> bool:
	return action == PAUSE


static func fixed_input(kind: int) -> int:
	return FIXED_KEYBOARD_PAUSE if kind == KIND_KEYBOARD else FIXED_JOYPAD_PAUSE


static func axis_code(axis: int) -> int:
	return AXIS_BASE + axis * 2 + 1


static func is_axis_code(code: int) -> bool:
	return code >= AXIS_BASE


static func axis_of(code: int) -> int:
	return (code - AXIS_BASE) >> 1


## Whether [param code] is an input a binding of this device kind may use.
static func is_valid_input(kind: int, code: int) -> bool:
	if kind == KIND_KEYBOARD:
		return code > 0 and (code & ~KEY_CODE_MASK) == 0
	if code >= 0 and code <= MAX_JOY_BUTTON:
		return true
	return code == axis_code(JOY_AXIS_TRIGGER_LEFT) or code == axis_code(JOY_AXIS_TRIGGER_RIGHT)
