extends Node
## GameSession (SVC-01, autoload): the app flow and the fixed-tick loop.
##
## One simulation tick per Godot physics step (60 per second; at most 4 catch-up steps per
## frame, set in project.godot) while PLAYING, and never otherwise (BR-LOOP-01, 02,
## BR-FLOW-01). Input for every active slot is sampled in the same step it is used
## (U1-NFR-PRF-04). Rule settings go to the simulation for the next tick (BR-SET-04).

signal flow_changed(from: StringName, to: StringName)
signal sim_events(result: TickResult)
signal slots_changed
signal join_refused(device: DeviceRef, reason: SlotManager.JoinResult)

const SIM_CONFIG: SimConfig = preload("res://data/config/sim_config.tres")
const TEST_FLOOR: StageData = preload("res://data/stages/test_floor.tres")

const PAUSE_RESUME: int = 0
const PAUSE_QUIT: int = 1
const PAUSE_DESKTOP: int = 2

var flow: AppFlow = AppFlow.new()
var sim: GameSimulation = null
var stage: StageData = TEST_FLOOR
var session_seed: int = 0
## Highlighted pause menu entry.
var pause_selection: int = PAUSE_RESUME
## Inputs and cost of the last tick, for the debug overlay.
var last_frames: Dictionary = {}
var last_tick_usec: int = 0
## Time the view's own code took last frame (set by Main; PAT-PRF-11).
var last_view_usec: int = 0
## Optional per-tick observers (playtest tools): Callable(tick: int, frames: Dictionary,
## tick_usec: int).
var tick_observers: Array[Callable] = []

var _booted: bool = false


## Connects to the other services and shows the title. Called by Main once the profile is
## loaded.
func boot() -> void:
	if not _booted:
		InputService.menu_event.connect(handle_menu_event)
		InputService.slot_disconnected.connect(_on_slot_disconnected)
		SettingsService.setting_changed.connect(_on_setting_changed)
		_booted = true
	for slot: int in range(SlotManager.MAX_SLOTS):
		_push_slot_settings(slot)
	_change(flow.boot_done)


func flow_state() -> AppFlow.State:
	return flow.state


func _physics_process(_delta: float) -> void:
	if flow.ticks_allowed() and sim != null:
		step_tick()


## Runs one tick with fresh input from every active slot.
func step_tick() -> TickResult:
	var frames: Dictionary = {}
	for slot: int in InputService.slots.active_slots():
		frames[slot] = InputService.sample(slot)
	var start: int = Time.get_ticks_usec()
	var result: TickResult = sim.tick(frames)
	last_tick_usec = Time.get_ticks_usec() - start
	last_frames = frames
	for observer: Callable in tick_observers:
		observer.call(result.tick, frames, last_tick_usec)
	sim_events.emit(result)
	return result


## Menu input from InputService, by flow state.
func handle_menu_event(dev: DeviceRef, action: StringName) -> void:
	match flow.state:
		AppFlow.State.TITLE:
			if action == InputService.MENU_ACCEPT or action == InputService.MENU_PAUSE:
				InputService.slots.clear()
				_change(flow.open_join)
				_join(dev)
		AppFlow.State.JOIN:
			_on_join_screen(dev, action)
		AppFlow.State.PLAYING:
			if action == InputService.MENU_PAUSE:
				var slot: int = InputService.slots.slot_of(dev)
				if slot >= 0:
					pause(slot)
		AppFlow.State.PAUSED:
			_on_pause_screen(dev, action)


func pause(by_slot: int) -> void:
	pause_selection = PAUSE_RESUME
	_change(func() -> bool: return flow.pause(AppFlow.PauseReason.PLAYER, by_slot))


func resume() -> bool:
	var ok: bool = false
	_change(
		func() -> bool:
			ok = flow.resume(InputService.slots.disconnected_slots().size())
			return ok
	)
	if ok:
		InputService.reset_mappers()
	return ok


## The pause menu line after [param from] moving [param step] (1 down, -1 up), wrapping, and
## skipping Resume while it is not offered.
static func next_pause_selection(from: int, step: int, resume_offered: bool) -> int:
	var first: int = PAUSE_RESUME if resume_offered else PAUSE_QUIT
	var count: int = PAUSE_DESKTOP - first + 1
	var at: int = clampi(from, first, PAUSE_DESKTOP) - first
	return first + posmod(at + step, count)


## Saves the settings and closes the game.
func quit_to_desktop() -> void:
	SettingsService.flush()
	get_tree().quit.call_deferred()


func quit_to_title() -> void:
	SettingsService.flush()
	_change(flow.quit_to_title)
	sim = null
	InputService.slots.clear()
	slots_changed.emit()


func can_resume() -> bool:
	return flow.can_resume(InputService.slots.disconnected_slots().size())


## The stage to play: [param s] itself with debug tools on, otherwise a copy with no training
## dummies (they are a debug feature, left out of release builds: logical-components §3).
static func play_stage(s: StageData, debug: bool) -> StageData:
	if debug or s.dummy_count == 0:
		return s
	var copy: StageData = s.duplicate()
	copy.dummy_count = 0
	return copy


## Starts play on the test floor with the joined players.
func start_play() -> bool:
	var joined: int = InputService.slots.active_slots().size()
	if flow.state != AppFlow.State.JOIN or joined == 0:
		return false
	session_seed = Time.get_ticks_usec() & 0x7FFFFFFF
	var debug: bool = DebugOverlay.enabled_for(OS.has_feature("playtest"), OS.is_debug_build())
	sim = GameSimulation.new(SIM_CONFIG, play_stage(stage, debug), GameDefs.new(), session_seed)
	sim.debug_enabled = debug
	_push_rules()
	for slot: int in range(SlotManager.MAX_SLOTS):
		sim.set_player_assists(slot, SettingsService.player_assists(slot))
	InputService.reset_mappers()
	_change(func() -> bool: return flow.start_play(joined))
	return true


func _on_join_screen(dev: DeviceRef, action: StringName) -> void:
	var slot: int = InputService.slots.slot_of(dev)
	if slot < 0 and action == InputService.MENU_ACCEPT:
		_join(dev)
	elif slot >= 0 and (action == InputService.MENU_ACCEPT or action == InputService.MENU_PAUSE):
		start_play()
	elif action == InputService.MENU_BACK and slot >= 0:
		quit_to_title()


func _on_pause_screen(dev: DeviceRef, action: StringName) -> void:
	var slot: int = InputService.slots.slot_of(dev)
	if slot < 0:
		if action == InputService.MENU_ACCEPT and InputService.slots.try_reconnect(dev) >= 0:
			slots_changed.emit()
		return
	match action:
		InputService.MENU_UP, InputService.MENU_DOWN:
			var step: int = -1 if action == InputService.MENU_UP else 1
			pause_selection = next_pause_selection(pause_selection, step, can_resume())
			slots_changed.emit()
		InputService.MENU_PAUSE, InputService.MENU_BACK:
			resume()
		InputService.MENU_ACCEPT:
			match pause_selection:
				PAUSE_QUIT:
					quit_to_title()
				PAUSE_DESKTOP:
					quit_to_desktop()
				_:
					resume()


func _join(dev: DeviceRef) -> void:
	var why: Array = []
	var slot: int = InputService.slots.try_join(dev, why)
	if slot < 0:
		var reason: SlotManager.JoinResult = why[0]
		join_refused.emit(dev, reason)
		return
	_push_slot_settings(slot)
	slots_changed.emit()


func _on_slot_disconnected(_slot: int) -> void:
	if flow.state == AppFlow.State.PLAYING or flow.state == AppFlow.State.PAUSED:
		pause_selection = PAUSE_RESUME
		_change(func() -> bool: return flow.pause(AppFlow.PauseReason.DISCONNECT))
	slots_changed.emit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if flow.state == AppFlow.State.PLAYING:
				pause_selection = PAUSE_RESUME
				_change(func() -> bool: return flow.pause(AppFlow.PauseReason.SUSPEND))
		NOTIFICATION_WM_CLOSE_REQUEST:
			SettingsService.flush()


func _on_setting_changed(key: String, _value: Variant) -> void:
	var setting_name: String = SettingsSchema.name_of(key)
	var slot: int = SettingsSchema.slot_of(key)
	if slot >= 0:
		_push_slot_settings(slot)
	if sim == null:
		return
	if setting_name == "rules.friendly_fire" or setting_name == "access.hitstop":
		_push_rules()
	elif slot >= 0 and SettingsSchema.is_rule(setting_name):
		sim.set_player_assists(slot, SettingsService.player_assists(slot))


## Rules that change the simulation (BR-SET-04): friendly fire and the hit-stop setting.
func _push_rules() -> void:
	var friendly_fire: bool = SettingsService.get_value("rules.friendly_fire")
	var hitstop: int = SettingsService.get_value("access.hitstop")
	sim.set_rules(friendly_fire, hitstop)


func _push_slot_settings(slot: int) -> void:
	InputService.apply_slot_settings(
		slot,
		SettingsService.bindings(slot, GameAction.KIND_KEYBOARD),
		SettingsService.bindings(slot, GameAction.KIND_JOYPAD),
		SettingsService.model.slot_bool(slot, "hold_to_mash")
	)


## Runs a flow transition and announces it if the state changed.
func _change(transition: Callable) -> void:
	var before: AppFlow.State = flow.state
	transition.call()
	if flow.state != before:
		flow_changed.emit(AppFlow.state_name(before), AppFlow.state_name(flow.state))
