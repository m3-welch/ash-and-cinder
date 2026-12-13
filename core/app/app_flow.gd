class_name AppFlow
extends RefCounted
## The application's top-level states (business-logic §1; BR-FLOW-01 to 03). Pure.

enum State { BOOT, TITLE, JOIN, PLAYING, PAUSED }
enum PauseReason { NONE, PLAYER, DISCONNECT, SUSPEND }

var state: State = State.BOOT
var pause_reason: PauseReason = PauseReason.NONE
## Slot that paused (PLAYER), or -1.
var paused_by: int = -1


static func state_name(s: State) -> StringName:
	var key: String = State.keys()[s]
	return StringName(key)


func boot_done() -> bool:
	return _move(State.BOOT, State.TITLE)


func open_join() -> bool:
	return _move(State.TITLE, State.JOIN)


## Starts play once at least one player has joined.
func start_play(joined_players: int) -> bool:
	if joined_players <= 0:
		return false
	return _move(State.JOIN, State.PLAYING)


## Pauses play. A disconnect while already paused upgrades the reason, so Resume waits for the
## controller (BR-FLOW-03).
func pause(reason: PauseReason, slot: int = -1) -> bool:
	if state == State.PAUSED and reason == PauseReason.DISCONNECT:
		pause_reason = reason
		paused_by = -1
		return true
	if not _move(State.PLAYING, State.PAUSED):
		return false
	pause_reason = reason
	paused_by = slot
	return true


## Resume is offered only when every player slot has a device (BR-FLOW-03).
func can_resume(disconnected_slots: int) -> bool:
	return state == State.PAUSED and disconnected_slots == 0


func resume(disconnected_slots: int) -> bool:
	if not can_resume(disconnected_slots):
		return false
	state = State.PLAYING
	pause_reason = PauseReason.NONE
	paused_by = -1
	return true


func quit_to_title() -> bool:
	if state != State.PAUSED and state != State.JOIN:
		return false
	state = State.TITLE
	pause_reason = PauseReason.NONE
	paused_by = -1
	return true


## The simulation only ticks while playing (BR-FLOW-01).
func ticks_allowed() -> bool:
	return state == State.PLAYING


func _move(from: State, to: State) -> bool:
	if state != from:
		return false
	state = to
	return true
