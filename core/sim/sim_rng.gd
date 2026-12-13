class_name SimRng
extends RefCounted
## The simulation's only source of randomness: PCG32 (XSH-RR), seeded at session start.
## Its state is part of every snapshot and state hash (BR-DET-02).

const MULT: int = 6364136223846793005
const DEFAULT_STREAM: int = 54

var state: int = 0
var inc: int = 1


func _init(seed_value: int = 0, stream: int = DEFAULT_STREAM) -> void:
	reseed(seed_value, stream)


## Same seeding as the reference pcg32_srandom_r.
func reseed(seed_value: int, stream: int = DEFAULT_STREAM) -> void:
	state = 0
	inc = (stream << 1) | 1
	next_u32()
	state = U64.add(state, seed_value)
	next_u32()


## Next 32-bit value, in [0, 2^32).
func next_u32() -> int:
	var old: int = state
	state = U64.add(U64.mul(old, MULT), inc)
	var xorshifted: int = U64.shr(U64.shr(old, 18) ^ old, 27) & U64.MASK32
	var rot: int = U64.shr(old, 59)
	var right: int = xorshifted >> rot
	var left: int = (xorshifted << ((-rot) & 31)) & U64.MASK32
	return (right | left) & U64.MASK32


## Uniform integer in [lo, hi], without modulo bias. Requires hi - lo < 2^32.
func range_i(lo: int, hi: int) -> int:
	assert(hi >= lo, "SimRng.range_i: hi < lo")
	var span: int = hi - lo + 1
	assert(span <= 0x100000000, "SimRng.range_i: span too large")
	var threshold: int = (0x100000000 - span) % span
	var r: int = next_u32()
	while r < threshold:
		r = next_u32()
	return lo + r % span


func copy() -> SimRng:
	var r := SimRng.new()
	r.state = state
	r.inc = inc
	return r
