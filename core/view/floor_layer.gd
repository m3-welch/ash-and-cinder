class_name FloorLayer
extends Node2D
## The floor band and the blood floor marks (BR-FX-01). Marks are records in a fixed array,
## added by FxView and drawn here; they fade over 4 seconds.

const SKY: Color = Color(0.09, 0.08, 0.1)
const FLOOR: Color = Color(0.2, 0.17, 0.15)
const FLOOR_EDGE: Color = Color(0.3, 0.25, 0.2)
const MARK: Color = Color(0.32, 0.03, 0.04)
const MARKS: int = 16
const MARK_FRAMES: int = 240

var state: WorldState = null
## Floor marks: position (whole pixels), size and frames left. Unused when frames left is 0.
var mark_pos: Array[Vector2i] = []
var mark_size: PackedInt32Array = PackedInt32Array()
var mark_left: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	mark_pos.resize(MARKS)
	mark_size.resize(MARKS)
	mark_left.resize(MARKS)


func show_state(s: WorldState) -> void:
	state = s
	for i: int in range(MARKS):
		if mark_left[i] > 0:
			mark_left[i] -= 1
	queue_redraw()


## Adds a mark, reusing the one with the least time left when all are in use.
func add_mark(at: Vector2i, size: int) -> void:
	var slot: int = 0
	for i: int in range(MARKS):
		if mark_left[i] < mark_left[slot]:
			slot = i
	mark_pos[slot] = at
	mark_size[slot] = size
	mark_left[slot] = MARK_FRAMES


func active_marks() -> int:
	var n: int = 0
	for i: int in range(MARKS):
		if mark_left[i] > 0:
			n += 1
	return n


## The floor band in world pixels: fighters' feet stand on it.
static func floor_rect(s: WorldState) -> Rect2i:
	var left: int = Fx.to_px_floor(s.min_x) - 16
	var right: int = Fx.to_px_floor(s.max_x) + 16
	var top: int = Fx.to_px_floor(s.min_z) - 8
	var bottom: int = Fx.to_px_floor(s.max_z) + 4
	return Rect2i(left, top, right - left, bottom - top)


func _draw() -> void:
	var left: int = 0 if state == null else CameraView.left_edge_px(state.camera_x)
	draw_rect(Rect2(Vector2(left - 8, -8), Vector2(ScreenScale.NATIVE + Vector2i(16, 16))), SKY)
	if state == null:
		return
	var band: Rect2i = floor_rect(state)
	draw_rect(Rect2(band), FLOOR)
	draw_rect(Rect2(band.position, Vector2(band.size.x, 1)), FLOOR_EDGE)
	for i: int in range(MARKS):
		if mark_left[i] <= 0:
			continue
		var c: Color = MARK
		c.a = 0.8 * mark_left[i] / MARK_FRAMES
		var s: int = mark_size[i]
		draw_rect(Rect2(mark_pos[i] - Vector2i(s, s >> 2), Vector2i(s * 2, maxi(1, s >> 1))), c)
