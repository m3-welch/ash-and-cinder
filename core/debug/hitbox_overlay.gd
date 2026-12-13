class_name HitboxOverlay
extends Node2D
## Playtest overlay (F4): active hitboxes as red outlines, hurtboxes as blue, and each
## fighter's ±8 px depth band as a faint line under it. Hidden until toggled; reads state only.

const HIT: Color = Color(1, 0.2, 0.2)
const HURT: Color = Color(0.3, 0.55, 1)
const DEPTH: Color = Color(1, 1, 1, 0.25)

var state: WorldState = null
var moves: MoveTable = null
var depth_tolerance_px: int = 8


func _ready() -> void:
	visible = false


func toggle() -> void:
	visible = not visible
	queue_redraw()


func show_state(s: WorldState, m: MoveTable) -> void:
	state = s
	moves = m
	if visible:
		queue_redraw()


## Active hitboxes of a fighter in world pixels (x, top-down y), for the overlay and tests.
static func hitbox_rects(f: Fighter, m: MoveTable) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	if m == null or f.move_id < 0:
		return out
	var feet: int = Fx.to_px_floor(f.z) - Fx.to_px_floor(f.y)
	for r: int in range(m.row_count(f.move_id)):
		if f.move_tick < m.row(f.move_id, r, MoveTable.R_FROM):
			continue
		if f.move_tick > m.row(f.move_id, r, MoveTable.R_TO):
			continue
		var w: int = Fx.to_px_floor(m.row(f.move_id, r, MoveTable.R_W))
		var h: int = Fx.to_px_floor(m.row(f.move_id, r, MoveTable.R_H))
		var cx: int = Fx.to_px_floor(f.x + f.facing * m.row(f.move_id, r, MoveTable.R_OX))
		var oy: int = Fx.to_px_floor(m.row(f.move_id, r, MoveTable.R_OY))
		out.append(Rect2i(cx - (w >> 1), feet - oy - h, w, h))
	return out


func _draw() -> void:
	if state == null:
		return
	for i: int in range(state.fighter_count):
		var f: Fighter = state.fighters[i]
		var x: int = Fx.to_px_floor(f.x)
		var z: int = Fx.to_px_floor(f.z)
		var w: int = Fx.to_px_floor(f.hurt_w)
		var h: int = Fx.to_px_floor(f.hurt_h)
		var feet: int = z - Fx.to_px_floor(f.y)
		draw_line(Vector2(x, z - depth_tolerance_px), Vector2(x, z + depth_tolerance_px), DEPTH)
		draw_rect(Rect2(x - (w >> 1), feet - h, w, h), HURT, false, 1.0)
		for r: Rect2i in hitbox_rects(f, moves):
			draw_rect(Rect2(r), HIT, false, 1.0)
