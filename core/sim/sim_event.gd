class_name SimEvent
extends RefCounted
## Something that happened during a tick, for views, audio and tests (SIM-14).
## Payload values are int, bool, StringName, or nested Arrays/Dictionaries of those.

var type: StringName
var tick: int
var payload: Dictionary


func _init(p_type: StringName = &"", p_tick: int = 0, p_payload: Dictionary = {}) -> void:
	type = p_type
	tick = p_tick
	payload = p_payload


func _to_string() -> String:
	return "SimEvent(%s @%d %s)" % [type, tick, payload]
