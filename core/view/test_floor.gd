class_name TestFloorView
extends Node2D
## U1 test floor (VIEW): a flat floor band and one box per active slot, moving in x and depth.
## Draws the latest simulation state each frame (PAT-PRF-02: positions from Fx.to_px_floor).
## Each box also has a P1 to P4 tag (PlayerTags, on the text layer), so players are not told
## apart by colour alone.

const BOX_SIZE: Vector2i = Vector2i(16, 24)
const DRIFTER_SIZE: Vector2i = Vector2i(8, 8)
const SKY: Color = Color(0.09, 0.08, 0.1)
const FLOOR: Color = Color(0.2, 0.17, 0.15)
const FLOOR_EDGE: Color = Color(0.3, 0.25, 0.2)
const DRIFTER: Color = Color(0.4, 0.4, 0.42)
const SLOT_COLOURS: Array[Color] = [
	Color(0.62, 0.2, 0.17),
	Color(0.24, 0.36, 0.6),
	Color(0.3, 0.5, 0.25),
	Color(0.72, 0.6, 0.25),
]

var state: WorldState = null


func show_state(s: WorldState) -> void:
	state = s
	queue_redraw()


## Floor band in native pixels (box feet stand on it, so it extends one box above max depth).
static func floor_rect(s: WorldState) -> Rect2i:
	var left: int = Fx.to_px_floor(s.min_x) - (BOX_SIZE.x >> 1)
	var right: int = Fx.to_px_floor(s.max_x) + (BOX_SIZE.x >> 1)
	var top: int = Fx.to_px_floor(s.min_z) - 8
	var bottom: int = Fx.to_px_floor(s.max_z) + 4
	return Rect2i(left, top, right - left, bottom - top)


## Box for an entity in native pixels: centred on x, feet at depth z.
static func entity_rect(e: SimEntity) -> Rect2i:
	var box: Vector2i = BOX_SIZE if e.kind == SimEntity.KIND_PLAYER_BOX else DRIFTER_SIZE
	var px: int = Fx.to_px_floor(e.x)
	var pz: int = Fx.to_px_floor(e.z)
	return Rect2i(px - (box.x >> 1), pz - box.y, box.x, box.y)


## Player boxes by slot (native pixels), for the tags.
static func player_rects(s: WorldState) -> Dictionary:
	var out: Dictionary = {}
	if s == null:
		return out
	for e: SimEntity in s.players():
		out[e.slot] = entity_rect(e)
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(ScreenScale.NATIVE)), SKY)
	if state == null:
		return
	var band: Rect2i = floor_rect(state)
	draw_rect(Rect2(band), FLOOR)
	draw_rect(Rect2(band.position, Vector2(band.size.x, 1)), FLOOR_EDGE)
	# Draw in depth order so nearer boxes cover farther ones.
	var order: Array[SimEntity] = []
	for i: int in range(state.entity_count):
		order.append(state.entities[i])
	order.sort_custom(
		func(a: SimEntity, b: SimEntity) -> bool: return a.z < b.z or (a.z == b.z and a.id < b.id)
	)
	for e: SimEntity in order:
		var colour: Color = DRIFTER
		if e.kind == SimEntity.KIND_PLAYER_BOX:
			colour = SLOT_COLOURS[e.slot]
		var r: Rect2i = entity_rect(e)
		draw_rect(Rect2(r), colour)
		draw_rect(Rect2(r), colour.lightened(0.3), false, 1.0)
