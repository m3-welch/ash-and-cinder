class_name DummyBrain
extends RefCounted
## Training dummies for the U2 playtest gate (BR-DUM-01, 02). A dummy's "brain" makes the same
## input a player would, so dummies use the same state machine as everyone else.
##
## STAND never acts. BLOCK holds DEFEND (block mode). ATTACK faces the nearest player and
## presses LIGHT (its kit's slow strike) every SimConfig.dummy_attack_every ticks.

## Reused every call (no allocation per tick).
static var _frame: InputFrame = InputFrame.new()


static func think(ctx: CombatCtx, d: Fighter) -> void:
	_frame.dir_x = 0
	_frame.dir_z = 0
	_frame.held = 0
	_frame.pressed = 0
	_frame.released = 0
	match d.dummy_mode:
		StageData.DummyMode.BLOCK:
			_frame.held = InputFrame.BTN_DEFEND
		StageData.DummyMode.ATTACK:
			var every: int = maxi(1, ctx.cfg.dummy_attack_every)
			if (ctx.now() + d.id * 7) % every == 0 and FighterState.is_free(d.state):
				var p: Fighter = _nearest_player(ctx, d)
				if p != null and p.x != d.x:
					d.facing = Fx.signi(p.x - d.x)
				_frame.pressed = InputFrame.BTN_LIGHT
				_frame.held = InputFrame.BTN_LIGHT
	InputBuffer.push(d, _frame, ctx.now())


## Refills dummies after a while without being hit (BR-DUM-02).
static func refill(ctx: CombatCtx, d: Fighter) -> void:
	if d.ko or d.health >= d.health_max:
		return
	if ctx.now() - d.last_hit_tick >= ctx.cfg.dummy_refill_ticks:
		d.health = d.health_max


static func set_mode(d: Fighter, mode: int) -> void:
	d.dummy_mode = mode
	d.defence_mode = (
		FighterKit.Defence.BLOCK if mode == StageData.DummyMode.BLOCK else FighterKit.Defence.NONE
	)


static func _nearest_player(ctx: CombatCtx, d: Fighter) -> Fighter:
	var w: WorldState = ctx.world
	var best: Fighter = null
	var best_d: int = 0
	for i: int in range(w.fighter_count):
		var p: Fighter = w.fighters[i]
		if not p.is_player():
			continue
		var dist: int = absi(p.x - d.x) + absi(p.z - d.z)
		if best == null or dist < best_d:
			best = p
			best_d = dist
	return best
