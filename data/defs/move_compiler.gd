class_name MoveCompiler
extends RefCounted
## Validates fighter kits and compiles them into a MoveTable (PAT-PRF-08, PAT-RES-06).
##
## Moves and kits are numbered in the order of their ids, so the numbering is the same on
## every machine. Each finding names the resource and field; tests fail on any finding, and a
## playtest build reports them loudly at load.

const MAX_STRING: int = 16


## Compiles [param kits]. Problems are appended to [param findings]; the table is still built
## from what could be read, so callers decide how to react.
static func compile(kits: Array[FighterKit], findings: PackedStringArray) -> MoveTable:
	var by_id: Dictionary = {}
	var sorted_kits: Array[FighterKit] = kits.duplicate()
	sorted_kits.sort_custom(
		func(a: FighterKit, b: FighterKit) -> bool: return str(a.id) < str(b.id)
	)
	for kit: FighterKit in sorted_kits:
		_check_kit(kit, findings)
		for m: MoveDef in _kit_moves(kit):
			_collect(m, by_id, findings)
	var names: Array = by_id.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	var table := MoveTable.new()
	var index: Dictionary = {}
	for n: StringName in names:
		index[n] = table.move_names.size()
		table.move_names.append(n)
	for n: StringName in names:
		var m: MoveDef = by_id[n]
		_check_move(m, findings)
		table.moves.append(_compile_move(m, index))
	for kit: FighterKit in sorted_kits:
		table.kit_names.append(kit.id)
		table.kits.append(_compile_kit(kit, index))
	return table


## Every move a kit refers to, including the rest of the light string.
static func _kit_moves(kit: FighterKit) -> Array[MoveDef]:
	var out: Array[MoveDef] = []
	var m: MoveDef = kit.light
	var guard: int = 0
	while m != null and guard < MAX_STRING:
		out.append(m)
		m = m.next_in_string
		guard += 1
	for extra: MoveDef in [
		kit.heavy,
		kit.launcher,
		kit.air_light,
		kit.air_heavy,
		kit.grab_strike,
		kit.throw_forward,
		kit.throw_back,
		kit.throw_up,
		kit.throw_down,
		kit.super_move,
		kit.team_move,
	]:
		if extra != null:
			out.append(extra)
	for a: MoveDef in kit.auto_combo:
		if a != null:
			out.append(a)
	return out


static func _collect(m: MoveDef, by_id: Dictionary, findings: PackedStringArray) -> void:
	if m.id == &"":
		findings.append("%s: id is empty" % m.resource_path)
		return
	if by_id.has(m.id):
		var other: MoveDef = by_id[m.id]
		if other != m:
			findings.append(
				"%s: id %s is also used by %s" % [m.resource_path, m.id, other.resource_path]
			)
		return
	by_id[m.id] = m


static func _check_kit(kit: FighterKit, findings: PackedStringArray) -> void:
	var where: String = "%s (kit %s)" % [kit.resource_path, kit.id]
	if kit.id == &"":
		findings.append("%s: id is empty" % where)
	if kit.health <= 0:
		findings.append("%s: health must be above 0" % where)
	if kit.hurt_width <= 0 or kit.hurt_height <= 0:
		findings.append("%s: hurt_width and hurt_height must be above 0" % where)
	if kit.light == null:
		findings.append("%s: light is missing" % where)
	if kit.auto_combo.size() > MoveTable.AUTO_MAX:
		findings.append("%s: auto_combo has more than %d moves" % [where, MoveTable.AUTO_MAX])
	if kit.is_player_kit:
		var required: Dictionary = {
			"heavy": kit.heavy,
			"launcher": kit.launcher,
			"grab_strike": kit.grab_strike,
			"throw_forward": kit.throw_forward,
			"throw_back": kit.throw_back,
			"throw_up": kit.throw_up,
			"throw_down": kit.throw_down,
			"super_move": kit.super_move,
			"team_move": kit.team_move,
		}
		if kit.can_jump:
			required["air_light"] = kit.air_light
			required["air_heavy"] = kit.air_heavy
		for field: String in required:
			if required[field] == null:
				findings.append("%s: %s is missing" % [where, field])
	# The light string must end.
	var seen: Array[MoveDef] = []
	var m: MoveDef = kit.light
	while m != null:
		if seen.has(m):
			findings.append("%s: the light string loops at %s" % [where, m.id])
			break
		seen.append(m)
		m = m.next_in_string


static func _check_move(m: MoveDef, findings: PackedStringArray) -> void:
	var where: String = "%s (move %s)" % [m.resource_path, m.id]
	if m.startup < 1:
		findings.append("%s: startup must be at least 1" % where)
	if m.active < 0 or m.recovery < 0:
		findings.append("%s: active and recovery must not be negative" % where)
	var total: int = m.total()
	if (m.cancel_from < 0) != (m.cancel_to < 0):
		findings.append("%s: cancel_from and cancel_to must both be set or both be -1" % where)
	elif m.cancel_from >= 0 and (m.cancel_from > m.cancel_to or m.cancel_to >= total):
		findings.append("%s: cancel window must be inside the move" % where)
	if (m.invuln_from < 0) != (m.invuln_to < 0):
		findings.append("%s: invuln_from and invuln_to must both be set or both be -1" % where)
	elif m.invuln_from >= 0 and (m.invuln_from > m.invuln_to or m.invuln_to >= total):
		findings.append("%s: invulnerable frames must be inside the move" % where)
	if m.meter_scale < 0:
		findings.append("%s: meter_scale must not be negative" % where)
	if m.damage < 0 or m.body_damage < 0:
		findings.append("%s: damage must not be negative" % where)
	var first_active: int = m.startup
	var last_active: int = m.startup + m.active - 1
	for i: int in range(m.hitboxes.size()):
		var h: HitboxDef = m.hitboxes[i]
		if h == null:
			findings.append("%s: hitbox %d is empty" % [where, i])
			continue
		if h.from_tick < first_active or h.to_tick > last_active or h.from_tick > h.to_tick:
			findings.append(
				(
					"%s: hitbox %d (ticks %d to %d) must be inside the active frames %d to %d"
					% [where, i, h.from_tick, h.to_tick, first_active, last_active]
				)
			)
		if h.width <= 0 or h.height <= 0:
			findings.append("%s: hitbox %d must have a size above 0" % [where, i])
	if m.kind == MoveDef.Kind.THROW and not m.hitboxes.is_empty():
		findings.append("%s: throws have no hitboxes (the thrown body hits instead)" % where)


static func _compile_move(m: MoveDef, index: Dictionary) -> PackedInt32Array:
	var rows: Array[HitboxDef] = []
	for h: HitboxDef in m.hitboxes:
		if h != null:
			rows.append(h)
	var out := PackedInt32Array()
	out.resize(MoveTable.M_HEADER + rows.size() * MoveTable.ROW_SIZE)
	out[MoveTable.M_KIND] = m.kind
	out[MoveTable.M_STARTUP] = m.startup
	out[MoveTable.M_ACTIVE] = m.active
	out[MoveTable.M_RECOVERY] = m.recovery
	out[MoveTable.M_TOTAL] = m.total()
	out[MoveTable.M_DAMAGE] = m.damage
	out[MoveTable.M_HITSTUN] = m.hitstun
	out[MoveTable.M_BLOCKSTUN] = m.blockstun
	out[MoveTable.M_HITSTOP] = m.hitstop
	out[MoveTable.M_KB_X] = m.knockback_x
	out[MoveTable.M_KB_Y] = m.knockback_y
	out[MoveTable.M_LIFT] = m.launch_lift
	var flags: int = 0
	if m.launches:
		flags |= MoveTable.F_LAUNCHES
	if m.knocks_down:
		flags |= MoveTable.F_KNOCKS_DOWN
	if m.blockable:
		flags |= MoveTable.F_BLOCKABLE
	if m.parryable:
		flags |= MoveTable.F_PARRYABLE
	if m.staggers_armour:
		flags |= MoveTable.F_STAGGERS_ARMOUR
	if m.hits_airborne:
		flags |= MoveTable.F_HITS_AIRBORNE
	if m.hits_grounded:
		flags |= MoveTable.F_HITS_GROUNDED
	out[MoveTable.M_FLAGS] = flags
	out[MoveTable.M_STEP_X] = m.step_x
	out[MoveTable.M_CANCEL_FROM] = m.cancel_from
	out[MoveTable.M_CANCEL_TO] = m.cancel_to
	out[MoveTable.M_NEXT] = _index_of(m.next_in_string, index)
	out[MoveTable.M_INV_FROM] = m.invuln_from
	out[MoveTable.M_INV_TO] = m.invuln_to
	out[MoveTable.M_METER_PCT] = m.meter_scale
	out[MoveTable.M_BODY_DAMAGE] = m.body_damage
	out[MoveTable.M_ROWS] = rows.size()
	for r: int in range(rows.size()):
		var h: HitboxDef = rows[r]
		var at: int = MoveTable.M_HEADER + r * MoveTable.ROW_SIZE
		out[at + MoveTable.R_FROM] = h.from_tick
		out[at + MoveTable.R_TO] = h.to_tick
		out[at + MoveTable.R_OX] = Fx.from_px(h.offset_x)
		out[at + MoveTable.R_OY] = Fx.from_px(h.offset_y)
		out[at + MoveTable.R_W] = Fx.from_px(h.width)
		out[at + MoveTable.R_H] = Fx.from_px(h.height)
	return out


static func _compile_kit(kit: FighterKit, index: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(MoveTable.KIT_SIZE)
	out.fill(-1)
	out[MoveTable.KIT_HEALTH] = kit.health
	out[MoveTable.KIT_HURT_W] = Fx.from_px(kit.hurt_width)
	out[MoveTable.KIT_HURT_H] = Fx.from_px(kit.hurt_height)
	out[MoveTable.KIT_CAN_JUMP] = 1 if kit.can_jump else 0
	out[MoveTable.KIT_CAN_DODGE] = 1 if kit.can_dodge else 0
	out[MoveTable.KIT_GRABBABLE] = 1 if kit.grabbable else 0
	out[MoveTable.KIT_LAUNCHABLE] = 1 if kit.launchable else 0
	out[MoveTable.KIT_DEFENCE] = kit.defence
	out[MoveTable.KIT_LIGHT] = _index_of(kit.light, index)
	out[MoveTable.KIT_HEAVY] = _index_of(kit.heavy, index)
	out[MoveTable.KIT_LAUNCHER] = _index_of(kit.launcher, index)
	out[MoveTable.KIT_AIR_LIGHT] = _index_of(kit.air_light, index)
	out[MoveTable.KIT_AIR_HEAVY] = _index_of(kit.air_heavy, index)
	out[MoveTable.KIT_GRAB_STRIKE] = _index_of(kit.grab_strike, index)
	out[MoveTable.KIT_THROW_F] = _index_of(kit.throw_forward, index)
	out[MoveTable.KIT_THROW_B] = _index_of(kit.throw_back, index)
	out[MoveTable.KIT_THROW_U] = _index_of(kit.throw_up, index)
	out[MoveTable.KIT_THROW_D] = _index_of(kit.throw_down, index)
	out[MoveTable.KIT_SUPER] = _index_of(kit.super_move, index)
	out[MoveTable.KIT_TEAM] = _index_of(kit.team_move, index)
	var count: int = mini(kit.auto_combo.size(), MoveTable.AUTO_MAX)
	out[MoveTable.KIT_AUTO_COUNT] = count
	for i: int in range(count):
		out[MoveTable.KIT_AUTO_0 + i] = _index_of(kit.auto_combo[i], index)
	return out


static func _index_of(m: MoveDef, index: Dictionary) -> int:
	if m == null or not index.has(m.id):
		return -1
	var i: int = index[m.id]
	return i
