class_name SlotManager
extends RefCounted
## Player slots P1 to P4 and the devices in them (business-logic §3; BR-INP-01, BR-INP-02).
## Pure state machine: InputService feeds it device events.

enum State { EMPTY, ACTIVE, DISCONNECTED }
enum JoinResult { JOINED, ALREADY_JOINED, REFUSED_KEYBOARD, FULL }

const MAX_SLOTS: int = 4

var _states: Array[State] = []
var _devices: Array[DeviceRef] = []


func _init() -> void:
	clear()


func clear() -> void:
	_states.clear()
	_devices.clear()
	for i: int in range(MAX_SLOTS):
		_states.append(State.EMPTY)
		_devices.append(null)


func state(slot: int) -> State:
	return _states[slot]


func device(slot: int) -> DeviceRef:
	return _devices[slot]


## Slot holding [param dev], or -1.
func slot_of(dev: DeviceRef) -> int:
	for i: int in range(MAX_SLOTS):
		if dev.same_device(_devices[i]):
			return i
	return -1


func has_keyboard_player() -> bool:
	for d: DeviceRef in _devices:
		if d != null and d.is_keyboard():
			return true
	return false


## During the join screen: put [param dev] in the lowest empty slot. Returns the slot, or -1
## with the reason in [param why] (an Array that receives one JoinResult).
func try_join(dev: DeviceRef, why: Array = []) -> int:
	var existing: int = slot_of(dev)
	if existing >= 0:
		why.append(JoinResult.ALREADY_JOINED)
		return existing
	if dev.is_keyboard() and has_keyboard_player():
		why.append(JoinResult.REFUSED_KEYBOARD)
		return -1
	var slot: int = _states.find(State.EMPTY)
	if slot < 0:
		why.append(JoinResult.FULL)
		return -1
	_states[slot] = State.ACTIVE
	_devices[slot] = dev
	why.append(JoinResult.JOINED)
	return slot


## A joypad was unplugged. Returns the slot it was in (now DISCONNECTED), or -1.
func disconnect_joypad(joy_id: int) -> int:
	for i: int in range(MAX_SLOTS):
		var d: DeviceRef = _devices[i]
		if d != null and not d.is_keyboard() and d.joy_id == joy_id:
			_states[i] = State.DISCONNECTED
			_devices[i] = null
			return i
	return -1


## While paused for a disconnect: put a free device in the lowest DISCONNECTED slot.
## Returns the slot, or -1 when nothing is waiting or the device cannot be used.
func try_reconnect(dev: DeviceRef) -> int:
	if slot_of(dev) >= 0:
		return -1
	if dev.is_keyboard() and has_keyboard_player():
		return -1
	var slot: int = _states.find(State.DISCONNECTED)
	if slot < 0:
		return -1
	_states[slot] = State.ACTIVE
	_devices[slot] = dev
	return slot


func active_slots() -> Array[int]:
	return _slots_in(State.ACTIVE)


func disconnected_slots() -> Array[int]:
	return _slots_in(State.DISCONNECTED)


func _slots_in(s: State) -> Array[int]:
	var out: Array[int] = []
	for i: int in range(MAX_SLOTS):
		if _states[i] == s:
			out.append(i)
	return out
