class_name MeterSystem
extends RefCounted
## The super meter, supers and the team attack (SIM-07; business logic model §8).
##
## Gains are applied by the systems that deal damage, through CombatCtx.add_meter, which
## clamps to 0..meter_max (BR-MTR-01). This class pays for supers and team attacks.



## SUPER pressed: spend a segment and start the super, or report "not ready" (BR-MTR-03).
static func try_super(ctx: CombatCtx, f: Fighter) -> bool:
	var super_move: int = ctx.kit(f, MoveTable.KIT_SUPER)
	if super_move < 0:
		return false
	if f.meter < ctx.cfg.super_cost:
		ctx.emit(CombatEvents.SUPER_NOT_READY, {"fighter": f.id})
		return false
	ctx.add_meter(f, -ctx.cfg.super_cost)
	ctx.clear_move(f)
	f.auto_step = 0
	ctx.start_move(f, super_move, FighterState.SUPER)
	ctx.emit(CombatEvents.SUPER_STARTED, {"fighter": f.id})
	return true


## Players who would join a team attack now, in id order (BR-TEAM-01).
static func participants(ctx: CombatCtx, initiator: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	var w: WorldState = ctx.world
	for i: int in range(w.fighter_count):
		var p: Fighter = w.fighters[i]
		if not p.is_player() or p.meter < ctx.cfg.team_cost:
			continue
		if ctx.kit(p, MoveTable.KIT_TEAM) < 0:
			continue
		if p == initiator or can_join(ctx, p):
			out.append(p)
	return out


## Free to act, or inside a cancel window.
static func can_join(ctx: CombatCtx, p: Fighter) -> bool:
	if p.frozen:
		return false
	if FighterState.is_free(p.state) and p.landing_lag <= 0:
		return true
	return (
		p.state == FighterState.ATTACK
		and p.move_id >= 0
		and ctx.moves.in_cancel_window(p.move_id, p.move_tick)
	)


## TEAM pressed (BR-TEAM-01 to 05). Needs 2 players in the game and 2 participants.
static func try_team(ctx: CombatCtx, f: Fighter) -> bool:
	var joined: Array[Fighter] = participants(ctx, f)
	var ok: bool = (
		ctx.world.player_count() >= 2 and joined.size() >= 2 and joined.has(f)
	)
	if not ok:
		ctx.emit(CombatEvents.TEAM_ATTACK_UNAVAILABLE, {"fighter": f.id})
		return false
	var ids: Array[int] = []
	for p: Fighter in joined:
		ctx.add_meter(p, -ctx.cfg.team_cost)
		ctx.clear_move(p)
		p.auto_step = 0
		p.team_size = 0
		ctx.start_move(p, ctx.kit(p, MoveTable.KIT_TEAM), FighterState.TEAM_ATTACK)
		ids.append(p.id)
	f.team_size = joined.size()
	ctx.emit(CombatEvents.TEAM_ATTACK_STARTED, {"initiator": f.id, "participants": ids})
	return true


## The team attack lands: every opponent on screen takes 150 per participant and is knocked
## down. Players are never hurt by it (BR-TEAM-04, BR-FF-03). It gives no meter.
static func team_hit(ctx: CombatCtx, initiator: Fighter) -> void:
	var w: WorldState = ctx.world
	var base: int = ctx.cfg.team_damage * initiator.team_size
	var team_move: int = initiator.move_id
	for i: int in range(w.fighter_count):
		var t: Fighter = w.fighters[i]
		if t.team == initiator.team or not ctx.in_view(t):
			continue
		if t.state == FighterState.KNOCKDOWN or t.state == FighterState.GETUP:
			continue
		var dmg: int = ctx.final_damage(base, initiator.team, t)
		CombatResolver.take_damage(ctx, t, dmg)
		var push: int = Fx.signi(t.x - initiator.x) * ctx.cfg.block_pushback
		CombatResolver.knock_down(ctx, t, push)
		t.hitstop = maxi(
			t.hitstop,
			CombatResolver.scaled_hitstop(ctx, ctx.moves.get_move(team_move, MoveTable.M_HITSTOP))
		)
		var pos: Dictionary = {"x": t.x, "z": t.z, "y": t.y + (t.hurt_h >> 1)}
		(
			ctx
			. emit(
				CombatEvents.HIT_LANDED,
				{
					"attacker": initiator.id,
					"team": initiator.team,
					"source": &"team",
					"instance": initiator.move_instance,
					"target": t.id,
					"move": team_move,
					"row": 0,
					"damage": dmg,
					"pos": pos,
					"heavy": true,
					"launch": true,
					"armour": false,
					"blood": 2,
				}
			)
		)
