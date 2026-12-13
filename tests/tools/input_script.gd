class_name InputScript
extends RefCounted
## Scripted inputs for SimTestHarness: one Dictionary (slot -> InputFrame) per tick.

var ticks: Array[Dictionary] = []


static func from_ticks(items: Array) -> InputScript:
	var s := InputScript.new()
	for d: Dictionary in items:
		s.ticks.append(d)
	return s


## Appends [param count] ticks where [param slot] holds a direction and buttons.
func hold(slot: int, dir_x: int, dir_z: int, buttons: int, count: int) -> InputScript:
	for i: int in range(count):
		var prev: int = 0
		if not ticks.is_empty() and ticks[-1].has(slot):
			var last: InputFrame = ticks[-1][slot]
			prev = last.held
		ticks.append(
			{slot: InputFrame.make(dir_x, dir_z, buttons, buttons & ~prev, prev & ~buttons)}
		)
	return self


func size() -> int:
	return ticks.size()


func at(i: int) -> Dictionary:
	if i < ticks.size():
		return ticks[i]
	return {}
