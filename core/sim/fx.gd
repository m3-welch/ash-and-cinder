class_name Fx
extends RefCounted
## Fixed-point helpers for the simulation (NFR Q3: integers only, no floats in sim/).
##
## A value of [constant ONE] is one pixel. Positions and speeds are stored in 1/256 px.
## Division always rounds towards negative infinity, the same on every platform.

const SHIFT: int = 8
const ONE: int = 1 << SHIFT


## Whole pixels to fixed point.
static func from_px(px: int) -> int:
	return px << SHIFT


## Fixed point to whole pixels, rounding towards negative infinity.
static func to_px_floor(v: int) -> int:
	return v >> SHIFT


## Product of two fixed-point values.
static func mul(a: int, b: int) -> int:
	return (a * b) >> SHIFT


## Quotient of two fixed-point values, rounded towards negative infinity.
static func div(a: int, b: int) -> int:
	return floor_div(a << SHIFT, b)


## Integer division rounded towards negative infinity (GDScript's `/` truncates towards zero).
@warning_ignore("integer_division")
static func floor_div(a: int, b: int) -> int:
	assert(b != 0, "Fx.floor_div by zero")
	var q: int = a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q


## Remainder that matches [method floor_div]: the result has the sign of [param b].
static func floor_mod(a: int, b: int) -> int:
	return a - floor_div(a, b) * b


static func clampi(v: int, lo: int, hi: int) -> int:
	if v < lo:
		return lo
	if v > hi:
		return hi
	return v


static func signi(v: int) -> int:
	if v > 0:
		return 1
	if v < 0:
		return -1
	return 0
