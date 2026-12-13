class_name U64
extends RefCounted
## Unsigned 64-bit arithmetic on GDScript's signed 64-bit int, without relying on
## signed overflow. Values are bit patterns; results wrap modulo 2^64.
##
## Multiplication uses 16-bit limbs so that every partial product stays far below 2^63.

const MASK16: int = 0xFFFF
const MASK32: int = 0xFFFFFFFF


## Logical (unsigned) right shift.
static func shr(a: int, n: int) -> int:
	if n <= 0:
		return a
	if n >= 64:
		return 0
	return (a >> n) & ~(-1 << (64 - n))


## Wrapping addition.
static func add(a: int, b: int) -> int:
	var carry: int = 0
	var out: int = 0
	for i: int in range(4):
		var s: int = ((a >> (16 * i)) & MASK16) + ((b >> (16 * i)) & MASK16) + carry
		out |= (s & MASK16) << (16 * i)
		carry = s >> 16
	return out


## Wrapping multiplication.
static func mul(a: int, b: int) -> int:
	var al: Array[int] = _limbs(a)
	var bl: Array[int] = _limbs(b)
	var out: int = 0
	var carry: int = 0
	for k: int in range(4):
		var s: int = carry
		for i: int in range(k + 1):
			s += al[i] * bl[k - i]
		out |= (s & MASK16) << (16 * k)
		carry = s >> 16
	return out


static func _limbs(a: int) -> Array[int]:
	return [a & MASK16, (a >> 16) & MASK16, (a >> 32) & MASK16, (a >> 48) & MASK16]
