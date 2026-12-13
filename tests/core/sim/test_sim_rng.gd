extends GdUnitTestSuite
## Example tests for SimRng (BR-DET-02). The reference values are the published
## pcg32 demo output for seed 42, stream 54.

const PCG32_DEMO: Array[int] = [
	0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e
]


func test_matches_pcg32_reference_sequence() -> void:
	var rng := SimRng.new(42, 54)
	for expected: int in PCG32_DEMO:
		assert_int(rng.next_u32()).is_equal(expected)


func test_u64_mul_wraps_like_unsigned() -> void:
	# 0xFFFFFFFFFFFFFFFF * 2 = 0xFFFFFFFFFFFFFFFE (mod 2^64)
	assert_int(U64.mul(-1, 2)).is_equal(-2)
	assert_int(U64.add(-1, 1)).is_equal(0)
	assert_int(U64.shr(-1, 60)).is_equal(15)


func test_copy_continues_the_same_sequence() -> void:
	var a := SimRng.new(7)
	a.next_u32()
	var b: SimRng = a.copy()
	for i: int in range(10):
		assert_int(b.next_u32()).is_equal(a.next_u32())


func test_range_includes_both_ends() -> void:
	var rng := SimRng.new(1)
	var seen: Dictionary = {}
	for i: int in range(200):
		seen[rng.range_i(-1, 1)] = true
	assert_dict(seen).contains_keys([-1, 0, 1])
	assert_int(seen.size()).is_equal(3)
