class_name Snapshot
extends RefCounted
## An independent deep copy of WorldState (BR-DET-05). Changing the live state never
## changes a snapshot, and restoring copies it again.

var state: WorldState


func _init(p_state: WorldState = null) -> void:
	state = p_state
