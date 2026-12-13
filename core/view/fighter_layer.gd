class_name FighterLayer
extends Node2D
## WorldView (VIEW-01, basic): one drawing node for every fighter (NFR design Q3).
##
## A stand-in is a rectangle with a notch on its facing side and a P1 to P4 tag (PlayerTags),
## so players are not told apart by colour alone. The outline is thicker in an attack's active
## frames and dashed while invulnerable; a knocked-down fighter lies flat. Dummies are grey with
## a mode letter. Fighters in hit-stop shake 1 px. Draw order: depth, then id (BR-MOV-04).

const SLOT_COLOURS: Array[Color] = [
	Color(0.62, 0.2, 0.17),
	Color(0.24, 0.36, 0.6),
	Color(0.3, 0.5, 0.25),
	Color(0.72, 0.6, 0.25),
]
const DUMMY: Color = Color(0.42, 0.42, 0.45)
const MODE_KEYS: Array[String] = ["dummy.mode.stand", "dummy.mode.block", "dummy.mode.attack"]

var state: WorldState = null
var moves: MoveTable = null
## Frames drawn so far (for the hit-stop shiver and dashes).
var frame: int = 0
## Reused draw order (fighter indices).
var _order := PackedInt32Array()


func show_state(s: WorldState, m: MoveTable) -> void:
	state = s
	moves = m
	frame += 1
	queue_redraw()


## Fighter indices sorted by depth, then id (BR-MOV-04).
static func draw_order(s: WorldState, out: PackedInt32Array) -> void:
	out.resize(0)
	for i: int in range(s.fighter_count):
		var f: Fighter = s.fighters[i]
		var at: int = out.size()
		out.append(i)
		while at > 0:
			var g: Fighter = s.fighters[out[at - 1]]
			if g.z < f.z or (g.z == f.z and g.id < f.id):
				break
			out[at] = out[at - 1]
			at -= 1
		out[at] = i


## The fighter's body in world pixels: feet at (x, z - y), lying flat when knocked down.
static func body_rect(f: Fighter) -> Rect2i:
	var w: int = Fx.to_px_floor(f.hurt_w)
	var h: int = Fx.to_px_floor(f.hurt_h)
	var x: int = Fx.to_px_floor(f.x)
	var feet: int = Fx.to_px_floor(f.z) - Fx.to_px_floor(f.y)
	if f.state == FighterState.KNOCKDOWN or (f.state == FighterState.GETUP and f.state_tick < 10):
		return Rect2i(x - (h >> 1), feet - (w >> 1), h, w >> 1)
	return Rect2i(x - (w >> 1), feet - h, w, h)


## Body rectangles of the players by slot, in screen pixels, for the P1 to P4 tags.
static func player_rects(s: WorldState) -> Dictionary:
	var out: Dictionary = {}
	if s == null:
		return out
	var left: int = CameraView.left_edge_px(s.camera_x)
	for f: Fighter in s.players():
		var r: Rect2i = body_rect(f)
		r.position.x -= left
		out[f.slot] = r
	return out


func _draw() -> void:
	if state == null:
		return
	draw_order(state, _order)
	for i: int in _order:
		_draw_fighter(state.fighters[i])


func _draw_fighter(f: Fighter) -> void:
	var r: Rect2i = body_rect(f)
	if f.hitstop > 0:
		r.position.x += 1 if (frame & 2) == 0 else -1
	var colour: Color = DUMMY
	if f.is_player():
		colour = SLOT_COLOURS[clampi(f.slot, 0, 3)]
	if f.ko:
		colour = colour.darkened(0.4)
	draw_rect(Rect2(r), colour)
	# Notch on the facing side.
	var nx: int = r.position.x + r.size.x if f.facing > 0 else r.position.x - 3
	draw_rect(Rect2(nx, r.position.y + 6, 3, 4), colour.lightened(0.2))
	var line: Color = colour.lightened(0.45)
	var thick: float = 1.0
	if _in_active_frames(f):
		thick = 2.0
		line = Color(1, 0.93, 0.75)
	var invulnerable: bool = f.invuln > 0 or f.untouchable or f.state == FighterState.DODGE
	if invulnerable and (frame & 4) == 0:
		line.a = 0.25
	draw_rect(Rect2(r), line, false, thick)
	if f.kind == Fighter.KIND_DUMMY:
		var font: Font = ThemeDB.fallback_font
		var key: String = MODE_KEYS[clampi(f.dummy_mode, 0, 2)]
		draw_string(font, Vector2(r.position.x + 2, r.position.y + 10), Loc.t(key), 0, -1, 8)


func _in_active_frames(f: Fighter) -> bool:
	if moves == null or f.move_id < 0:
		return false
	var startup: int = moves.get_move(f.move_id, MoveTable.M_STARTUP)
	var active: int = moves.get_move(f.move_id, MoveTable.M_ACTIVE)
	return f.move_tick >= startup and f.move_tick < startup + active
