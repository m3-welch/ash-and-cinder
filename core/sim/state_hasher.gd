class_name StateHasher
extends RefCounted
## Hash of the canonical simulation state, for determinism checks (PAT-PRF-04).
##
## Two independent 32-bit FNV-1a lanes over the bytes of each value, joined into 64 bits.
## Only 32-bit arithmetic is used, so no step depends on signed overflow. Called on request
## only (tests, replays, the playtest overlay), never inside tick().

const PRIME: int = 16777619
const BASIS_A: int = 2166136261
const BASIS_B: int = 0x5BD1E995
const MASK32: int = 0xFFFFFFFF


static func hash_ints(values: PackedInt64Array) -> int:
	var a: int = BASIS_A
	var b: int = BASIS_B
	for v: int in values:
		for i: int in range(8):
			var byte: int = (v >> (8 * i)) & 0xFF
			a = ((a ^ byte) * PRIME) & MASK32
			b = ((b ^ (byte ^ 0xA5)) * PRIME) & MASK32
	return (a << 32) | b


static func hash_state(state: WorldState) -> int:
	return hash_ints(state.canonical())
