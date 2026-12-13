class_name PlayerGauges
extends Node2D
## Placeholder HUD (US-11): a health bar and a 3-segment meter per joined player, in the
## screen corners (P1 top left, P2 top right, P3 bottom left, P4 bottom right). A full
## segment is solid and a filling one an outline with its fill, so the meter doesn't rely on
## colour. On "not ready" the player's meter shakes. Reads the state only; assists are never
## shown (US-36). One drawing node for all four players.

const SIZE: Vector2i = Vector2i(84, 13)
const MARGIN: int = 4
const HEALTH_H: int = 4
const SEGMENT_W: int = 26
const SEGMENT_H: int = 5
const SHAKE_FRAMES: int = 12
const BACK: Color = Color(0, 0, 0, 0.55)
const HEALTH: Color = Color(0.75, 0.2, 0.18)
const HEALTH_LOST: Color = Color(0.3, 0.12, 0.1)
const METER: Color = Color(0.95, 0.78, 0.3)

var state: WorldState = null
var segment: int = 1000
var _shake_left: Array[int] = [0, 0, 0, 0]
var _frame: int = 0


func show_state(s: WorldState, meter_segment: int = 1000) -> void:
	state = s
	segment = maxi(1, meter_segment)
	_frame += 1
	for i: int in range(4):
		if _shake_left[i] > 0:
			_shake_left[i] -= 1
	queue_redraw()


## Not-ready feedback (BR-MTR-03, BR-TEAM-02): shakes that player's meter.
func on_events(result: TickResult) -> void:
	if state == null:
		return
	for e: SimEvent in result.events:
		if e.type == CombatEvents.SUPER_NOT_READY or e.type == CombatEvents.TEAM_ATTACK_UNAVAILABLE:
			var id: int = e.payload.get("fighter", -1)
			var f: Fighter = state.by_id(id)
			if f != null and f.is_player() and f.slot >= 0 and f.slot < 4:
				_shake_left[f.slot] = SHAKE_FRAMES


func is_shaking(slot: int) -> bool:
	return _shake_left[slot] > 0


## Full segments and the per-mille fill of the next one, for [param meter].
static func segments(meter: int, per_segment: int) -> Vector2i:
	var full: int = Fx.floor_div(meter, per_segment)
	var rest: int = meter - full * per_segment
	return Vector2i(full, Fx.floor_div(rest * 1000, per_segment))


## Top-left corner of a slot's gauge in native pixels.
static func corner(slot: int) -> Vector2i:
	var right: bool = (slot & 1) == 1
	var bottom: bool = slot >= 2
	var x: int = ScreenScale.NATIVE.x - SIZE.x - MARGIN if right else MARGIN
	var y: int = ScreenScale.NATIVE.y - SIZE.y - MARGIN if bottom else MARGIN
	return Vector2i(x, y)


func _draw() -> void:
	if state == null:
		return
	for f: Fighter in state.players():
		if f.slot < 0 or f.slot >= 4:
			continue
		_draw_gauge(f)


func _draw_gauge(f: Fighter) -> void:
	var at: Vector2i = corner(f.slot)
	draw_rect(Rect2(at, SIZE), BACK)
	var font: Font = ThemeDB.fallback_font
	var tag: String = Loc.t("hud.player_tag", {"n": f.slot + 1})
	draw_string(font, Vector2(at.x + 2, at.y + 9), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	var bar := Rect2i(at.x + 18, at.y + 2, SIZE.x - 20, HEALTH_H)
	draw_rect(Rect2(bar), HEALTH_LOST)
	var w: int = Fx.floor_div(bar.size.x * maxi(0, f.health), maxi(1, f.health_max))
	draw_rect(Rect2(bar.position, Vector2i(w, HEALTH_H)), HEALTH)
	var seg: Vector2i = segments(f.meter, segment)
	var shake: int = 0
	if _shake_left[f.slot] > 0:
		shake = 1 if (_frame & 2) == 0 else -1
	for i: int in range(3):
		var r := Rect2i(at.x + 18 + i * (SEGMENT_W + 1) + shake, at.y + 7, SEGMENT_W - 1, SEGMENT_H)
		if i < seg.x:
			draw_rect(Rect2(r), METER)
		else:
			draw_rect(Rect2(r), METER, false, 1.0)
			if i == seg.x and seg.y > 0:
				var fill: int = Fx.floor_div((r.size.x - 2) * seg.y, 1000)
				draw_rect(
					Rect2(r.position + Vector2i(1, 1), Vector2i(fill, r.size.y - 2)),
					METER.darkened(0.35)
				)
