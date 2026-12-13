class_name WindowGen
extends RefCounted
## Window sizes for the scaling property (P10): random sizes plus real screens and exact
## multiples of the native size.

const KNOWN: Array[Vector2i] = [
	Vector2i(1280, 800),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
	Vector2i(384, 216),
	Vector2i(383, 216),
	Vector2i(768, 432),
	Vector2i(767, 432),
	Vector2i(1, 1),
]


static func size() -> Gen:
	var random_size: Gen = Gen.tuple([Gen.int_range(1, 8000), Gen.int_range(1, 5000)]).map(
		func(t: Array) -> Vector2i:
			var w: int = t[0]
			var h: int = t[1]
			return Vector2i(w, h)
	)
	return Gen.one_of_gens([Gen.one_of(KNOWN), random_size])
