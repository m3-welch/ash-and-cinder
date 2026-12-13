class_name CameraView
extends Node2D
## The fight's camera (VIEW-03): offsets the world so the simulation's camera x is centred, at
## whole pixels and without smoothing (US-39), plus screen shake from FxView (BR-FX-02).
## Passes the latest state to every layer under it, back to front.

@onready var floor_layer: FloorLayer = $FloorLayer
@onready var shadow_layer: ShadowLayer = $ShadowLayer
@onready var fighter_layer: FighterLayer = $FighterLayer
@onready var fx_view: FxView = $FxLayer
@onready var hitbox_overlay: HitboxOverlay = $HitboxOverlay


## World x (whole pixels) at the left edge of the view for this camera x (fixed point).
static func left_edge_px(camera_x: int) -> int:
	return Fx.to_px_floor(camera_x) - (ScreenScale.NATIVE.x >> 1)


func show_state(s: WorldState, moves: MoveTable) -> void:
	var shake: Vector2i = fx_view.shake_offset() if fx_view != null else Vector2i.ZERO
	var left: int = 0 if s == null else left_edge_px(s.camera_x)
	position = Vector2(-left + shake.x, shake.y)
	floor_layer.show_state(s)
	shadow_layer.show_state(s)
	fighter_layer.show_state(s, moves)
	hitbox_overlay.show_state(s, moves)
