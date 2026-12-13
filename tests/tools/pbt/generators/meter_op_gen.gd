class_name MeterOpGen
extends RefCounted
## Meter operations for P12: gains from dealing, taking and blocking damage, and spends on
## supers. [op, amount]

const OP_DEALT: int = 0
const OP_TAKEN: int = 1
const OP_BLOCK: int = 2
const OP_SUPER: int = 3


static func ops(max_len: int) -> Gen:
	var op: Gen = Gen.tuple(
		[Gen.one_of([OP_DEALT, OP_TAKEN, OP_BLOCK, OP_SUPER, OP_SUPER]), Gen.int_range(0, 400)]
	)
	return Gen.array_of(op, 1, max_len)


## Starting meters for up to 4 players, biased towards the team-attack threshold.
static func start_meters() -> Gen:
	var m: Gen = Gen.one_of_gens(
		[Gen.constant(0), Gen.constant(2000), Gen.constant(3000), Gen.int_range(0, 3000)]
	)
	return Gen.tuple([m, m, m, m])
