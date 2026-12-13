class_name Movement
extends RefCounted
## Moves fighters (business logic model §4): walking, moves that step forward, knockback with
## friction, dodges, jump and launch arcs, thrown bodies. Then clamps every fighter to the
## walkable floor (BR-MOV-01) and every player to the camera's view (BR-MOV-05).


static func step(ctx: CombatCtx, f: Fighter) -> void:
	var cfg: SimConfig = ctx.cfg
	match f.state:
		FighterState.IDLE, FighterState.WALK:
			f.x += f.vx
			f.z += f.vz
		FighterState.ATTACK, FighterState.SUPER, FighterState.TEAM_ATTACK:
			if f.move_id >= 0:
				var moving_until: int = (
					ctx.move_field(f, MoveTable.M_STARTUP) + ctx.move_field(f, MoveTable.M_ACTIVE)
				)
				if f.move_tick < moving_until:
					f.x += f.facing * ctx.move_field(f, MoveTable.M_STEP_X)
		FighterState.HITSTUN, FighterState.BLOCKSTUN, FighterState.STAGGER:
			_slide(f, cfg)
		FighterState.KNOCKDOWN, FighterState.GETUP, FighterState.GRAB_WHIFF:
			_slide(f, cfg)
		FighterState.DODGE:
			var t: int = f.state_tick
			if t >= cfg.dodge_startup and t < cfg.dodge_startup + cfg.dodge_invuln:
				f.x += f.dodge_dx * cfg.dodge_speed
				f.z += Fx.floor_div(f.dodge_dz * cfg.dodge_speed * 2, 3)
		FighterState.SIDESTEP:
			f.z += f.dodge_dz * cfg.sidestep_speed
		FighterState.JUMP, FighterState.AIR_ATTACK, FighterState.LAUNCHED, FighterState.THROWN:
			f.x += f.vx
			f.z += f.vz
			f.y += f.vy
			f.vy -= cfg.gravity
			if f.y <= 0:
				f.y = 0
				_land(ctx, f)
		_:
			# BLOCK, PARRY, PARRY_RECOVERY, GRABBING and HELD don't move on their own.
			pass
	clamp_to_floor(ctx, f)
	if f.is_player():
		clamp_to_view(ctx, f)


static func clamp_to_floor(ctx: CombatCtx, f: Fighter) -> void:
	var w: WorldState = ctx.world
	f.x = Fx.clampi(f.x, w.min_x, w.max_x)
	f.z = Fx.clampi(f.z, w.min_z, w.max_z)


static func clamp_to_view(ctx: CombatCtx, f: Fighter) -> void:
	var w: WorldState = ctx.world
	var half: int = CombatCtx.VIEW_HALF - ctx.cfg.camera_margin
	f.x = Fx.clampi(f.x, w.camera_x - half, w.camera_x + half)


static func _land(ctx: CombatCtx, f: Fighter) -> void:
	match f.state:
		FighterState.JUMP:
			f.vx = 0
			f.vz = 0
			f.vy = 0
			ctx.enter(f, FighterState.IDLE)
			ctx.emit(CombatEvents.LANDED, {"fighter": f.id})
		FighterState.AIR_ATTACK:
			f.vx = 0
			f.vz = 0
			f.vy = 0
			ctx.clear_move(f)
			f.landing_lag = ctx.cfg.landing_lag
			ctx.enter(f, FighterState.IDLE)
			ctx.emit(CombatEvents.LANDED, {"fighter": f.id})
		FighterState.LAUNCHED, FighterState.THROWN:
			f.vx = 0
			f.vz = 0
			f.vy = 0
			f.untouchable = false
			f.juggle_hits = 0
			f.thrown_by = -1
			f.thrown_damage = 0
			ctx.enter(f, FighterState.KNOCKDOWN)
			ctx.emit(CombatEvents.KNOCKED_DOWN, {"fighter": f.id})


## Knockback slide: moves by the velocity, then friction slows it.
static func _slide(f: Fighter, cfg: SimConfig) -> void:
	f.x += f.vx
	f.z += f.vz
	f.vx = _toward_zero(f.vx, cfg.friction)
	f.vz = _toward_zero(f.vz, cfg.friction)


static func _toward_zero(v: int, by: int) -> int:
	if v > 0:
		return maxi(0, v - by)
	if v < 0:
		return mini(0, v + by)
	return 0
