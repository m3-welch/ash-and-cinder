class_name ShadowLayer
extends Node2D
## One shadow per fighter on the floor at its depth, shrinking a little with height, so a
## jumping fighter's position on the floor stays clear (US-05).

const SHADOW: Color = Color(0, 0, 0, 0.35)

var state: WorldState = null


func show_state(s: WorldState) -> void:
	state = s
	queue_redraw()


## Shadow half-width in pixels for a fighter of [param hurt_w_px] at height [param y_px].
static func shadow_half_width(hurt_w_px: int, y_px: int) -> int:
	return maxi(3, (hurt_w_px >> 1) - Fx.floor_div(maxi(0, y_px), 12))


func _draw() -> void:
	if state == null:
		return
	for i: int in range(state.fighter_count):
		var f: Fighter = state.fighters[i]
		var hw: int = shadow_half_width(Fx.to_px_floor(f.hurt_w), Fx.to_px_floor(f.y))
		var x: int = Fx.to_px_floor(f.x)
		var z: int = Fx.to_px_floor(f.z)
		draw_rect(Rect2(x - hw, z - 1, hw * 2, 3), SHADOW)
