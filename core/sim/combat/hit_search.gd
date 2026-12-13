class_name HitSearch
extends RefCounted
## Finds which hitboxes touch which fighters this tick (PAT-PRF-07, BR-HIT-01 to 03, 06).
##
## Targets are sorted by the left edge of their hurtbox each tick (an insertion sort; with tens
## of fighters that costs little). For each hitbox, only targets whose left edge lies
## between (box left - widest hurtbox) and (box right) are looked at; then height and depth
## are checked. Candidates come out in the fixed order of BR-HIT-06: attacker id, hitbox row,
## target id. Results go into reusable arrays, so the search allocates nothing per tick.
##
## Sources are moves' active hitboxes, and thrown bodies (row 0, move -1).

## Reused per tick: sorted target indices and their left edges.
var order := PackedInt32Array()
var lefts := PackedInt64Array()
## Output: one entry per candidate hit.
var out_attacker := PackedInt32Array()
var out_row := PackedInt32Array()
var out_target := PackedInt32Array()
var out_move := PackedInt32Array()
## Scratch for one hitbox's targets before sorting them by id.
var _found := PackedInt32Array()
var _x0: int = 0
var _x1: int = 0
var _y0: int = 0
var _y1: int = 0


func find(ctx: CombatCtx) -> void:
	out_attacker.resize(0)
	out_row.resize(0)
	out_target.resize(0)
	out_move.resize(0)
	var w: WorldState = ctx.world
	var widest: int = _sort_targets(ctx)
	for ai: int in range(w.fighter_count):
		var a: Fighter = w.fighters[ai]
		if a.frozen:
			continue
		if a.state == FighterState.THROWN:
			var half: int = a.hurt_w >> 1
			_set_box(a.x - half, a.x + half, a.y, a.y + a.hurt_h)
			_scan(ctx, ai, 0, -1, widest, 3)
			continue
		if a.move_id < 0:
			continue
		var moves: MoveTable = ctx.moves
		var rows: int = moves.row_count(a.move_id)
		var mask: int = _target_mask(moves, a.move_id)
		for r: int in range(rows):
			if a.move_tick < moves.row(a.move_id, r, MoveTable.R_FROM):
				continue
			if a.move_tick > moves.row(a.move_id, r, MoveTable.R_TO):
				continue
			var cx: int = a.x + a.facing * moves.row(a.move_id, r, MoveTable.R_OX)
			var hw: int = moves.row(a.move_id, r, MoveTable.R_W) >> 1
			var y0: int = a.y + moves.row(a.move_id, r, MoveTable.R_OY)
			var y1: int = y0 + moves.row(a.move_id, r, MoveTable.R_H)
			_set_box(cx - hw, cx + hw, y0, y1)
			_scan(ctx, ai, r, a.move_id, widest, mask)


func count() -> int:
	return out_attacker.size()


## Bit 0: may hit grounded targets; bit 1: may hit airborne targets.
static func _target_mask(moves: MoveTable, move_id: int) -> int:
	var m: int = 0
	if moves.has_flag(move_id, MoveTable.F_HITS_GROUNDED):
		m |= 1
	if moves.has_flag(move_id, MoveTable.F_HITS_AIRBORNE):
		m |= 2
	return m


## Sorts fighters with an active hurtbox by left edge. Returns the widest hurtbox.
func _sort_targets(ctx: CombatCtx) -> int:
	var w: WorldState = ctx.world
	order.resize(0)
	lefts.resize(0)
	var widest: int = 0
	for i: int in range(w.fighter_count):
		var f: Fighter = w.fighters[i]
		if not ctx.hurtbox_active(f):
			continue
		widest = maxi(widest, f.hurt_w)
		var left: int = f.x - (f.hurt_w >> 1)
		# Insertion: keep (left, index) ascending.
		var at: int = order.size()
		order.append(i)
		lefts.append(left)
		while at > 0 and (lefts[at - 1] > left or (lefts[at - 1] == left and order[at - 1] > i)):
			order[at] = order[at - 1]
			lefts[at] = lefts[at - 1]
			at -= 1
		order[at] = i
		lefts[at] = left
	return widest


## Sets the box the next _scan tests (kept in fields so _scan stays short and allocates nothing).
func _set_box(x0: int, x1: int, y0: int, y1: int) -> void:
	_x0 = x0
	_x1 = x1
	_y0 = y0
	_y1 = y1


func _scan(ctx: CombatCtx, ai: int, row: int, move_id: int, widest: int, mask: int) -> void:
	var x0: int = _x0
	var x1: int = _x1
	var y0: int = _y0
	var y1: int = _y1
	var w: WorldState = ctx.world
	var a: Fighter = w.fighters[ai]
	var tol: int = ctx.cfg.depth_tolerance
	_found.resize(0)
	var start: int = _lower_bound(x0 - widest)
	for k: int in range(start, order.size()):
		if lefts[k] >= x1:
			break
		var ti: int = order[k]
		if ti == ai:
			continue
		var t: Fighter = w.fighters[ti]
		if lefts[k] + t.hurt_w <= x0:
			continue
		if not (y0 < t.y + t.hurt_h and t.y < y1):
			continue
		if absi(a.z - t.z) > tol:
			continue
		var air: bool = t.is_airborne()
		if air and (mask & 2) == 0:
			continue
		if not air and (mask & 1) == 0:
			continue
		_found.append(ti)
	if _found.is_empty():
		return
	# Fighter indices follow id order, so sorting indices sorts by target id.
	_found.sort()
	for ti: int in _found:
		out_attacker.append(ai)
		out_row.append(row)
		out_target.append(ti)
		out_move.append(move_id)


## First position whose left edge is at least [param v].
func _lower_bound(v: int) -> int:
	var lo: int = 0
	var hi: int = lefts.size()
	while lo < hi:
		var mid: int = (lo + hi) >> 1
		if lefts[mid] < v:
			lo = mid + 1
		else:
			hi = mid
	return lo
