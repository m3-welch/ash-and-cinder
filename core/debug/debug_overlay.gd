class_name DebugOverlay
extends CanvasLayer
## Playtest tools (business-logic §8, PAT-PRF-06, PAT-RES-04). Exists only in builds with the
## `playtest` feature tag or debug builds; elsewhere it removes itself at start-up (BR-DBG-01),
## so release builds record nothing.
##
## F3, or Back+Start held for 1 s: show or hide the overlay (frame and tick times, average and
## worst of the last 120; input per slot; state hash once a second).
## F8, or Back+LB held for 1 s: write a bug report. F9: write the frame-time CSV.
## Launch option (U1 has no settings menu): `-- --set=<key>=<value>`, applied at the title.
## `-- --stage=<id>` plays `data/stages/<id>.tres` instead of the test floor (for example
## u2_stress for the U2 gate's frame capture).
## The time from launch to the first title screen is logged (U1-NFR-PRF-05).

const WINDOW: int = 120
const HOLD_USEC: int = 1000000
const NOTICE_SEC: float = 6.0

## -1: decide from the build; 0: off; 1: on (tests).
@export var enabled_override: int = -1

var stats: FrameStats = FrameStats.new()
var recorder: ReplayRecorder = ReplayRecorder.new()
var reporter: BugReporter = BugReporter.new()
var unclean_last_exit: bool = false

var _panel: Label
var _notice: Label
var _notice_left: float = 0.0
var _last_frame_usec: int = 0
var _hash_text: String = "-"
## Joypad id -> usec when its combo started (or absent).
var _toggle_since: Dictionary = {}
var _report_since: Dictionary = {}
var _reached_title: bool = false


static func enabled_for(has_playtest_tag: bool, is_debug_build: bool) -> bool:
	return has_playtest_tag or is_debug_build


func is_enabled() -> bool:
	if enabled_override >= 0:
		return enabled_override == 1
	return enabled_for(OS.has_feature("playtest"), OS.is_debug_build())


func _ready() -> void:
	if not is_enabled():
		set_process(false)
		set_process_input(false)
		queue_free()
		return
	layer = 100
	_build()
	GameSession.tick_observers.append(_on_tick)
	GameSession.flow_changed.connect(_on_flow_changed)
	unclean_last_exit = reporter.begin_session()
	if unclean_last_exit:
		show_notice(Loc.t("bugreport.offer"))


func _exit_tree() -> void:
	if _panel != null:
		reporter.end_session()
	if GameSession.tick_observers.has(_on_tick):
		GameSession.tick_observers.erase(_on_tick)
	if GameSession.flow_changed.is_connected(_on_flow_changed):
		GameSession.flow_changed.disconnect(_on_flow_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		reporter.end_session()


func overlay_visible() -> bool:
	return _panel != null and _panel.visible


func toggle() -> void:
	_panel.visible = not _panel.visible


func notice_text() -> String:
	return _notice.text if _notice.visible else ""


func show_notice(text: String) -> void:
	_notice.text = text
	_notice.visible = true
	_notice_left = NOTICE_SEC


## Writes a bug report; shows a notice with the folder. Returns the folder or "".
func save_report() -> String:
	var replay: Dictionary = {}
	if recorder.is_recording():
		replay = recorder.to_replay()
	var shot: Image = null
	if DisplayServer.get_name() != "headless":
		shot = get_viewport().get_texture().get_image()
	var folder: String = reporter.write_report(
		replay, SaveService.profile.to_dict(), shot, unclean_last_exit
	)
	if folder.is_empty():
		show_notice(Loc.t("bugreport.failed"))
	else:
		unclean_last_exit = false
		show_notice(Loc.t("bugreport.saved", {"folder": ProjectSettings.globalize_path(folder)}))
	return folder


func save_frame_csv() -> String:
	var path: String = "user://frame_stats_%d.csv" % Time.get_unix_time_from_system()
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(stats.to_csv())
	f.close()
	return path


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _last_frame_usec > 0:
		stats.record_frame(
			now - _last_frame_usec,
			int(Performance.get_monitor(Performance.MEMORY_STATIC)),
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
			GameSession.last_view_usec
		)
	_last_frame_usec = now
	_check_pad_combos(now)
	if _notice.visible:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice.visible = false
	if _panel.visible:
		_panel.text = _describe()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var k: InputEventKey = event
	if not k.pressed or k.echo:
		return
	match k.physical_keycode:
		KEY_F3:
			toggle()
		KEY_F8:
			save_report()
		KEY_F9:
			var path: String = save_frame_csv()
			if not path.is_empty():
				show_notice(ProjectSettings.globalize_path(path))


func _check_pad_combos(now: int) -> void:
	for id: int in Input.get_connected_joypads():
		var back: bool = Input.is_joy_button_pressed(id, JOY_BUTTON_BACK)
		if _held_for(
			_toggle_since, id, back and Input.is_joy_button_pressed(id, JOY_BUTTON_START), now
		):
			toggle()
		if _held_for(
			_report_since,
			id,
			back and Input.is_joy_button_pressed(id, JOY_BUTTON_LEFT_SHOULDER),
			now
		):
			save_report()


## True once, when [param down] has been held for a second.
static func _held_for(since: Dictionary, id: int, down: bool, now: int) -> bool:
	if not down:
		since.erase(id)
		return false
	if not since.has(id):
		since[id] = now
		return false
	var start: int = since[id]
	if start >= 0 and now - start >= HOLD_USEC:
		since[id] = -1
		return true
	return false


func _on_tick(tick: int, frames: Dictionary, tick_usec: int) -> void:
	stats.record_tick(tick_usec)
	recorder.on_tick(tick, frames, tick_usec)
	if _panel.visible and tick % ReplayRecorder.HASH_EVERY == 0 and GameSession.sim != null:
		_hash_text = String.num_uint64(GameSession.sim.state_hash(), 16).lpad(16, "0")


func _on_flow_changed(from: StringName, to: StringName) -> void:
	if to == &"TITLE" and not _reached_title:
		_reached_title = true
		print("playtest: launch to title %d ms" % Time.get_ticks_msec())
		apply_launch_settings(OS.get_cmdline_user_args())
		var stage: StageData = launch_stage(OS.get_cmdline_user_args())
		if stage != null:
			GameSession.stage = stage
	if from == &"JOIN" and to == &"PLAYING" and GameSession.sim != null:
		recorder.start(GameSession.sim, GameSession.stage.resource_path, GameSession.session_seed)
	elif to == &"TITLE":
		recorder.stop()


## Applies `--set=<key>=<value>` arguments. Returns how many were accepted.
static func apply_launch_settings(args: PackedStringArray) -> int:
	var accepted: int = 0
	for arg: String in args:
		if not arg.begins_with("--set="):
			continue
		var pair: PackedStringArray = arg.substr(6).split("=", true, 1)
		if pair.size() == 2 and SettingsService.set_value(pair[0], parse_setting_value(pair[1])):
			accepted += 1
		else:
			printerr("playtest: setting not accepted: %s" % arg)
	return accepted


## The stage a `--stage=<id>` argument names, or null (none given, or no such stage).
static func launch_stage(args: PackedStringArray) -> StageData:
	for arg: String in args:
		if not arg.begins_with("--stage="):
			continue
		var id: String = arg.substr(8)
		var path: String = "res://data/stages/%s.tres" % id
		var valid: bool = not id.is_empty() and id.is_valid_ascii_identifier()
		if valid and ResourceLoader.exists(path):
			var stage: StageData = load(path) as StageData
			if stage != null:
				return stage
		printerr("playtest: no such stage: %s" % arg)
	return null


## "true"/"false" to bool, whole numbers to int, anything else stays text.
static func parse_setting_value(text: String) -> Variant:
	if text == "true" or text == "false":
		return text == "true"
	if text.is_valid_int():
		return text.to_int()
	return text


func _describe() -> String:
	var lines: PackedStringArray = []
	lines.append(
		(
			"frame %.2f ms avg  %.2f ms worst"
			% [stats.frame_average(WINDOW) / 1000.0, stats.frame_worst(WINDOW) / 1000.0]
		)
	)
	lines.append(
		(
			"tick  %.3f ms avg  %.3f ms worst"
			% [stats.tick_average(WINDOW) / 1000.0, stats.tick_worst(WINDOW) / 1000.0]
		)
	)
	lines.append(
		(
			"view  %.3f ms avg  %.3f ms worst"
			% [stats.view_average(WINDOW) / 1000.0, stats.view_worst(WINDOW) / 1000.0]
		)
	)
	lines.append("hash  %s" % _hash_text)
	for slot: int in range(SlotManager.MAX_SLOTS):
		if GameSession.last_frames.has(slot):
			var f: InputFrame = GameSession.last_frames[slot]
			lines.append("P%d %s" % [slot + 1, str(f)])
	return "\n".join(lines)


func _build() -> void:
	_panel = Label.new()
	_panel.position = Vector2(8, 8)
	_panel.add_theme_font_size_override("font_size", 16)
	_panel.add_theme_color_override("font_outline_color", Color.BLACK)
	_panel.add_theme_constant_override("outline_size", 4)
	_panel.visible = false
	add_child(_panel)
	_notice = Label.new()
	_notice.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_notice.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_font_size_override("font_size", 18)
	_notice.add_theme_color_override("font_outline_color", Color.BLACK)
	_notice.add_theme_constant_override("outline_size", 4)
	_notice.visible = false
	add_child(_notice)
