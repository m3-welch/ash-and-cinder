class_name PbtSource
extends RefCounted
## The stream of random choices behind one generated test case (TOOL-02).
##
## Every generator draws from here. In random mode, choices come from a seeded PCG32 and are
## recorded. In replay mode, they come from a given list, which lets the shrinker re-run a
## case with smaller or fewer choices. Generators map choice 0 to their "simplest" value, so
## smaller choices mean simpler cases.

var choices: PackedInt64Array = PackedInt64Array()
## True when replaying ran past the end of the given choices (the candidate is invalid).
var overrun: bool = false
## True when a filtered generator could not find an acceptable value.
var rejected: bool = false

var _rng: SimRng = null
var _replay: PackedInt64Array = PackedInt64Array()
var _pos: int = 0


static func random(seed_value: int) -> PbtSource:
	var s := PbtSource.new()
	s._rng = SimRng.new(seed_value, 1013)
	return s


static func replaying(recorded: PackedInt64Array) -> PbtSource:
	var s := PbtSource.new()
	s._replay = recorded
	return s


## A choice in [0, n). n must be at least 1.
func draw(n: int) -> int:
	assert(n >= 1, "PbtSource.draw needs n >= 1")
	var v: int = 0
	if _rng != null:
		v = _rng.range_i(0, n - 1)
	elif _pos < _replay.size():
		v = mini(maxi(_replay[_pos], 0), n - 1)
	else:
		overrun = true
	_pos += 1
	choices.append(v)
	return v
