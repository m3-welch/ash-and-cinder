class_name ShellUi
extends Control
## U1 placeholder shell (frontend-components): Title, Join and Pause panels, plus the saving
## indicator. All text comes from translation keys (BR-SET-05). The full menus arrive in U5
## and U7.

const PANEL_NONE: StringName = &"none"
const PANEL_TITLE: StringName = &"title"
const PANEL_JOIN: StringName = &"join"
const PANEL_PAUSE: StringName = &"pause"
## The saving indicator stays up at least this long (BR-SAVE-05).
const SAVING_MIN_SEC: float = 0.5

var notice_key: String = ""

var _title: VBoxContainer
var _title_notice: Label
var _join: VBoxContainer
var _join_slots: Array[Label] = []
var _join_message: Label
var _pause: VBoxContainer
var _pause_resume: Label
var _pause_quit: Label
var _pause_desktop: Label
var _pause_disconnected: Label
var _pause_hint: Label
var _saving: Label
var _saving_left: float = 0.0
var _saving_active: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	GameSession.flow_changed.connect(_on_flow_changed)
	GameSession.slots_changed.connect(refresh)
	GameSession.join_refused.connect(_on_join_refused)
	SaveService.notice.connect(_on_notice)
	SaveService.saving_started.connect(_on_saving_started)
	SaveService.saving_finished.connect(_on_saving_finished)
	refresh()


## Which panel is showing.
func visible_panel() -> StringName:
	if _title.visible:
		return PANEL_TITLE
	if _join.visible:
		return PANEL_JOIN
	if _pause.visible:
		return PANEL_PAUSE
	return PANEL_NONE


func set_notice(key: String) -> void:
	notice_key = key
	refresh()


func notice_text() -> String:
	return _title_notice.text if _title_notice.visible else ""


func join_slot_text(slot: int) -> String:
	return _join_slots[slot].text


func join_message() -> String:
	return _join_message.text


func saving_visible() -> bool:
	return _saving.visible


func refresh() -> void:
	var state: AppFlow.State = GameSession.flow.state
	_title.visible = state == AppFlow.State.TITLE
	_join.visible = state == AppFlow.State.JOIN
	_pause.visible = state == AppFlow.State.PAUSED
	_title_notice.visible = not notice_key.is_empty()
	if _title_notice.visible:
		_title_notice.text = Loc.t(notice_key)
	if _join.visible:
		_refresh_join()
	if _pause.visible:
		_refresh_pause()


func _refresh_join() -> void:
	for slot: int in range(SlotManager.MAX_SLOTS):
		var tag: String = Loc.t("join.slot", {"n": slot + 1})
		var dev: DeviceRef = InputService.slots.device(slot)
		var line: String = Loc.t("join.empty")
		if dev != null:
			line = Loc.t("join.joined", {"device": _device_name(dev)})
		_join_slots[slot].text = "%s\n%s" % [tag, line]


func _refresh_pause() -> void:
	var waiting: Array[int] = InputService.slots.disconnected_slots()
	var can_resume: bool = GameSession.can_resume()
	_pause_resume.visible = can_resume
	# While Resume is not offered (a controller is missing), nothing is marked until the player
	# moves: Accept then does nothing, so no one quits by accident.
	var marked: int = GameSession.pause_selection
	_pause_resume.text = _menu_line(Loc.t("pause.resume"), marked == GameSession.PAUSE_RESUME)
	_pause_quit.text = _menu_line(Loc.t("pause.quit"), marked == GameSession.PAUSE_QUIT)
	_pause_desktop.text = _menu_line(Loc.t("pause.desktop"), marked == GameSession.PAUSE_DESKTOP)
	var lines: PackedStringArray = []
	for slot: int in waiting:
		lines.append(Loc.t("pause.disconnected", {"n": slot + 1}))
	_pause_disconnected.text = "\n".join(lines)
	_pause_disconnected.visible = not waiting.is_empty()
	_pause_hint.visible = not waiting.is_empty()


static func _menu_line(text: String, selected: bool) -> String:
	return ("> %s <" % text) if selected else text


static func _device_name(dev: DeviceRef) -> String:
	if dev.is_keyboard():
		return Loc.t("device.keyboard")
	if not dev.display_name.is_empty():
		return dev.display_name
	return Loc.t("device.controller")


func _process(delta: float) -> void:
	if _saving.visible and not _saving_active:
		_saving_left -= delta
		if _saving_left <= 0.0:
			_saving.visible = false


func _on_flow_changed(_from: StringName, to: StringName) -> void:
	if to == &"JOIN" or to == &"TITLE":
		_join_message.text = ""
	refresh()


func _on_join_refused(_dev: DeviceRef, reason: SlotManager.JoinResult) -> void:
	match reason:
		SlotManager.JoinResult.REFUSED_KEYBOARD:
			_join_message.text = Loc.t("join.keyboard_taken")
		SlotManager.JoinResult.FULL:
			_join_message.text = Loc.t("join.full")
		_:
			_join_message.text = ""


func _on_notice(key: String) -> void:
	set_notice(key)


func _on_saving_started() -> void:
	_saving_active = true
	_saving_left = SAVING_MIN_SEC
	_saving.visible = true


func _on_saving_finished(_ok: bool) -> void:
	_saving_active = false


func _build() -> void:
	_title = _panel()
	_title.add_child(_label(Loc.t("game.title"), 48))
	_title.add_child(_label(Loc.t("title.prompt"), 24))
	_title_notice = _label("", 18)
	_title_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_notice.custom_minimum_size = Vector2(720, 0)
	_title_notice.add_theme_color_override("font_color", Color(0.9, 0.7, 0.45))
	_title.add_child(_title_notice)

	_join = _panel()
	_join.add_child(_label(Loc.t("join.heading"), 36))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	for slot: int in range(SlotManager.MAX_SLOTS):
		var l: Label = _label("", 20)
		l.custom_minimum_size = Vector2(220, 80)
		_join_slots.append(l)
		row.add_child(l)
	_join.add_child(row)
	_join_message = _label("", 20)
	_join_message.add_theme_color_override("font_color", Color(0.9, 0.55, 0.45))
	_join.add_child(_join_message)
	_join.add_child(_label(Loc.t("join.start_hint"), 20))

	_pause = _panel()
	_pause.add_child(_label(Loc.t("pause.heading"), 36))
	_pause_resume = _label("", 24)
	_pause.add_child(_pause_resume)
	_pause_quit = _label("", 24)
	_pause.add_child(_pause_quit)
	_pause_desktop = _label("", 24)
	_pause.add_child(_pause_desktop)
	_pause_disconnected = _label("", 22)
	_pause.add_child(_pause_disconnected)
	_pause_hint = _label(Loc.t("pause.reconnect_hint"), 18)
	_pause.add_child(_pause_hint)

	_saving = _label(Loc.t("notice.saving"), 18)
	_saving.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_saving.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_saving.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_saving.visible = false
	add_child(_saving)


func _panel() -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	box.visibility_changed.connect(func() -> void: shade.visible = box.visible)
	add_child(shade)
	add_child(box)
	return box


static func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l
