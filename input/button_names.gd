class_name ButtonNames
extends RefCounted
## Short labels for button prompts, by controller family (US-30, US-31: prompts show the
## remapped button). Button glyph images replace these with the U3 art.

enum Family { XBOX, PLAYSTATION, NINTENDO, STEAM_DECK }

const XBOX: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "View",
	JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
}
const PLAYSTATION: Dictionary = {
	JOY_BUTTON_A: "Cross",
	JOY_BUTTON_B: "Circle",
	JOY_BUTTON_X: "Square",
	JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_BACK: "Share",
	JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
}
## Nintendo pads report by position (bottom = A in Godot), but are labelled B, A, Y, X.
const NINTENDO: Dictionary = {
	JOY_BUTTON_A: "B",
	JOY_BUTTON_B: "A",
	JOY_BUTTON_X: "Y",
	JOY_BUTTON_Y: "X",
	JOY_BUTTON_LEFT_SHOULDER: "L",
	JOY_BUTTON_RIGHT_SHOULDER: "R",
	JOY_BUTTON_BACK: "-",
	JOY_BUTTON_START: "+",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
}
const STEAM_DECK: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_BACK: "View",
	JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
}
const DPAD: Dictionary = {
	JOY_BUTTON_DPAD_UP: "D-pad up",
	JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left",
	JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}


## Family from the joypad's reported name.
static func family_for(joy_name: String) -> Family:
	var n: String = joy_name.to_lower()
	if n.contains("steam deck"):
		return Family.STEAM_DECK
	for tag: String in ["playstation", "dualsense", "dualshock", "ps4", "ps5", "sony"]:
		if n.contains(tag):
			return Family.PLAYSTATION
	for tag: String in ["nintendo", "switch", "pro controller", "joy-con"]:
		if n.contains(tag):
			return Family.NINTENDO
	return Family.XBOX


static func joypad_label(family: Family, code: int) -> String:
	if GameAction.is_axis_code(code):
		var left: bool = GameAction.axis_of(code) == JOY_AXIS_TRIGGER_LEFT
		match family:
			Family.PLAYSTATION, Family.STEAM_DECK:
				return "L2" if left else "R2"
			Family.NINTENDO:
				return "ZL" if left else "ZR"
			_:
				return "LT" if left else "RT"
	if DPAD.has(code):
		return DPAD[code]
	var table: Dictionary = XBOX
	match family:
		Family.PLAYSTATION:
			table = PLAYSTATION
		Family.NINTENDO:
			table = NINTENDO
		Family.STEAM_DECK:
			table = STEAM_DECK
	return table.get(code, "Button %d" % code)


static func keyboard_label(code: int) -> String:
	return OS.get_keycode_string(code)
