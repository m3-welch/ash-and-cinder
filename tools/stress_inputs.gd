class_name StressInputs
extends RefCounted
## Scripted inputs for the u2_stress stage (U2-NFR-PRF-02, REL-03): four players walking and
## pressing a light string, heavies, grabs, jumps and dodges, offset per slot so they do
## different things. Used by the tick benchmark and the headless stress run.

const STAGE_PATH: String = "res://data/stages/u2_stress.tres"


## Inputs for all four slots on tick [param t] (press edges only; nothing is held).
static func inputs(t: int) -> Dictionary:
	var frames: Dictionary = {}
	for slot: int in range(4):
		var dx: int = Fx.floor_mod(Fx.floor_div(t, 40) + slot, 3) - 1
		var dz: int = 1 if Fx.floor_mod(Fx.floor_div(t, 25), 2) == 0 else -1
		var b: int = buttons(t, slot)
		frames[slot] = InputFrame.make(dx, dz, b, b, 0)
	return frames


## Buttons slot [param slot] presses on tick [param t].
static func buttons(t: int, slot: int) -> int:
	var phase: int = Fx.floor_mod(t + slot * 11, 48)
	match phase:
		0, 6, 12:
			return InputFrame.BTN_LIGHT
		20:
			return InputFrame.BTN_HEAVY
		28:
			return InputFrame.BTN_LIGHT | InputFrame.BTN_HEAVY
		36:
			return InputFrame.BTN_JUMP
		40:
			return InputFrame.BTN_LIGHT
		44:
			return InputFrame.BTN_DODGE
	return 0
