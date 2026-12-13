class_name FxView
extends Node2D
## FxView (VIEW-02): hit sparks, blood, screen shake and flashes, made from simulation events.
##
## Effects are records in fixed arrays (32 sparks, 128 drops; 16 floor marks in FloorLayer),
## drawn by this one node (NFR design Q3). When an array is full, the record closest to its end
## is reused. Each event's randomness comes from its own SimRng seeded from the event's tick and
## order, so a replay shows the same effects (U2-NFR-DET-03). The settings are passed in with
## each batch of events, so a change applies from the next hit (BR-FX-01). Nothing here writes
## to the simulation (BR-FX-06).

enum Blood { FULL, REDUCED, OFF }
enum Spark { HIT, HEAVY, BLOCK, PARRY, ARMOUR }

const SPARKS: int = 32
const DROPS: int = 128
const SPARK_FRAMES: int = 8
const DROP_FRAMES: int = 30
const FULL_DROPS: int = 12
const REDUCED_DROPS: int = 5
const SHAKE_HEAVY: Vector2i = Vector2i(2, 6)
const SHAKE_SUPER: Vector2i = Vector2i(4, 12)
const FLASH_SUPER: Vector2i = Vector2i(30, 4)
const FLASH_PARRY: Vector2i = Vector2i(20, 2)
const DROP_COLOUR: Color = Color(0.45, 0.03, 0.05)
const SPARK_COLOURS: Array[Color] = [
	Color(1, 0.9, 0.6),
	Color(1, 0.75, 0.35),
	Color(0.7, 0.85, 1),
	Color(1, 1, 1),
	Color(0.85, 0.8, 0.7),
]

## Set by the scene: blood marks go to the floor layer, flashes to the flash layer.
var floor_layer: FloorLayer = null
var flash_layer: FlashLayer = null

var spark_pos: Array[Vector2i] = []
var spark_kind := PackedInt32Array()
var spark_left := PackedInt32Array()
## Drops in 1/16 px, so they move smoothly but are drawn at whole pixels.
var drop_pos: Array[Vector2i] = []
var drop_vel: Array[Vector2i] = []
var drop_floor := PackedInt32Array()
var drop_left := PackedInt32Array()
var drop_size := PackedInt32Array()

var shake_amp: int = 0
var shake_left: int = 0
var frame: int = 0
## Effects started, for tests (U2-NFR-DET-03): one entry "type:x:y:n" per spawned effect.
var spawn_log := PackedStringArray()
var log_spawns: bool = false

var _rng := SimRng.new()


func _init() -> void:
	spark_pos.resize(SPARKS)
	spark_kind.resize(SPARKS)
	spark_left.resize(SPARKS)
	drop_pos.resize(DROPS)
	drop_vel.resize(DROPS)
	drop_floor.resize(DROPS)
	drop_left.resize(DROPS)
	drop_size.resize(DROPS)


static func blood_from_setting(value: String) -> Blood:
	match value:
		"REDUCED":
			return Blood.REDUCED
		"OFF":
			return Blood.OFF
		_:
			return Blood.FULL


## Whole-pixel shake amount for a base [param px] and the shake setting (BR-FX-02).
static func scaled_shake(px: int, pct: int) -> int:
	return Fx.floor_div(px * clampi(pct, 0, 100), 100)


## Makes effects for one tick's events with the settings as they are now.
func on_events(result: TickResult, shake_pct: int, flash_pct: int, blood: Blood) -> void:
	var order: int = 0
	for e: SimEvent in result.events:
		order += 1
		_rng.reseed(result.tick * 64 + order, 0x2545F491)
		match e.type:
			CombatEvents.HIT_LANDED:
				var heavy: bool = e.payload.get("heavy", false)
				var kind: Spark = Spark.HEAVY if heavy else Spark.HIT
				if e.payload.get("armour", false):
					kind = Spark.ARMOUR
				var at: Vector2i = _event_px(e.payload)
				_spark(at, kind)
				var drops: int = 0
				if blood == Blood.FULL:
					drops = FULL_DROPS
				elif blood == Blood.REDUCED:
					drops = REDUCED_DROPS
				if drops > 0:
					_blood(at, drops, blood == Blood.REDUCED, _floor_px(e.payload))
					if blood == Blood.FULL and floor_layer != null:
						floor_layer.add_mark(
							Vector2i(at.x, _floor_px(e.payload)), 3 + _rng.range_i(0, 2)
						)
				if heavy or e.payload.get("launch", false):
					_shake(SHAKE_HEAVY, shake_pct)
			CombatEvents.HIT_BLOCKED:
				_spark(_event_px(e.payload), Spark.BLOCK)
			CombatEvents.HIT_PARRIED:
				_spark(_event_px(e.payload), Spark.PARRY)
				_flash(FLASH_PARRY, flash_pct)
			CombatEvents.SUPER_STARTED:
				_shake(SHAKE_SUPER, shake_pct)
				_flash(FLASH_SUPER, flash_pct)


## Called once per drawn frame: ages every record.
func advance() -> void:
	frame += 1
	if shake_left > 0:
		shake_left -= 1
	for i: int in range(SPARKS):
		if spark_left[i] > 0:
			spark_left[i] -= 1
	for i: int in range(DROPS):
		if drop_left[i] <= 0:
			continue
		drop_left[i] -= 1
		var p: Vector2i = drop_pos[i] + drop_vel[i]
		var v: Vector2i = drop_vel[i] + Vector2i(0, 4)
		if p.y >= drop_floor[i] * 16:
			p.y = drop_floor[i] * 16
			v = Vector2i.ZERO
		drop_pos[i] = p
		drop_vel[i] = v
	queue_redraw()


## Current shake in whole pixels (alternating sides), or zero.
func shake_offset() -> Vector2i:
	if shake_left <= 0 or shake_amp <= 0:
		return Vector2i.ZERO
	var side: int = 1 if (shake_left & 1) == 0 else -1
	return Vector2i(side * shake_amp, 0)


func active_sparks() -> int:
	var n: int = 0
	for i: int in range(SPARKS):
		if spark_left[i] > 0:
			n += 1
	return n


func active_drops() -> int:
	var n: int = 0
	for i: int in range(DROPS):
		if drop_left[i] > 0:
			n += 1
	return n


static func _event_px(payload: Dictionary) -> Vector2i:
	var pos: Dictionary = payload.get("pos", {})
	var x: int = pos.get("x", 0)
	var z: int = pos.get("z", 0)
	var y: int = pos.get("y", 0)
	return Vector2i(Fx.to_px_floor(x), Fx.to_px_floor(z) - Fx.to_px_floor(y))


static func _floor_px(payload: Dictionary) -> int:
	var pos: Dictionary = payload.get("pos", {})
	var z: int = pos.get("z", 0)
	return Fx.to_px_floor(z)


func _spark(at: Vector2i, kind: Spark) -> void:
	var slot: int = _free_slot(spark_left)
	spark_pos[slot] = at
	spark_kind[slot] = kind
	spark_left[slot] = SPARK_FRAMES
	_log("spark", at, kind)


func _blood(at: Vector2i, count: int, small: bool, floor_px: int) -> void:
	for n: int in range(count):
		var slot: int = _free_slot(drop_left)
		drop_pos[slot] = at * 16
		drop_vel[slot] = Vector2i(_rng.range_i(-24, 24), _rng.range_i(-40, -8))
		drop_floor[slot] = floor_px + _rng.range_i(-2, 2)
		drop_left[slot] = DROP_FRAMES + _rng.range_i(0, 10)
		drop_size[slot] = 1 if small else 1 + _rng.range_i(0, 1)
	_log("blood", at, count)


func _shake(base: Vector2i, pct: int) -> void:
	var amp: int = scaled_shake(base.x, pct)
	if amp <= 0:
		return
	if amp >= shake_amp or shake_left <= 0:
		shake_amp = amp
		shake_left = maxi(shake_left, base.y)


func _flash(base: Vector2i, pct: int) -> void:
	var opacity: int = Fx.floor_div(base.x * clampi(pct, 0, 100), 100)
	if opacity > 0 and flash_layer != null:
		flash_layer.flash(opacity, base.y)


func _log(kind: String, at: Vector2i, n: int) -> void:
	if log_spawns:
		spawn_log.append("%s:%d:%d:%d" % [kind, at.x, at.y, n])


## A free record, or the one with the least time left.
static func _free_slot(left: PackedInt32Array) -> int:
	var slot: int = 0
	for i: int in range(left.size()):
		if left[i] <= 0:
			return i
		if left[i] < left[slot]:
			slot = i
	return slot


func _draw() -> void:
	for i: int in range(DROPS):
		if drop_left[i] > 0:
			var p: Vector2i = Vector2i(drop_pos[i].x >> 4, drop_pos[i].y >> 4)
			var s: int = drop_size[i]
			draw_rect(Rect2(p, Vector2i(s, s)), DROP_COLOUR)
	for i: int in range(SPARKS):
		if spark_left[i] <= 0:
			continue
		var kind: int = spark_kind[i]
		var c: Color = SPARK_COLOURS[kind]
		var age: int = SPARK_FRAMES - spark_left[i]
		var r: int = 2 + age + (2 if kind == Spark.HEAVY else 0)
		var p: Vector2 = Vector2(spark_pos[i])
		match kind:
			Spark.BLOCK:
				draw_rect(Rect2(p - Vector2(1, r), Vector2(2, r * 2)), c)
			Spark.PARRY:
				draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2, r * 2)), c, false, 1.0)
			Spark.ARMOUR:
				draw_rect(Rect2(p - Vector2(r, 1), Vector2(r * 2, 2)), c)
			_:
				draw_line(p - Vector2(r, 0), p + Vector2(r, 0), c, 1.0)
				draw_line(p - Vector2(0, r), p + Vector2(0, r), c, 1.0)
				draw_line(p - Vector2(r - 1, r - 1), p + Vector2(r - 1, r - 1), c, 1.0)
