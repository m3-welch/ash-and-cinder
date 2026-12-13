class_name Gen
extends RefCounted
## A generator of test values (TOOL-02, PBT-07). Build domain generators by combining these.
##
## Each generator turns choices from a PbtSource into a value, mapping choice 0 to the
## simplest value (0, the shortest array, the first option), so shrinking choices shrinks
## values. Integer generators sometimes pick boundary values on purpose.

const EDGE_ODDS: int = 8
const STOP_ODDS: int = 5

var _fn: Callable


func _init(fn: Callable = Callable()) -> void:
	_fn = fn


func generate(src: PbtSource) -> Variant:
	return _fn.call(src)


## Integers in [lo, hi], shrinking towards the value closest to 0. About 1 in 8 values is an
## edge (lo, hi or 0).
static func int_range(lo: int, hi: int) -> Gen:
	assert(hi >= lo, "Gen.int_range: hi < lo")
	return Gen.new(
		func(src: PbtSource) -> int:
			if hi > lo and src.draw(EDGE_ODDS) == EDGE_ODDS - 1:
				var edges: Array[int] = [lo, hi, clampi(0, lo, hi)]
				return edges[src.draw(3)]
			return Gen.zigzag(src.draw(hi - lo + 1), lo, hi)
	)


## Maps choice c in [0, hi - lo] to a value in [lo, hi]: 0, 1, -1, 2, -2, ... within range,
## or lo, lo + 1, ... when the range does not contain 0.
static func zigzag(c: int, lo: int, hi: int) -> int:
	if lo >= 0:
		return lo + c
	if hi <= 0:
		return hi - c
	var m: int = mini(hi, -lo)
	if c <= 2 * m:
		var k: int = (c + 1) >> 1
		return k if c % 2 == 1 else -k
	var r: int = c - 2 * m
	return m + r if hi > -lo else -(m + r)


static func boolean() -> Gen:
	return Gen.new(func(src: PbtSource) -> bool: return src.draw(2) == 1)


static func constant(value: Variant) -> Gen:
	return Gen.new(func(_src: PbtSource) -> Variant: return value)


## One of the given values; shrinks towards the first.
static func one_of(values: Array) -> Gen:
	assert(not values.is_empty(), "Gen.one_of: no values")
	return Gen.new(func(src: PbtSource) -> Variant: return values[src.draw(values.size())])


## A value from one of the given generators; shrinks towards the first generator.
static func one_of_gens(gens: Array[Gen]) -> Gen:
	assert(not gens.is_empty(), "Gen.one_of_gens: no generators")
	return Gen.new(
		func(src: PbtSource) -> Variant:
			var g: Gen = gens[src.draw(gens.size())]
			return g.generate(src)
	)


## Arrays of min_len to max_len values. A "continue" choice comes before each optional
## element, so deleting choices deletes whole elements.
static func array_of(element: Gen, min_len: int, max_len: int) -> Gen:
	return Gen.new(
		func(src: PbtSource) -> Array:
			var out: Array = []
			for i: int in range(max_len):
				if i >= min_len and src.draw(STOP_ODDS) == 0:
					break
				out.append(element.generate(src))
			return out
	)


## A Dictionary with one generated value per key, in the given key order.
static func record(fields: Dictionary) -> Gen:
	return Gen.new(
		func(src: PbtSource) -> Dictionary:
			var out: Dictionary = {}
			for key: Variant in fields:
				var g: Gen = fields[key]
				out[key] = g.generate(src)
			return out
	)


static func tuple(gens: Array[Gen]) -> Gen:
	return Gen.new(
		func(src: PbtSource) -> Array:
			var out: Array = []
			for g: Gen in gens:
				out.append(g.generate(src))
			return out
	)


func map(f: Callable) -> Gen:
	var inner: Gen = self
	return Gen.new(func(src: PbtSource) -> Variant: return f.call(inner.generate(src)))


## Keeps only values that pass [param pred]. After [param tries] misses, the case is rejected.
func filter(pred: Callable, tries: int = 50) -> Gen:
	var inner: Gen = self
	return Gen.new(
		func(src: PbtSource) -> Variant:
			var v: Variant = null
			for i: int in range(tries):
				v = inner.generate(src)
				if pred.call(v):
					return v
			src.rejected = true
			return v
	)
