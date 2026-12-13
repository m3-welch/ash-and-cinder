class_name InputGen
extends RefCounted
## Domain generators for input (PBT-07): valid InputFrames, per-slot input streams for the
## simulation, and raw device states for the input mapper.


## A valid InputFrame: digital directions, any held buttons, edges consistent with held.
static func frame() -> Gen:
	return Gen.tuple([Gen.int_range(-1, 1), Gen.int_range(-1, 1), _mask(), _mask()]).map(
		func(t: Array) -> InputFrame:
			var dx: int = t[0]
			var dz: int = t[1]
			var held: int = t[2]
			var prev: int = t[3]
			return InputFrame.make(dx, dz, held, held & ~prev, prev & ~held)
	)


## A stream of ticks; each tick maps present slots (0 to max_slots-1) to InputFrames whose
## edges follow from the previous tick, as the real input pipeline produces them.
static func stream(max_ticks: int, max_slots: int = 4) -> Gen:
	var tick_gen: Gen = Gen.array_of(
		Gen.tuple([Gen.boolean(), Gen.int_range(-1, 1), Gen.int_range(-1, 1), _mask()]),
		max_slots,
		max_slots
	)
	return Gen.array_of(tick_gen, 1, max_ticks).map(
		func(ticks: Array) -> Array:
			var out: Array = []
			var prev_held: Array[int] = [0, 0, 0, 0]
			for tick: Array in ticks:
				var inputs: Dictionary = {}
				for slot: int in range(tick.size()):
					var s: Array = tick[slot]
					var present: bool = s[0]
					var dx: int = s[1]
					var dz: int = s[2]
					var mask: int = s[3]
					var held: int = mask if present else 0
					if present:
						inputs[slot] = InputFrame.make(
							dx, dz, held, held & ~prev_held[slot], prev_held[slot] & ~held
						)
					prev_held[slot] = held
				out.append(inputs)
			return out
	)


## Raw button masks over time, for edge detection and hold-to-mash properties.
static func held_masks(max_ticks: int) -> Gen:
	# Mostly LIGHT on/off runs so that holds longer than the mash interval are common.
	var light_heavy: Gen = (
		Gen
		. one_of_gens(
			[
				Gen.constant(0),
				Gen.constant(InputFrame.BTN_LIGHT),
				_mask(),
			]
		)
	)
	var run: Gen = Gen.tuple([light_heavy, Gen.int_range(1, 30)])
	return Gen.array_of(run, 1, max_ticks).map(
		func(runs: Array) -> Array[int]:
			var out: Array[int] = []
			for r: Array in runs:
				var mask: int = r[0]
				var length: int = r[1]
				for i: int in range(length):
					out.append(mask)
			return out
	)


## A stick position as two axes in [-1, 1], with dead-zone and diagonal edge cases.
static func stick() -> Gen:
	var axis: Gen = Gen.int_range(-100, 100).map(func(v: int) -> float: return v / 100.0)
	return Gen.tuple([axis, axis]).map(
		func(t: Array) -> Vector2:
			var ax: float = t[0]
			var ay: float = t[1]
			return Vector2(ax, ay)
	)


static func _mask() -> Gen:
	return Gen.int_range(0, InputFrame.ALL_BUTTONS)
