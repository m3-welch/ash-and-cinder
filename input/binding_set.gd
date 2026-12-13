class_name BindingSet
extends RefCounted
## One player slot's bindings for one device kind (keyboard or gamepad).
##
## Invariants (P7): every action has exactly one input; no input is used by two actions;
## PAUSE keeps its fixed input (Esc / Start), which no other action can take.

var kind: int = GameAction.KIND_KEYBOARD
var _inputs: Array[int] = []


func _init(p_kind: int = GameAction.KIND_KEYBOARD) -> void:
	kind = p_kind
	_inputs.resize(GameAction.COUNT)
	_inputs.fill(0)


## Default gamepad and Steam Deck layout (Q3): bottom = jump, left = light, top = heavy,
## right = dodge, RB = super, LB = defend, RT = team, Start = pause, d-pad moves.
static func default_joypad() -> BindingSet:
	var b := BindingSet.new(GameAction.KIND_JOYPAD)
	b._inputs[GameAction.LIGHT] = JOY_BUTTON_X
	b._inputs[GameAction.HEAVY] = JOY_BUTTON_Y
	b._inputs[GameAction.JUMP] = JOY_BUTTON_A
	b._inputs[GameAction.DODGE] = JOY_BUTTON_B
	b._inputs[GameAction.SUPER] = JOY_BUTTON_RIGHT_SHOULDER
	b._inputs[GameAction.DEFEND] = JOY_BUTTON_LEFT_SHOULDER
	b._inputs[GameAction.TEAM] = GameAction.axis_code(JOY_AXIS_TRIGGER_RIGHT)
	b._inputs[GameAction.PAUSE] = GameAction.FIXED_JOYPAD_PAUSE
	b._inputs[GameAction.MOVE_LEFT] = JOY_BUTTON_DPAD_LEFT
	b._inputs[GameAction.MOVE_RIGHT] = JOY_BUTTON_DPAD_RIGHT
	b._inputs[GameAction.MOVE_UP] = JOY_BUTTON_DPAD_UP
	b._inputs[GameAction.MOVE_DOWN] = JOY_BUTTON_DPAD_DOWN
	return b


## Default keyboard layout (Q4): WASD, Space jump, J light, K heavy, L dodge, I super,
## U defend, O team, Esc pause. Physical key codes, so the layout is the same on AZERTY.
static func default_keyboard() -> BindingSet:
	var b := BindingSet.new(GameAction.KIND_KEYBOARD)
	b._inputs[GameAction.LIGHT] = KEY_J
	b._inputs[GameAction.HEAVY] = KEY_K
	b._inputs[GameAction.JUMP] = KEY_SPACE
	b._inputs[GameAction.DODGE] = KEY_L
	b._inputs[GameAction.SUPER] = KEY_I
	b._inputs[GameAction.DEFEND] = KEY_U
	b._inputs[GameAction.TEAM] = KEY_O
	b._inputs[GameAction.PAUSE] = GameAction.FIXED_KEYBOARD_PAUSE
	b._inputs[GameAction.MOVE_LEFT] = KEY_A
	b._inputs[GameAction.MOVE_RIGHT] = KEY_D
	b._inputs[GameAction.MOVE_UP] = KEY_W
	b._inputs[GameAction.MOVE_DOWN] = KEY_S
	return b


static func default_for(p_kind: int) -> BindingSet:
	return default_keyboard() if p_kind == GameAction.KIND_KEYBOARD else default_joypad()


func input_for(action: int) -> int:
	return _inputs[action]


## The action bound to [param code], or -1.
func action_for(code: int) -> int:
	return _inputs.find(code)


## Binds [param action] to [param code]. If another action already uses that input, the two
## swap (BR-INP-05). The pause action and its fixed input cannot change (BR-INP-07).
func rebind(action: int, code: int) -> RebindResult:
	if action < 0 or action >= GameAction.COUNT or not GameAction.is_valid_input(kind, code):
		return RebindResult.make(RebindResult.Status.REFUSED_INVALID)
	if GameAction.is_fixed_action(action) or code == GameAction.fixed_input(kind):
		return RebindResult.make(RebindResult.Status.REFUSED_FIXED)
	var old: int = _inputs[action]
	if old == code:
		return RebindResult.make(RebindResult.Status.UNCHANGED)
	var other: int = action_for(code)
	_inputs[action] = code
	if other >= 0:
		_inputs[other] = old
		return RebindResult.make(RebindResult.Status.SWAPPED, other)
	return RebindResult.make(RebindResult.Status.OK)


## True when the invariants hold.
func is_valid() -> bool:
	if _inputs.size() != GameAction.COUNT:
		return false
	if _inputs[GameAction.PAUSE] != GameAction.fixed_input(kind):
		return false
	var seen: Dictionary = {}
	for code: int in _inputs:
		if not GameAction.is_valid_input(kind, code) or seen.has(code):
			return false
		seen[code] = true
	return true


func copy() -> BindingSet:
	var b := BindingSet.new(kind)
	b._inputs = _inputs.duplicate()
	return b


func equals(other: BindingSet) -> bool:
	return kind == other.kind and _inputs == other._inputs


## Save form: action name -> input code.
func to_data() -> Dictionary:
	var d: Dictionary = {}
	for a: int in range(GameAction.COUNT):
		d[GameAction.action_name(a)] = _inputs[a]
	return d


## Reads the save form. Returns null unless the data is complete and valid; JSON numbers
## (floats with whole values) are accepted.
static func from_data(p_kind: int, data: Variant) -> BindingSet:
	if not data is Dictionary:
		return null
	var d: Dictionary = data
	if d.size() != GameAction.COUNT:
		return null
	var b := BindingSet.new(p_kind)
	for a: int in range(GameAction.COUNT):
		var v: Variant = d.get(GameAction.action_name(a))
		var code: int = 0
		if v is int:
			code = v
		elif v is float:
			var f: float = v
			if f != roundf(f) or absf(f) > 1e15:
				return null
			code = roundi(f)
		else:
			return null
		b._inputs[a] = code
	return b if b.is_valid() else null
