class_name ActionStateMachine
extends RefCounted
## Runs each fighter's states and moves (SIM-04; business logic model §2 and §3).
##
## Called once per tick for every fighter that is not frozen in hit-stop. It advances the
## current move, reads the input buffer in the priority order of BR-ACT-01, applies cancels
## (BR-ACT-03) and capability flags, and keeps every temporary state to a time limit
## (PAT-RES-07). Hits taken are applied by CombatResolver, grabs by GrabSystem.


static func step(ctx: CombatCtx, f: Fighter) -> void:
	f.state_tick += 1
	if f.move_id >= 0:
		f.move_tick += 1
	match f.state:
		FighterState.IDLE, FighterState.WALK:
			_free(ctx, f)
		FighterState.JUMP:
			_jump(ctx, f)
		FighterState.ATTACK, FighterState.SUPER, FighterState.TEAM_ATTACK:
			_attack(ctx, f)
		FighterState.AIR_ATTACK:
			if f.move_tick >= ctx.move_field(f, MoveTable.M_TOTAL):
				ctx.clear_move(f)
				ctx.enter(f, FighterState.JUMP)
		FighterState.GRAB_WHIFF:
			if f.state_tick >= ctx.cfg.grab_whiff_ticks:
				to_idle(ctx, f)
		FighterState.GRABBING:
			GrabSystem.step_holder(ctx, f)
		FighterState.BLOCK:
			if (
				f.defence_mode != FighterKit.Defence.BLOCK
				or not InputBuffer.is_held(f, InputBuffer.DEFEND)
			):
				to_idle(ctx, f)
		FighterState.BLOCKSTUN:
			if f.stun <= 0:
				if (
					f.defence_mode == FighterKit.Defence.BLOCK
					and InputBuffer.is_held(f, InputBuffer.DEFEND)
				):
					ctx.enter(f, FighterState.BLOCK)
				else:
					to_idle(ctx, f)
		FighterState.PARRY:
			if f.state_tick >= parry_window(ctx, f):
				ctx.enter(f, FighterState.PARRY_RECOVERY)
		FighterState.PARRY_RECOVERY:
			if f.state_tick >= ctx.cfg.parry_recovery:
				to_idle(ctx, f)
		FighterState.STAGGER, FighterState.HITSTUN:
			if f.stun <= 0:
				to_idle(ctx, f)
		FighterState.DODGE:
			var total: int = ctx.cfg.dodge_startup + ctx.cfg.dodge_invuln + ctx.cfg.dodge_recovery
			if f.state_tick >= total:
				f.dodge_cooldown = ctx.cfg.dodge_cooldown
				to_idle(ctx, f)
		FighterState.SIDESTEP:
			if f.state_tick >= ctx.cfg.sidestep_ticks:
				f.dodge_cooldown = ctx.cfg.dodge_cooldown
				to_idle(ctx, f)
		FighterState.KNOCKDOWN:
			if f.state_tick >= ctx.cfg.knockdown_ticks:
				ctx.enter(f, FighterState.GETUP)
		FighterState.GETUP:
			if f.state_tick >= ctx.cfg.getup_ticks:
				f.invuln = ctx.cfg.wake_invuln_ticks
				if f.ko:
					f.ko = false
					f.health = f.health_max
				to_idle(ctx, f)
				ctx.emit(CombatEvents.GOT_UP, {"fighter": f.id})
		_:
			# HELD, THROWN and LAUNCHED are moved by Movement and GrabSystem.
			pass


static func to_idle(ctx: CombatCtx, f: Fighter) -> void:
	ctx.clear_move(f)
	f.auto_step = 0
	f.vx = 0
	f.vz = 0
	ctx.enter(f, FighterState.IDLE)


## The parry window for this fighter, widened by its defence-window assist (BR-DEF-04).
static func parry_window(ctx: CombatCtx, f: Fighter) -> int:
	var level: int = 0
	if f.is_player() and f.slot >= 0 and f.slot < WorldState.SLOTS:
		level = ctx.world.assists[f.slot].defence_window
	var windows: Array[int] = ctx.cfg.parry_windows
	return windows[clampi(level, 0, windows.size() - 1)]


## Idle or walking: the buffered priority order of BR-ACT-01, then movement.
static func _free(ctx: CombatCtx, f: Fighter) -> void:
	var now: int = ctx.now()
	var win: int = ctx.cfg.buffer_ticks
	if f.landing_lag > 0:
		f.vx = 0
		f.vz = 0
		return
	if InputBuffer.consume_if_pressed(f, InputBuffer.TEAM, win, now):
		if MeterSystem.try_team(ctx, f):
			return
	if InputBuffer.consume_if_pressed(f, InputBuffer.SUPER, win, now):
		if MeterSystem.try_super(ctx, f):
			return
	if InputBuffer.consume_chord(
		f, InputBuffer.LIGHT, InputBuffer.HEAVY, ctx.cfg.chord_ticks, win, now
	):
		GrabSystem.try_grab(ctx, f)
		return
	if f.dodge_cooldown <= 0 and InputBuffer.consume_if_pressed(f, InputBuffer.DODGE, win, now):
		start_dodge(ctx, f)
		return
	if f.defence_mode == FighterKit.Defence.BLOCK and InputBuffer.is_held(f, InputBuffer.DEFEND):
		f.vx = 0
		f.vz = 0
		ctx.enter(f, FighterState.BLOCK)
		return
	if (
		f.defence_mode == FighterKit.Defence.PARRY
		and InputBuffer.consume_if_pressed(f, InputBuffer.DEFEND, win, now)
	):
		f.vx = 0
		f.vz = 0
		ctx.enter(f, FighterState.PARRY)
		return
	if InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, win, now):
		var heavy: int = ctx.kit(f, MoveTable.KIT_HEAVY)
		if heavy >= 0:
			ctx.start_move(f, heavy, FighterState.ATTACK)
			return
	if InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, win, now):
		_start_light(ctx, f)
		return
	if InputBuffer.consume_if_pressed(f, InputBuffer.JUMP, win, now):
		if f.can_jump:
			f.vy = ctx.cfg.jump_speed
			f.vx = f.in_dir_x * ctx.cfg.walk_speed_x
			f.vz = 0
			f.air_attack_used = false
			ctx.enter(f, FighterState.JUMP)
			return
	_walk(ctx, f)


static func _walk(ctx: CombatCtx, f: Fighter) -> void:
	f.vx = f.in_dir_x * ctx.cfg.walk_speed_x
	f.vz = f.in_dir_z * ctx.cfg.walk_speed_z
	if f.in_dir_x != 0:
		f.facing = f.in_dir_x
	var moving: bool = f.in_dir_x != 0 or f.in_dir_z != 0
	if moving and f.state != FighterState.WALK:
		ctx.enter(f, FighterState.WALK)
	elif not moving and f.state != FighterState.IDLE:
		ctx.enter(f, FighterState.IDLE)


static func _start_light(ctx: CombatCtx, f: Fighter) -> void:
	var simplified: bool = (
		f.is_player()
		and f.slot >= 0
		and f.slot < WorldState.SLOTS
		and ctx.world.assists[f.slot].simplified_combos
		and ctx.kit(f, MoveTable.KIT_AUTO_COUNT) > 0
	)
	if simplified:
		ctx.start_move(f, ctx.kit(f, MoveTable.KIT_AUTO_0), FighterState.ATTACK)
		f.combo_index = 1
		f.auto_step = 1 if ctx.kit(f, MoveTable.KIT_AUTO_COUNT) > 1 else 0
		return
	ctx.start_move(f, ctx.kit(f, MoveTable.KIT_LIGHT), FighterState.ATTACK)
	f.combo_index = 1


static func _jump(ctx: CombatCtx, f: Fighter) -> void:
	var now: int = ctx.now()
	var win: int = ctx.cfg.buffer_ticks
	if f.in_dir_x != 0:
		f.facing = f.in_dir_x
	if f.air_attack_used:
		return
	var air: int = -1
	if InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, win, now):
		air = ctx.kit(f, MoveTable.KIT_AIR_HEAVY)
	elif InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, win, now):
		air = ctx.kit(f, MoveTable.KIT_AIR_LIGHT)
	if air >= 0:
		f.air_attack_used = true
		ctx.start_move(f, air, FighterState.AIR_ATTACK)


## Ground moves, supers and team attacks.
static func _attack(ctx: CombatCtx, f: Fighter) -> void:
	if f.state == FighterState.TEAM_ATTACK and f.team_size > 0:
		if f.move_tick == ctx.move_field(f, MoveTable.M_STARTUP):
			MeterSystem.team_hit(ctx, f)
	if f.state == FighterState.ATTACK and _try_cancel(ctx, f):
		return
	if f.move_tick >= ctx.move_field(f, MoveTable.M_TOTAL):
		f.team_size = 0
		to_idle(ctx, f)


## Cancels out of a ground move (BR-ACT-03, BR-GRB-01, BR-ASST-03). True if one happened.
static func _try_cancel(ctx: CombatCtx, f: Fighter) -> bool:
	var now: int = ctx.now()
	var win: int = ctx.cfg.buffer_ticks
	var kind: int = ctx.move_field(f, MoveTable.M_KIND)
	var startup: int = ctx.move_field(f, MoveTable.M_STARTUP)
	var active: int = ctx.move_field(f, MoveTable.M_ACTIVE)
	var opener: bool = (
		(kind == MoveTable.KIND_LIGHT and f.combo_index == 1) or kind == MoveTable.KIND_HEAVY
	)
	if opener and f.move_tick < startup:
		if InputBuffer.consume_chord(
			f, InputBuffer.LIGHT, InputBuffer.HEAVY, ctx.cfg.chord_ticks, win, now
		):
			ctx.clear_move(f)
			f.auto_step = 0
			GrabSystem.try_grab(ctx, f)
			return true
	var cancellable: bool = (
		kind == MoveTable.KIND_LIGHT
		or kind == MoveTable.KIND_HEAVY
		or kind == MoveTable.KIND_LAUNCHER
		or kind == MoveTable.KIND_ENEMY
	)
	if not cancellable:
		return false
	if f.move_tick >= startup and InputBuffer.consume_if_pressed(f, InputBuffer.SUPER, win, now):
		if MeterSystem.try_super(ctx, f):
			return true
	if f.move_hit and f.move_tick >= startup + active and f.dodge_cooldown <= 0:
		if InputBuffer.consume_if_pressed(f, InputBuffer.DODGE, win, now):
			start_dodge(ctx, f)
			return true
	if not ctx.moves.in_cancel_window(f.move_id, f.move_tick):
		return false
	if f.auto_step > 0:
		if f.move_tick == ctx.move_field(f, MoveTable.M_CANCEL_FROM):
			var step_move: int = ctx.kit(f, MoveTable.KIT_AUTO_0 + f.auto_step)
			var count: int = ctx.kit(f, MoveTable.KIT_AUTO_COUNT)
			var next_step: int = f.auto_step + 1
			var combo: int = f.combo_index + 1
			ctx.start_move(f, step_move, FighterState.ATTACK)
			f.combo_index = combo
			f.auto_step = next_step if next_step < count else 0
			return true
		return false
	if kind != MoveTable.KIND_LIGHT:
		return false
	if InputBuffer.consume_if_pressed(f, InputBuffer.HEAVY, win, now):
		var launcher: int = ctx.kit(f, MoveTable.KIT_LAUNCHER)
		if launcher >= 0:
			var combo_l: int = f.combo_index + 1
			ctx.start_move(f, launcher, FighterState.ATTACK)
			f.combo_index = combo_l
			return true
	var next: int = ctx.move_field(f, MoveTable.M_NEXT)
	if next >= 0 and InputBuffer.consume_if_pressed(f, InputBuffer.LIGHT, win, now):
		var combo_n: int = f.combo_index + 1
		ctx.start_move(f, next, FighterState.ATTACK)
		f.combo_index = combo_n
		return true
	return false


## Dodge, or sidestep for fighters that can't dodge (BR-DGE-01 to 04).
static func start_dodge(ctx: CombatCtx, f: Fighter) -> void:
	ctx.clear_move(f)
	f.auto_step = 0
	f.vx = 0
	f.vz = 0
	if not f.can_dodge:
		f.dodge_dx = 0
		f.dodge_dz = f.in_dir_z if f.in_dir_z != 0 else -1
		ctx.enter(f, FighterState.SIDESTEP)
	else:
		f.dodge_dx = f.in_dir_x
		f.dodge_dz = f.in_dir_z
		if f.dodge_dx == 0 and f.dodge_dz == 0:
			f.dodge_dx = -f.facing
		ctx.enter(f, FighterState.DODGE)
	ctx.emit(CombatEvents.DODGE_STARTED, {"fighter": f.id})
