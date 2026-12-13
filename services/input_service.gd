extends Node
## InputService (SVC-02, autoload): devices, player slots and per-tick InputFrames.
##
## Reads Godot's Input singleton only for each slot's own device (BR-INP-06), using that
## slot's bindings. Bindings and per-slot options are pushed in by GameSession from the
## settings, so this service does not depend on SettingsService.
##
## Menu input is reported as menu_event(device, action) with actions accept, back, pause,
## up and down. These use fixed keys and buttons, so remapping can never lock a player out.

signal menu_event(device: DeviceRef, action: StringName)
signal slot_disconnected(slot: int)

const MENU_ACCEPT: StringName = &"accept"
const MENU_BACK: StringName = &"back"
const MENU_PAUSE: StringName = &"pause"
const MENU_UP: StringName = &"up"
const MENU_DOWN: StringName = &"down"

## Fixed menu keys and buttons (never rebound, BR-INP-07).
const MENU_KEYS: Dictionary = {
	KEY_ENTER: MENU_ACCEPT,
	KEY_KP_ENTER: MENU_ACCEPT,
	KEY_SPACE: MENU_ACCEPT,
	KEY_ESCAPE: MENU_PAUSE,
	KEY_BACKSPACE: MENU_BACK,
	KEY_W: MENU_UP,
	KEY_UP: MENU_UP,
	KEY_S: MENU_DOWN,
	KEY_DOWN: MENU_DOWN,
}
const MENU_BUTTONS: Dictionary = {
	JOY_BUTTON_A: MENU_ACCEPT,
	JOY_BUTTON_B: MENU_BACK,
	JOY_BUTTON_START: MENU_PAUSE,
	JOY_BUTTON_DPAD_UP: MENU_UP,
	JOY_BUTTON_DPAD_DOWN: MENU_DOWN,
}

const CONFIG: InputConfig = preload("res://data/config/input_config.tres")

var slots: SlotManager = SlotManager.new()

var _mappers: Array[InputMapper] = []
var _keyboard_sets: Array[BindingSet] = []
var _joypad_sets: Array[BindingSet] = []
var _hold_to_mash: Array[bool] = []
## Last menu stick direction per joypad, for edge detection on stick menu navigation.
var _stick_menu_dir: Dictionary = {}
## Drops the keys Steam's Desktop Mode layout sends with Deck buttons (see SteamKeyFilter).
var _steam_keys := SteamKeyFilter.new()


func _init() -> void:
	for i: int in range(SlotManager.MAX_SLOTS):
		_mappers.append(InputMapper.new(CONFIG.mash_interval))
		_keyboard_sets.append(BindingSet.default_keyboard())
		_joypad_sets.append(BindingSet.default_joypad())
		_hold_to_mash.append(false)


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Per-slot settings (BR-SET-02): bindings for both device kinds and hold-instead-of-mash.
func apply_slot_settings(
	slot: int, keyboard_set: BindingSet, joypad_set: BindingSet, hold_to_mash: bool
) -> void:
	_keyboard_sets[slot] = keyboard_set.copy()
	_joypad_sets[slot] = joypad_set.copy()
	_hold_to_mash[slot] = hold_to_mash


func bindings_for(slot: int) -> BindingSet:
	var dev: DeviceRef = slots.device(slot)
	if dev != null and not dev.is_keyboard():
		return _joypad_sets[slot]
	return _keyboard_sets[slot]


## One InputFrame for [param slot]; call once per tick (business-logic §2).
func sample(slot: int) -> InputFrame:
	var dev: DeviceRef = slots.device(slot)
	if dev == null:
		_mappers[slot].reset()
		return InputFrame.new()
	var bindings: BindingSet = bindings_for(slot)
	var held: int = 0
	for a: int in range(GameAction.BUTTON_COUNT):
		if is_input_down(dev, bindings.input_for(a)):
			held |= GameAction.bit(a)
	var dpad: Vector2i = InputMapper.digital(
		is_input_down(dev, bindings.input_for(GameAction.MOVE_LEFT)),
		is_input_down(dev, bindings.input_for(GameAction.MOVE_RIGHT)),
		is_input_down(dev, bindings.input_for(GameAction.MOVE_UP)),
		is_input_down(dev, bindings.input_for(GameAction.MOVE_DOWN))
	)
	var stick := Vector2i.ZERO
	if not dev.is_keyboard():
		var raw := Vector2(
			Input.get_joy_axis(dev.joy_id, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(dev.joy_id, JOY_AXIS_LEFT_Y)
		)
		stick = InputMapper.quantise(raw, CONFIG.dead_zone)
	return _mappers[slot].step(InputMapper.combine(dpad, stick), held, _hold_to_mash[slot])


## Whether a bound input is down on this device only.
func is_input_down(dev: DeviceRef, code: int) -> bool:
	if dev.is_keyboard():
		return Input.is_physical_key_pressed(code as Key)
	if GameAction.is_axis_code(code):
		var axis: JoyAxis = GameAction.axis_of(code) as JoyAxis
		return Input.get_joy_axis(dev.joy_id, axis) >= CONFIG.trigger_threshold
	return Input.is_joy_button_pressed(dev.joy_id, code as JoyButton)


func reset_mappers() -> void:
	for m: InputMapper in _mappers:
		m.reset()


## Button label for an action's current binding on this slot's device (prompts, US-31).
func prompt_label(slot: int, action: int) -> String:
	var dev: DeviceRef = slots.device(slot)
	var code: int = bindings_for(slot).input_for(action)
	if dev == null or dev.is_keyboard():
		return ButtonNames.keyboard_label(code)
	return ButtonNames.joypad_label(ButtonNames.family_for(dev.display_name), code)


## Device behind an input event, or null for events that are not keys or joypad input.
static func device_of(event: InputEvent) -> DeviceRef:
	if event is InputEventKey:
		return DeviceRef.keyboard()
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		var id: int = event.device
		return DeviceRef.joypad(id, Input.get_joy_guid(id), Input.get_joy_name(id))
	return null


## Fixed menu meaning of an event, or &"" (see class notes).
func menu_action_of(event: InputEvent) -> StringName:
	var action: StringName = &""
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo:
			action = MENU_KEYS.get(k.physical_keycode, &"")
	elif event is InputEventJoypadButton:
		var b: InputEventJoypadButton = event
		if b.pressed:
			action = MENU_BUTTONS.get(b.button_index, &"")
	elif event is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = event
		action = _stick_menu_action(m)
	return action


## Up or down once each time the left stick crosses the menu threshold.
func _stick_menu_action(m: InputEventJoypadMotion) -> StringName:
	if m.axis != JOY_AXIS_LEFT_Y:
		return &""
	var dir: int = 0
	if m.axis_value <= -CONFIG.menu_stick_threshold:
		dir = -1
	elif m.axis_value >= CONFIG.menu_stick_threshold:
		dir = 1
	var last: int = _stick_menu_dir.get(m.device, 0)
	_stick_menu_dir[m.device] = dir
	if dir == last or dir == 0:
		return &""
	return MENU_UP if dir < 0 else MENU_DOWN


func _input(event: InputEvent) -> void:
	var action: StringName = menu_action_of(event)
	if action.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if event is InputEventKey and _steam_deck_connected():
		var k: InputEventKey = event
		if SteamKeyFilter.holds(k.physical_keycode):
			_steam_keys.hold(k.physical_keycode, now, event)
			return
	if event is InputEventJoypadButton:
		var b: InputEventJoypadButton = event
		_steam_keys.on_pad(b.button_index, now)
	_emit_menu(event, action)


func _process(_delta: float) -> void:
	if _steam_keys.held_count() == 0:
		return
	for event: InputEvent in _steam_keys.due(Time.get_ticks_msec()):
		_emit_menu(event, menu_action_of(event))


func _emit_menu(event: InputEvent, action: StringName) -> void:
	var dev: DeviceRef = device_of(event)
	if dev != null and not action.is_empty():
		menu_event.emit(dev, action)


func _steam_deck_connected() -> bool:
	for id: int in Input.get_connected_joypads():
		if SteamKeyFilter.is_steam_deck(Input.get_joy_name(id)):
			return true
	return false


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return
	_stick_menu_dir.erase(device)
	var slot: int = slots.disconnect_joypad(device)
	if slot >= 0:
		_mappers[slot].reset()
		slot_disconnected.emit(slot)
