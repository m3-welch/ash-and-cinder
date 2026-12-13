class_name GrabSystem
extends RefCounted
## Grab and throw (US-08; business logic model §10, BR-GRB-01 to 08).
##
## A grab links two fighters: holder.holding = target.id and target.held_by = holder.id, always
## set and cleared together (P23). A hold lasts at most SimConfig.grab_hold_ticks.


## The LIGHT + HEAVY chord came out: grab the nearest valid target in reach, or whiff.
static func try_grab(ctx: CombatCtx, f: Fighter) -> void:
	f.vx = 0
	f.vz = 0
	var t: Fighter = find_target(ctx, f)
	if t == null:
		ctx.enter(f, FighterState.GRAB_WHIFF)
		ctx.emit(CombatEvents.WHIFFED, {"fighter": f.id, "move": -1})
		return
	CombatResolver.interrupt(ctx, t)
	t.vx = 0
	t.vz = 0
	f.holding = t.id
	f.hold_tick = 0
	f.grab_strikes = 0
	f.strike_timer = 0
	t.held_by = f.id
	t.facing = -f.facing
	ctx.enter(f, FighterState.GRABBING)
	ctx.enter(t, FighterState.HELD)
	place_held(ctx, f, t)
	ctx.emit(CombatEvents.GRAB_STARTED, {"attacker": f.id, "target": t.id})


## The nearest grabbable opponent in front, within reach and depth tolerance (BR-GRB-02, 04,
## 08). Ties go to the lower id.
static func find_target(ctx: CombatCtx, f: Fighter) -> Fighter:
	var w: WorldState = ctx.world
	var best: Fighter = null
	var best_d: int = 0
	for i: int in range(w.fighter_count):
		var t: Fighter = w.fighters[i]
		if t == f or t.team == f.team or not t.grabbable:
			continue
		if t.is_airborne() or t.held_by >= 0 or t.state == FighterState.GRABBING:
			continue
		if not ctx.hurtbox_active(t):
			continue
		if absi(t.z - f.z) > ctx.cfg.depth_tolerance:
			continue
		var d: int = (t.x - f.x) * f.facing
		var reach: int = ((f.hurt_w + t.hurt_w) >> 1) + ctx.cfg.grab_reach
		if d < 0 or d > reach:
			continue
		if best == null or d < best_d:
			best = t
			best_d = d
	return best


## The holder's tick (from ActionStateMachine): hold limit, strikes, throws.
static func step_holder(ctx: CombatCtx, f: Fighter) -> void:
	var t: Fighter = ctx.world.by_id(f.holding)
	if t == null or t.held_by != f.id:
		f.holding = -1
		ActionStateMachine.to_idle(ctx, f)
		return
	f.hold_tick += 1
	if f.hold_tick > ctx.cfg.grab_hold_ticks:
		_break(ctx, f, t)
		return
	var strike: int = ctx.kit(f, MoveTable.KIT_GRAB_STRIKE)
	if f.strike_timer > 0:
		f.strike_timer -= 1
		var total: int = ctx.moves.get_move(strike, MoveTable.M_TOTAL)
		if total - f.strike_timer == ctx.moves.get_move(strike, MoveTable.M_STARTUP):
			_strike(ctx, f, t, strike)
		return
	var now: int = ctx.now()
	var win: int = ctx.cfg.buffer_ticks
	if InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, win, now):
		_throw(ctx, f, t)
		return
	if strike >= 0 and InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, win, now):
		f.strike_timer = ctx.moves.get_move(strike, MoveTable.M_TOTAL)


## Keeps every held fighter just in front of its holder, at the same depth (after movement).
static func place_all(ctx: CombatCtx) -> void:
	var w: WorldState = ctx.world
	for i: int in range(w.fighter_count):
		var f: Fighter = w.fighters[i]
		if f.state != FighterState.GRABBING:
			continue
		var t: Fighter = w.by_id(f.holding)
		if t != null and t.held_by == f.id:
			place_held(ctx, f, t)


static func place_held(ctx: CombatCtx, f: Fighter, t: Fighter) -> void:
	t.x = f.x + f.facing * ((f.hurt_w + t.hurt_w) >> 1)
	t.z = f.z
	t.y = 0
	Movement.clamp_to_floor(ctx, t)


## Ends a grab from the holder's side: both links cleared, the target free (BR-HIT-10).
static func release(ctx: CombatCtx, f: Fighter) -> void:
	var t: Fighter = ctx.world.by_id(f.holding)
	f.holding = -1
	f.hold_tick = 0
	f.strike_timer = 0
	if f.state == FighterState.GRABBING:
		ActionStateMachine.to_idle(ctx, f)
	if t != null and t.held_by == f.id:
		t.held_by = -1
		if t.state == FighterState.HELD:
			ActionStateMachine.to_idle(ctx, t)


static func _break(ctx: CombatCtx, f: Fighter, t: Fighter) -> void:
	release(ctx, f)
	var half: int = ctx.cfg.grab_break_push >> 1
	f.x -= f.facing * half
	t.x += f.facing * half
	Movement.clamp_to_floor(ctx, f)
	Movement.clamp_to_floor(ctx, t)
	ctx.emit(CombatEvents.GRAB_BROKEN, {"attacker": f.id, "target": t.id})


static func _strike(ctx: CombatCtx, f: Fighter, t: Fighter, strike: int) -> void:
	var moves: MoveTable = ctx.moves
	var dmg: int = ctx.final_damage(moves.get_move(strike, MoveTable.M_DAMAGE), f.team, t)
	CombatResolver.take_damage(ctx, t, dmg)
	if f.team != t.team:
		ctx.add_meter(f, dmg * ctx.cfg.meter_per_damage_dealt)
		ctx.add_meter(t, dmg * ctx.cfg.meter_per_damage_taken)
	CombatResolver.add_hitstop(ctx, f, t, moves.get_move(strike, MoveTable.M_HITSTOP))
	f.grab_strikes += 1
	var pos: Dictionary = {"x": t.x, "z": t.z, "y": t.y + (t.hurt_h >> 1)}
	(
		ctx
		. emit(
			CombatEvents.HIT_LANDED,
			{
				"attacker": f.id,
				"team": f.team,
				"source": &"strike",
				"instance": f.move_instance,
				"target": t.id,
				"move": strike,
				"row": 0,
				"damage": dmg,
				"pos": pos,
				"heavy": false,
				"launch": false,
				"armour": false,
				"blood": 1,
			}
		)
	)
	if f.grab_strikes >= ctx.cfg.grab_strikes or t.health <= 0:
		# The last strike releases the target with knockback; the holder recovers.
		release(ctx, f)
		t.stun = moves.get_move(strike, MoveTable.M_HITSTUN)
		t.vx = f.facing * moves.get_move(strike, MoveTable.M_KB_X)
		ctx.enter(t, FighterState.HITSTUN)
		if t.health <= 0:
			CombatResolver.knock_out(ctx, t)
		ctx.start_move(f, strike, FighterState.ATTACK)
		f.move_tick = (
			moves.get_move(strike, MoveTable.M_STARTUP) + moves.get_move(strike, MoveTable.M_ACTIVE)
		)


## Throws the held target in the held direction (BR-GRB-06, 07).
static func _throw(ctx: CombatCtx, f: Fighter, t: Fighter) -> void:
	var forward: int = f.in_dir_x * f.facing
	var field: int = MoveTable.KIT_THROW_F
	var vx: int = 0
	var vz: int = 0
	var facing_before: int = f.facing
	if forward < 0:
		field = MoveTable.KIT_THROW_B
	elif forward == 0 and f.in_dir_z < 0:
		field = MoveTable.KIT_THROW_U
	elif forward == 0 and f.in_dir_z > 0:
		field = MoveTable.KIT_THROW_D
	var throw: int = ctx.kit(f, field)
	if throw < 0:
		throw = ctx.kit(f, MoveTable.KIT_THROW_F)
		field = MoveTable.KIT_THROW_F
	if throw < 0:
		return
	var moves: MoveTable = ctx.moves
	var speed: int = moves.get_move(throw, MoveTable.M_KB_X)
	match field:
		MoveTable.KIT_THROW_F:
			vx = facing_before * speed
		MoveTable.KIT_THROW_B:
			vx = -facing_before * speed
			f.facing = -facing_before
		MoveTable.KIT_THROW_U:
			vz = -Fx.floor_div(speed * 2, 3)
		MoveTable.KIT_THROW_D:
			vz = Fx.floor_div(speed * 2, 3)
	f.holding = -1
	f.hold_tick = 0
	f.grab_strikes = 0
	f.strike_timer = 0
	t.held_by = -1
	var dmg: int = ctx.final_damage(moves.get_move(throw, MoveTable.M_DAMAGE), f.team, t)
	CombatResolver.take_damage(ctx, t, dmg)
	if f.team != t.team:
		ctx.add_meter(f, dmg * ctx.cfg.meter_per_damage_dealt)
		ctx.add_meter(t, dmg * ctx.cfg.meter_per_damage_taken)
	ctx.clear_move(t)
	t.vx = vx
	t.vz = vz
	t.vy = moves.get_move(throw, MoveTable.M_KB_Y)
	t.y = 1
	t.thrown_by = f.id
	t.thrown_damage = moves.get_move(throw, MoveTable.M_BODY_DAMAGE)
	t.move_instance += 1
	t.reg_clear()
	t.juggle_hits = 0
	ctx.enter(t, FighterState.THROWN)
	if t.health <= 0:
		t.ko = true
	ctx.start_move(f, throw, FighterState.ATTACK)
	CombatResolver.add_hitstop(ctx, f, t, moves.get_move(throw, MoveTable.M_HITSTOP))
	var names: Array[StringName] = [&"forward", &"back", &"up", &"down"]
	var dir: StringName = names[field - MoveTable.KIT_THROW_F]
	ctx.emit(CombatEvents.THROWN, {"attacker": f.id, "target": t.id, "direction": dir})
