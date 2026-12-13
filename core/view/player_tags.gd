class_name PlayerTags
extends Control
## P1 to P4 tags above each player's box, drawn at screen resolution on the text layer
## (BR-VID-03), so players are told apart by text as well as colour.

var _labels: Array[Label] = []
var _scale: int = 1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for slot: int in range(SlotManager.MAX_SLOTS):
		var l := Label.new()
		l.text = Loc.t("hud.player_tag", {"n": slot + 1})
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 4)
		l.visible = false
		add_child(l)
		_labels.append(l)


func set_scale_factor(factor: int) -> void:
	_scale = factor
	for l: Label in _labels:
		l.add_theme_font_size_override("font_size", 6 * factor)


## [param rects]: slot to box rectangle in native pixels.
func show_rects(rects: Dictionary) -> void:
	for slot: int in range(_labels.size()):
		var l: Label = _labels[slot]
		if not rects.has(slot):
			l.visible = false
			continue
		var r: Rect2i = rects[slot]
		l.visible = true
		l.reset_size()
		var centre_x: float = float((r.position.x + (r.size.x >> 1)) * _scale)
		l.position = Vector2(centre_x - l.size.x * 0.5, float(r.position.y * _scale) - l.size.y)
