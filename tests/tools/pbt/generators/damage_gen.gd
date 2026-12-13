class_name DamageGen
extends RefCounted
## Single-byte damage for P2: a position as a fraction of the file (0 to 9999 per 10000) and
## a replacement byte, biased towards characters that keep the text looking like JSON.

const LIKELY: Array[int] = [0x30, 0x31, 0x32, 0x39, 0x22, 0x2C, 0x3A, 0x7B, 0x7D, 0x20, 0x61]


static func single_byte() -> Gen:
	var replacement: Gen = Gen.one_of_gens([Gen.one_of(LIKELY), Gen.int_range(0, 255)])
	return Gen.tuple([Gen.int_range(0, 9999), replacement])


## Applies the damage; the byte always changes.
static func apply(bytes: PackedByteArray, damage: Array) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	var frac: int = damage[0]
	var value: int = damage[1]
	var pos: int = mini(Fx.floor_div(frac * out.size(), 10000), out.size() - 1)
	if out[pos] == value:
		value = value ^ 0x01
	out[pos] = value
	return out
