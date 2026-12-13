class_name ScreenScaler
extends Control
## Script on ScreenRoot (VIEW-03). On every resize: works out the whole-number scale, sizes and
## centres GameArea, and tells Frame and TextLayer the new game area (BR-VID-01 to 03).

signal layout_changed(layout: ScreenScale)

@export var game_area: SubViewportContainer
@export var frame: ViewFrame
@export var text_layer: Control

var layout: ScreenScale = ScreenScale.new()


func _ready() -> void:
	resized.connect(apply_layout)
	apply_layout()


func apply_layout() -> void:
	apply_window(Vector2i(int(size.x), int(size.y)))


## Lays out for a window of [param window] pixels.
func apply_window(window: Vector2i) -> void:
	layout = ScreenScale.for_window(window)
	if game_area != null:
		game_area.stretch = true
		game_area.stretch_shrink = layout.factor
		game_area.position = Vector2(layout.area.position)
		game_area.size = Vector2(layout.area.size)
	if text_layer != null:
		text_layer.position = Vector2(layout.area.position)
		text_layer.size = Vector2(layout.area.size)
	if frame != null:
		frame.set_layout(layout)
	layout_changed.emit(layout)
