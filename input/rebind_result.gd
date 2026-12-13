class_name RebindResult
extends RefCounted
## Outcome of a rebind request (BR-INP-05, BR-INP-07).

enum Status { OK, SWAPPED, UNCHANGED, REFUSED_FIXED, REFUSED_INVALID }

var status: Status = Status.OK
## For SWAPPED: the action that received the rebound action's old input.
var other_action: int = -1


static func make(p_status: Status, p_other: int = -1) -> RebindResult:
	var r := RebindResult.new()
	r.status = p_status
	r.other_action = p_other
	return r


func changed() -> bool:
	return status == Status.OK or status == Status.SWAPPED
