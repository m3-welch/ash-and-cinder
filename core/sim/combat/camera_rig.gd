class_name CameraRig
extends RefCounted
## The camera follow (business logic model §4; fight zones come in U5). The camera's centre
## follows the midpoint of the leftmost and rightmost players and stays inside the stage. It
## is simulation state, because it limits where players can go (BR-MOV-05).


static func update(ctx: CombatCtx) -> void:
	var w: WorldState = ctx.world
	var found: bool = false
	var lo: int = 0
	var hi: int = 0
	for i: int in range(w.fighter_count):
		var f: Fighter = w.fighters[i]
		if not f.is_player():
			continue
		if not found:
			lo = f.x
			hi = f.x
			found = true
		else:
			lo = mini(lo, f.x)
			hi = maxi(hi, f.x)
	if found:
		w.camera_x = Fx.clampi(Fx.floor_div(lo + hi, 2), w.camera_min, w.camera_max)


## Sets the camera's range from the stage width (fixed point) and centres it at the left.
static func setup(w: WorldState, stage_width: int) -> void:
	w.camera_min = CombatCtx.VIEW_HALF
	w.camera_max = maxi(CombatCtx.VIEW_HALF, stage_width - CombatCtx.VIEW_HALF)
	w.camera_x = w.camera_min
