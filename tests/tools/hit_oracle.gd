class_name HitOracle
extends RefCounted
## Brute-force reference for HitSearch (P14): checks every source against every fighter with
## plain interval tests, in the same order (attacker id, hitbox row, target id). Slow and
## obvious on purpose.


## Candidate hits as "attacker:row:target:move" strings, in BR-HIT-06 order.
static func candidates(ctx: CombatCtx) -> PackedStringArray:
	var out := PackedStringArray()
	var w: WorldState = ctx.world
	for ai: int in range(w.fighter_count):
		var a: Fighter = w.fighters[ai]
		if a.frozen:
			continue
		if a.state == FighterState.THROWN:
			var hw: int = a.hurt_w >> 1
			_targets(ctx, ai, 0, -1, [a.x - hw, a.x + hw, a.y, a.y + a.hurt_h], 3, out)
			continue
		if a.move_id < 0:
			continue
		var m: MoveTable = ctx.moves
		var mask: int = 0
		if m.has_flag(a.move_id, MoveTable.F_HITS_GROUNDED):
			mask |= 1
		if m.has_flag(a.move_id, MoveTable.F_HITS_AIRBORNE):
			mask |= 2
		for r: int in range(m.row_count(a.move_id)):
			var from: int = m.row(a.move_id, r, MoveTable.R_FROM)
			var to: int = m.row(a.move_id, r, MoveTable.R_TO)
			if a.move_tick < from or a.move_tick > to:
				continue
			var cx: int = a.x + a.facing * m.row(a.move_id, r, MoveTable.R_OX)
			var w2: int = m.row(a.move_id, r, MoveTable.R_W) >> 1
			var y0: int = a.y + m.row(a.move_id, r, MoveTable.R_OY)
			var box: Array[int] = [cx - w2, cx + w2, y0, y0 + m.row(a.move_id, r, MoveTable.R_H)]
			_targets(ctx, ai, r, a.move_id, box, mask, out)
	return out


## The same list from HitSearch, in the same string form.
static func from_search(search: HitSearch) -> PackedStringArray:
	var out := PackedStringArray()
	for k: int in range(search.count()):
		out.append(
			(
				"%d:%d:%d:%d"
				% [
					search.out_attacker[k],
					search.out_row[k],
					search.out_target[k],
					search.out_move[k]
				]
			)
		)
	return out


static func _targets(
	ctx: CombatCtx,
	ai: int,
	row: int,
	move_id: int,
	box: Array[int],
	mask: int,
	out: PackedStringArray
) -> void:
	var w: WorldState = ctx.world
	var a: Fighter = w.fighters[ai]
	for ti: int in range(w.fighter_count):
		if ti == ai:
			continue
		var t: Fighter = w.fighters[ti]
		if not ctx.hurtbox_active(t):
			continue
		var left: int = t.x - (t.hurt_w >> 1)
		var right: int = left + t.hurt_w
		var x_overlap: bool = box[0] < right and left < box[1]
		var y_overlap: bool = box[2] < t.y + t.hurt_h and t.y < box[3]
		var depth_ok: bool = absi(a.z - t.z) <= ctx.cfg.depth_tolerance
		var air: bool = t.is_airborne()
		var kind_ok: bool = (mask & 2) != 0 if air else (mask & 1) != 0
		if x_overlap and y_overlap and depth_ok and kind_ok:
			out.append("%d:%d:%d:%d" % [ai, row, ti, move_id])
