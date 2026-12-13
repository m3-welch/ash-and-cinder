class_name InputMapper
extends RefCounted
## Turns one slot's raw device state into an InputFrame each tick (business-logic §2).
## Pure: no Input singleton here, so the rules can be tested without devices.

## 8 directions, counter-clockwise from +x in screen space (y down = nearer).
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
]

var mash_interval: int = 8
var _prev_held: int = 0
var _mash_ticks: int = 0


func _init(p_mash_interval: int = 8) -> void:
	mash_interval = maxi(1, p_mash_interval)


## Radial dead zone, then snap to the nearest of 8 directions (BR-INP-03). Stick up (-y) is
## further away, which is dir_z = -1.
static func quantise(stick: Vector2, dead_zone: float) -> Vector2i:
	if stick.length() < dead_zone or stick.length() == 0.0:
		return Vector2i.ZERO
	var sector: int = roundi(stick.angle() / (PI / 4.0))
	return DIRECTIONS[posmod(sector, 8)]


## The d-pad or keys win on each axis where they are pressed; otherwise the stick is used.
static func combine(pad_dir: Vector2i, stick: Vector2i) -> Vector2i:
	return Vector2i(
		pad_dir.x if pad_dir.x != 0 else stick.x, pad_dir.y if pad_dir.y != 0 else stick.y
	)


## Digital direction from four held directions, opposite directions cancelling.
static func digital(left: bool, right: bool, up: bool, down: bool) -> Vector2i:
	return Vector2i(int(right) - int(left), int(down) - int(up))


## One tick: edges from the previous tick (BR-INP-04), plus hold-instead-of-mash pulses for
## LIGHT only, every mash_interval ticks while it stays held (BR-INP-08).
func step(dir: Vector2i, held: int, hold_to_mash: bool) -> InputFrame:
	var pressed: int = held & ~_prev_held
	var released: int = _prev_held & ~held
	if held & InputFrame.BTN_LIGHT:
		if pressed & InputFrame.BTN_LIGHT:
			_mash_ticks = 0
		else:
			_mash_ticks += 1
			if hold_to_mash and _mash_ticks % mash_interval == 0:
				pressed |= InputFrame.BTN_LIGHT
	else:
		_mash_ticks = 0
	_prev_held = held
	return InputFrame.make(clampi(dir.x, -1, 1), clampi(dir.y, -1, 1), held, pressed, released)


## Forgets the previous tick (after a disconnect or when play starts).
func reset() -> void:
	_prev_held = 0
	_mash_ticks = 0
