extends Node
## SettingsService (SVC-03, autoload): the current settings, change notifications, and
## applying presentation settings straight away (BR-SET-03).
##
## Rule settings are not applied here: GameSession listens to setting_changed and passes them
## to the simulation for the next tick (BR-SET-04). Saving is debounced: at most one write
## per second while settings change, plus a final write on quit (BR-SAVE-05).

signal setting_changed(key: String, value: Variant)

const SAVE_INTERVAL_SEC: float = 1.0

var model: SettingsModel = SettingsModel.new()
## Called to write the profile. Set by Main at boot (SaveService); tests replace it.
var save_writer: Callable = Callable()

var _dirty: bool = false
var _since_write: float = SAVE_INTERVAL_SEC


## Uses [param settings] as the live settings (after the profile loads) and applies the
## presentation settings.
func use_model(settings: SettingsModel) -> void:
	model = settings
	_dirty = false
	apply_presentation()


func get_value(key: String) -> Variant:
	return model.get_value(key)


## Validated change (BR-SET-01). Returns false and changes nothing for invalid values.
func set_value(key: String, value: Variant) -> bool:
	if not model.set_value(key, value):
		return false
	_after_change(key)
	return true


func rebind(slot: int, kind: int, action: int, code: int) -> RebindResult:
	var r: RebindResult = model.rebind(slot, kind, action, code)
	if r.changed():
		var setting_name: String = (
			"bindings.keyboard" if kind == GameAction.KIND_KEYBOARD else "bindings.joypad"
		)
		_after_change(SettingsSchema.slot_key(slot, setting_name))
	return r


func player_assists(slot: int) -> PlayerAssists:
	return model.player_assists(slot)


func bindings(slot: int, kind: int) -> BindingSet:
	return model.bindings(slot, kind)


## Writes now if anything changed (on quit, and when leaving menus).
func flush() -> void:
	if _dirty:
		_write()


## Advances the debounce clock; also called from _process.
func advance(delta: float) -> void:
	_since_write += delta
	if _dirty and _since_write >= SAVE_INTERVAL_SEC:
		_write()


func is_dirty() -> bool:
	return _dirty


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _dirty and save_writer.is_valid():
			_write()


func _after_change(key: String) -> void:
	_dirty = true
	setting_changed.emit(key, model.get_value(key))
	if not SettingsSchema.is_rule(SettingsSchema.name_of(key)):
		apply_presentation()


func _write() -> void:
	_dirty = false
	_since_write = 0.0
	if save_writer.is_valid():
		save_writer.call()


## Audio volumes, window mode and vsync (BR-SET-03). Skipped on the headless display.
func apply_presentation() -> void:
	var master: int = model.get_value("audio.master")
	var music: int = model.get_value("audio.music")
	var sfx: int = model.get_value("audio.sfx")
	_set_bus_volume("Master", master)
	_set_bus_volume("Music", music)
	_set_bus_volume("SFX", sfx)
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = model.get_value("video.fullscreen")
	var want: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	var vsync: bool = model.get_value("video.vsync")
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)


func _set_bus_volume(bus_name: String, percent: int) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, percent <= 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(percent, 1) / 100.0))
