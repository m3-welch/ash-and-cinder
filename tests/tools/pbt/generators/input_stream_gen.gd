class_name InputStreamGen
extends RefCounted
## Generators for fight input (PBT-07): button streams weighted towards attack buttons and
## LIGHT + HEAVY chords, so presses, cancels and grabs are common rather than rare.

const OP_PUSH: int = 0
const OP_CONSUME: int = 1
const OP_CHORD: int = 2
const OP_WAIT: int = 3


## One tick's buttons for a fighter: mostly attacks, sometimes a chord, jump, dodge or defend.
static func buttons() -> Gen:
	return (
		Gen
		. one_of_gens(
			[
				Gen.constant(0),
				Gen.constant(0),
				Gen.constant(InputFrame.BTN_LIGHT),
				Gen.constant(InputFrame.BTN_LIGHT),
				Gen.constant(InputFrame.BTN_HEAVY),
				Gen.constant(InputFrame.BTN_LIGHT | InputFrame.BTN_HEAVY),
				Gen.constant(InputFrame.BTN_JUMP),
				Gen.constant(InputFrame.BTN_DODGE),
				Gen.constant(InputFrame.BTN_DEFEND),
				Gen.constant(InputFrame.BTN_SUPER),
				Gen.constant(InputFrame.BTN_TEAM),
				Gen.int_range(0, InputFrame.ALL_BUTTONS & ~InputFrame.BTN_PAUSE),
			]
		)
	)


## Held masks over time, as runs (a button held for a few ticks, then something else).
static func held_runs(max_runs: int) -> Gen:
	var run: Gen = Gen.tuple(
		[buttons(), Gen.int_range(-1, 1), Gen.int_range(-1, 1), Gen.int_range(1, 12)]
	)
	return Gen.array_of(run, 1, max_runs).map(
		func(runs: Array) -> Array:
			var out: Array = []
			for r: Array in runs:
				var length: int = r[3]
				for i: int in range(length):
					out.append([r[0], r[1], r[2]])
			return out
	)


## Per-tick inputs for [param slots] players, made from held runs with correct edges:
## an Array of Dictionaries (slot -> InputFrame), ready for SimTestHarness and InputScript.
static func fight(max_runs: int, slots: int) -> Gen:
	var per_slot: Array[Gen] = []
	for s: int in range(slots):
		per_slot.append(held_runs(max_runs))
	return Gen.tuple(per_slot).map(
		func(streams: Array) -> Array:
			var length: int = 0
			for st: Array in streams:
				length = maxi(length, st.size())
			var out: Array = []
			var prev: Array[int] = [0, 0, 0, 0]
			for t: int in range(length):
				var inputs: Dictionary = {}
				for s: int in range(streams.size()):
					var st: Array = streams[s]
					var e: Array = st[t] if t < st.size() else [0, 0, 0]
					var held: int = e[0]
					var dx: int = e[1]
					var dz: int = e[2]
					inputs[s] = InputFrame.make(dx, dz, held, held & ~prev[s], prev[s] & ~held)
					prev[s] = held
				out.append(inputs)
			return out
	)


## Operations on one input buffer, for the P17 model test: [op, a, b, mask].
static func buffer_ops(max_ops: int) -> Gen:
	var op: Gen = (
		Gen
		. tuple(
			[
				Gen.one_of([OP_PUSH, OP_PUSH, OP_PUSH, OP_CONSUME, OP_CONSUME, OP_CHORD, OP_WAIT]),
				Gen.int_range(0, 6),
				Gen.int_range(0, 6),
				buttons(),
			]
		)
	)
	return Gen.array_of(op, 1, max_ops)
