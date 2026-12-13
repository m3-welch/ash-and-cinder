class_name CombatResolver
extends RefCounted
## Works out every hit (SIM-06; business logic model §5 to §7).
##
## HitSearch finds the candidates; this applies them in their fixed order (BR-HIT-06):
## teams and friendly fire, defences (parry, block, super armour), damage with friendly-fire
## and assist scaling, reactions (hitstun, launch, juggle, knockdown), hit-stop, meter, the hit
## registry and the events. Dodge invulnerability needs nothing here: an invulnerable fighter
## has no hurtbox (CombatCtx.hurtbox_active).


static func resolve(ctx: CombatCtx, search: HitSearch) -> void:
	search.find(ctx)
	var w: WorldState = ctx.world
	for k: int in range(search.count()):
		var a: Fighter = w.fighters[search.out_attacker[k]]
		var t: Fighter = w.fighters[search.out_target[k]]
		var move_id: int = search.out_move[k]
		if move_id < 0:
			_apply_body(ctx, a, t)
		else:
			_apply(ctx, a, move_id, search.out_row[k], t)


## Hit-stop after the hit-stop setting (BR-HIT-08).
static func scaled_hitstop(ctx: CombatCtx, base: int) -> int:
	return Fx.floor_div(base * ctx.world.hitstop_pct, 100)


static func add_hitstop(ctx: CombatCtx, a: Fighter, t: Fighter, base: int) -> void:
	var hs: int = scaled_hitstop(ctx, base)
	a.hitstop = maxi(a.hitstop, hs)
	t.hitstop = maxi(t.hitstop, hs)


## True when [param a] is in front of [param t] (the way t faces), or level with it.
static func is_front(a: Fighter, t: Fighter) -> bool:
	var side: int = Fx.signi(a.x - t.x)
	return side == 0 or side == t.facing


static func _apply(ctx: CombatCtx, a: Fighter, move_id: int, row: int, t: Fighter) -> void:
	if a.reg_has(t.id, row) or not ctx.hurtbox_active(t):
		return
	var moves: MoveTable = ctx.moves
	var kind: int = moves.get_move(move_id, MoveTable.M_KIND)
	var same_team: bool = a.team == t.team
	if (
		same_team
		and (
			not ctx.world.friendly_fire
			or kind == MoveTable.KIND_SUPER
			or kind == MoveTable.KIND_TEAM
		)
	):
		return
	a.reg_add(t.id, row)
	a.move_hit = true
	var base: int = moves.get_move(move_id, MoveTable.M_DAMAGE)
	var front: bool = is_front(a, t)
	var hitstop: int = moves.get_move(move_id, MoveTable.M_HITSTOP)
	var pos: Dictionary = {"x": t.x, "z": t.z, "y": t.y + (t.hurt_h >> 1)}
	# Parry (BR-DEF-03).
	if t.state == FighterState.PARRY and front and moves.has_flag(move_id, MoveTable.F_PARRYABLE):
		ctx.clear_move(a)
		a.auto_step = 0
		a.stun = ctx.cfg.parry_stagger
		a.vx = 0
		ctx.enter(a, FighterState.STAGGER)
		ActionStateMachine.to_idle(ctx, t)
		ctx.emit(CombatEvents.HIT_PARRIED, {"attacker": a.id, "defender": t.id, "pos": pos})
		return
	# Block (BR-DEF-02).
	var blocking: bool = t.state == FighterState.BLOCK or t.state == FighterState.BLOCKSTUN
	if blocking and front and moves.has_flag(move_id, MoveTable.F_BLOCKABLE):
		t.stun = moves.get_move(move_id, MoveTable.M_BLOCKSTUN)
		t.vx = a.facing * ctx.cfg.block_pushback
		ctx.enter(t, FighterState.BLOCKSTUN)
		if not same_team:
			ctx.add_meter(a, base * ctx.cfg.meter_per_block)
			ctx.add_meter(t, base * ctx.cfg.meter_per_block)
		add_hitstop(ctx, a, t, hitstop)
		ctx.emit(CombatEvents.HIT_BLOCKED, {"attacker": a.id, "defender": t.id, "pos": pos})
		return
	var dmg: int = ctx.final_damage(base, a.team, t)
	take_damage(ctx, t, dmg)
	if not same_team:
		var pct: int = moves.get_move(move_id, MoveTable.M_METER_PCT)
		ctx.add_meter(a, Fx.floor_div(dmg * ctx.cfg.meter_per_damage_dealt * pct, 100))
		ctx.add_meter(t, dmg * ctx.cfg.meter_per_damage_taken)
	add_hitstop(ctx, a, t, hitstop)
	var heavy: bool = hitstop >= 9
	var launch: bool = false
	var armour: bool = false
	# Super armour (BR-DEF-05).
	if t.defence_mode == FighterKit.Defence.SUPER_ARMOUR and not t.is_airborne() and not t.ko:
		armour = true
		if moves.has_flag(move_id, MoveTable.F_STAGGERS_ARMOUR):
			interrupt(ctx, t)
			t.stun = ctx.cfg.armour_stagger
			ctx.enter(t, FighterState.STAGGER)
		ctx.emit(CombatEvents.ARMOUR_ABSORBED, {"target": t.id, "damage": dmg})
	else:
		launch = _react(ctx, a, move_id, t)
	if t.health <= 0 and not t.ko:
		knock_out(ctx, t)
	(
		ctx
		. emit(
			CombatEvents.HIT_LANDED,
			{
				"attacker": a.id,
				"team": a.team,
				"source": &"move",
				"instance": a.move_instance,
				"target": t.id,
				"move": move_id,
				"row": row,
				"damage": dmg,
				"pos": pos,
				"heavy": heavy,
				"launch": launch,
				"armour": armour,
				"blood": 2 if heavy else 1,
			}
		)
	)


## A thrown body touching someone (BR-GRB-07). The body is the hitbox; its thrower's team
## decides who it can hurt (friendly fire applies; the thrower is never hit).
static func _apply_body(ctx: CombatCtx, body: Fighter, t: Fighter) -> void:
	if t.id == body.thrown_by or body.reg_has(t.id, 0) or not ctx.hurtbox_active(t):
		return
	var thrower: Fighter = ctx.world.by_id(body.thrown_by)
	var team: int = thrower.team if thrower != null else 1 - body.team
	if team == t.team and not ctx.world.friendly_fire:
		return
	body.reg_add(t.id, 0)
	var dmg: int = ctx.final_damage(body.thrown_damage, team, t)
	take_damage(ctx, t, dmg)
	interrupt(ctx, t)
	if t.state != FighterState.HELD:
		t.vx = Fx.signi(body.vx) * ctx.cfg.block_pushback
		t.vy = ctx.cfg.knockdown_lift
		t.juggle_hits = 0
		ctx.enter(t, FighterState.LAUNCHED)
	if t.health <= 0 and not t.ko:
		knock_out(ctx, t)
	var pos: Dictionary = {"x": t.x, "z": t.z, "y": t.y + (t.hurt_h >> 1)}
	(
		ctx
		. emit(
			CombatEvents.HIT_LANDED,
			{
				"attacker": body.id,
				"team": team,
				"source": &"body",
				"instance": body.move_instance,
				"target": t.id,
				"move": -1,
				"row": 0,
				"damage": dmg,
				"pos": pos,
				"heavy": true,
				"launch": false,
				"armour": false,
				"blood": 1,
			}
		)
	)


static func take_damage(ctx: CombatCtx, t: Fighter, dmg: int) -> void:
	t.health = maxi(0, t.health - dmg)
	t.last_hit_tick = ctx.now()


## Stops whatever the target was doing: its move, its auto-combo, and its grab (BR-HIT-10).
static func interrupt(ctx: CombatCtx, t: Fighter) -> void:
	if t.state == FighterState.GRABBING:
		GrabSystem.release(ctx, t)
	if t.state == FighterState.HELD:
		return
	ctx.clear_move(t)
	t.auto_step = 0
	t.strike_timer = 0


## Hitstun, launch, juggle or knockdown (BR-JUG-01 to 04). True when the target was launched.
static func _react(ctx: CombatCtx, a: Fighter, move_id: int, t: Fighter) -> bool:
	interrupt(ctx, t)
	if t.state == FighterState.HELD:
		return false
	var moves: MoveTable = ctx.moves
	var cfg: SimConfig = ctx.cfg
	var launches: bool = moves.has_flag(move_id, MoveTable.F_LAUNCHES)
	var lift: int = moves.get_move(move_id, MoveTable.M_LIFT)
	if lift <= 0:
		lift = cfg.launch_lift
	var kb_x: int = moves.get_move(move_id, MoveTable.M_KB_X)
	if t.is_airborne():
		# A juggle: each air hit lifts less, and the cap ends it (Q6).
		if t.state != FighterState.LAUNCHED:
			t.juggle_hits = 0
		var base_lift: int = lift if launches else cfg.juggle_relift
		var pct: int = maxi(0, 100 - cfg.juggle_decay_pct * t.juggle_hits)
		t.vy = Fx.floor_div(base_lift * pct, 100)
		t.vx = a.facing * kb_x
		t.vz = 0
		t.juggle_hits += 1
		if t.juggle_hits >= cfg.juggle_cap:
			t.untouchable = true
		if t.y <= 0:
			t.y = 1
		ctx.enter(t, FighterState.LAUNCHED)
		return launches
	if launches and t.launchable:
		t.vy = lift
		t.vx = a.facing * kb_x
		t.vz = 0
		t.juggle_hits = 0
		ctx.enter(t, FighterState.LAUNCHED)
		ctx.emit(CombatEvents.LAUNCHED, {"fighter": t.id})
		return true
	if moves.has_flag(move_id, MoveTable.F_KNOCKS_DOWN):
		var kb_y: int = moves.get_move(move_id, MoveTable.M_KB_Y)
		t.vy = kb_y if kb_y > 0 else cfg.knockdown_lift
		t.vx = a.facing * kb_x
		t.vz = 0
		t.juggle_hits = 0
		ctx.enter(t, FighterState.LAUNCHED)
		return false
	t.stun = moves.get_move(move_id, MoveTable.M_HITSTUN)
	t.vx = a.facing * kb_x
	t.vz = 0
	ctx.enter(t, FighterState.HITSTUN)
	return false


## Health reached 0: knocked down, and refilled when getting up (BR-DUM-02, 03).
static func knock_out(ctx: CombatCtx, t: Fighter) -> void:
	t.ko = true
	if t.state == FighterState.HELD:
		var holder: Fighter = ctx.world.by_id(t.held_by)
		if holder != null:
			GrabSystem.release(ctx, holder)
	if t.state != FighterState.LAUNCHED and t.state != FighterState.THROWN:
		interrupt(ctx, t)
		t.vy = ctx.cfg.knockdown_lift
		t.vx = 0
		t.vz = 0
		ctx.enter(t, FighterState.LAUNCHED)


## Knocks a target down from the team attack (BR-TEAM-04).
static func knock_down(ctx: CombatCtx, t: Fighter, push: int) -> void:
	interrupt(ctx, t)
	if t.state == FighterState.HELD:
		var holder: Fighter = ctx.world.by_id(t.held_by)
		if holder != null:
			GrabSystem.release(ctx, holder)
	t.vy = ctx.cfg.knockdown_lift
	t.vx = push
	t.vz = 0
	t.juggle_hits = 0
	ctx.enter(t, FighterState.LAUNCHED)
	if t.health <= 0:
		t.ko = true
