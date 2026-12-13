class_name TickResult
extends RefCounted
## The outcome of one simulation tick: its number and the events it produced.

var tick: int = 0
var events: Array[SimEvent] = []


func add(type: StringName, payload: Dictionary = {}) -> void:
	events.append(SimEvent.new(type, tick, payload))


func count_of(type: StringName) -> int:
	var n: int = 0
	for e: SimEvent in events:
		if e.type == type:
			n += 1
	return n
