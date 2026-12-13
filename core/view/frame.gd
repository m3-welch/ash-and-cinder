class_name ViewFrame
extends Control
## Placeholder decorative frame (BR-VID-02): fills the space around the game area, with a plain
## dark border and a small corner ornament, drawn at the same whole-number scale as the game.
## The final frame art follows the U3 style references.

const BACKGROUND: Color = Color(0.05, 0.04, 0.04)
const BORDER: Color = Color(0.22, 0.17, 0.13)
const ORNAMENT: Color = Color(0.45, 0.32, 0.18)
## Border thickness and ornament size in native pixels.
const BORDER_PX: int = 2
const ORNAMENT_PX: int = 4

var layout: ScreenScale = ScreenScale.new()


func set_layout(new_layout: ScreenScale) -> void:
	layout = new_layout
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	var k: int = layout.factor
	var a: Rect2i = layout.area
	var b: int = BORDER_PX * k
	var outer := Rect2i(a.position - Vector2i(b, b), a.size + Vector2i(b * 2, b * 2))
	draw_rect(Rect2(outer), BORDER)
	var o: int = ORNAMENT_PX * k
	for corner: Vector2i in [
		outer.position,
		Vector2i(outer.end.x - o, outer.position.y),
		Vector2i(outer.position.x, outer.end.y - o),
		outer.end - Vector2i(o, o),
	]:
		draw_rect(Rect2(Vector2(corner), Vector2(o, o)), ORNAMENT)
