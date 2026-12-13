class_name WorldState
extends RefCounted
## The whole simulation state (SIM-02).
##
## Fighters live in a fixed-capacity array made once (PAT-PRF-03). Active fighters are kept at
## the front, in ascending id order, so iteration order is always defined (BR-DET-03). Ids
## only increase within a session. Everything here is integers (PAT-DET-06).

const SLOTS: int = 4
## Header values in [method canonical] before the assists.
const HEADER: int = 14

var tick: int = 0
var rng: SimRng = SimRng.new()
var fighters: Array[Fighter] = []
var fighter_count: int = 0
var next_id: int = 1
## Floor bounds, fixed point, inclusive.
var min_x: int = 0
var max_x: int = 0
var min_z: int = 0
var max_z: int = 0
## Camera centre x and the range it may take (fixed point, BR-MOV-05).
var camera_x: int = 0
var camera_min: int = 0
var camera_max: int = 0
## Rule settings (BR-SET-04): friendly fire, hit-stop strength (0 to 100) and assists.
var friendly_fire: bool = false
var hitstop_pct: int = 100
var assists: Array[PlayerAssists] = []


func _init(capacity_value: int = 0) -> void:
	fighters.resize(capacity_value)
	for i: int in range(capacity_value):
		fighters[i] = Fighter.new()
	assists.resize(SLOTS)
	for i: int in range(SLOTS):
		assists[i] = PlayerAssists.new()


func capacity() -> int:
	return fighters.size()


## Takes the next free fighter from the pool, reset, or null when full.
func spawn(kind: int, slot: int) -> Fighter:
	if fighter_count >= fighters.size():
		return null
	var f: Fighter = fighters[fighter_count]
	f.reset()
	f.id = next_id
	f.kind = kind
	f.slot = slot
	next_id += 1
	fighter_count += 1
	return f


## Removes a fighter, keeping the others in id order. Links to it are cleared.
func remove(fighter_id: int) -> void:
	var at: int = index_of(fighter_id)
	if at < 0:
		return
	var gone: Fighter = fighters[at]
	for i: int in range(at, fighter_count - 1):
		fighters[i] = fighters[i + 1]
	fighters[fighter_count - 1] = gone
	fighter_count -= 1
	for i: int in range(fighter_count):
		var f: Fighter = fighters[i]
		if f.holding == fighter_id:
			f.holding = -1
			f.state = FighterState.IDLE
			f.state_tick = 0
			f.move_id = -1
		if f.held_by == fighter_id:
			f.held_by = -1
			f.state = FighterState.IDLE
			f.state_tick = 0


## Index of the fighter with [param fighter_id], or -1 (binary search: ids ascend).
func index_of(fighter_id: int) -> int:
	var lo: int = 0
	var hi: int = fighter_count - 1
	while lo <= hi:
		var mid: int = (lo + hi) >> 1
		var mid_id: int = fighters[mid].id
		if mid_id == fighter_id:
			return mid
		if mid_id < fighter_id:
			lo = mid + 1
		else:
			hi = mid - 1
	return -1


func by_id(fighter_id: int) -> Fighter:
	var at: int = index_of(fighter_id)
	return fighters[at] if at >= 0 else null


func player(slot: int) -> Fighter:
	for i: int in range(fighter_count):
		var f: Fighter = fighters[i]
		if f.kind == Fighter.KIND_PLAYER and f.slot == slot:
			return f
	return null


## Player fighters in slot order.
func players() -> Array[Fighter]:
	var out: Array[Fighter] = []
	for s: int in range(SLOTS):
		var f: Fighter = player(s)
		if f != null:
			out.append(f)
	return out


func player_count() -> int:
	var n: int = 0
	for i: int in range(fighter_count):
		if fighters[i].kind == Fighter.KIND_PLAYER:
			n += 1
	return n


func dummy_count() -> int:
	var n: int = 0
	for i: int in range(fighter_count):
		if fighters[i].kind == Fighter.KIND_DUMMY:
			n += 1
	return n


func duplicate_deep() -> WorldState:
	var w := WorldState.new(fighters.size())
	w.tick = tick
	w.rng = rng.copy()
	w.fighter_count = fighter_count
	for i: int in range(fighter_count):
		w.fighters[i].copy_from(fighters[i])
	w.next_id = next_id
	w.min_x = min_x
	w.max_x = max_x
	w.min_z = min_z
	w.max_z = max_z
	w.camera_x = camera_x
	w.camera_min = camera_min
	w.camera_max = camera_max
	w.friendly_fire = friendly_fire
	w.hitstop_pct = hitstop_pct
	for i: int in range(SLOTS):
		w.assists[i] = assists[i].copy()
	return w


## Every value that defines the state, in a fixed order (BR-DET-03, used by StateHasher).
func canonical() -> PackedInt64Array:
	var out := PackedInt64Array()
	out.append(tick)
	out.append(rng.state)
	out.append(rng.inc)
	out.append(next_id)
	out.append(min_x)
	out.append(max_x)
	out.append(min_z)
	out.append(max_z)
	out.append(camera_x)
	out.append(camera_min)
	out.append(camera_max)
	out.append(1 if friendly_fire else 0)
	out.append(hitstop_pct)
	out.append(fighter_count)
	for a: PlayerAssists in assists:
		out.append(1 if a.simplified_combos else 0)
		out.append(a.damage_taken_pct)
		out.append(a.defence_window)
	for i: int in range(fighter_count):
		out.append_array(fighters[i].to_ints())
	return out


## Rebuilds a state from [method canonical] output (replays and bug reports). Returns null if
## the values do not fit [param capacity_value] or are cut short.
static func from_canonical(values: PackedInt64Array, capacity_value: int) -> WorldState:
	var header: int = HEADER + SLOTS * 3
	if values.size() < header:
		return null
	var count: int = values[13]
	if (
		count < 0
		or count > capacity_value
		or values.size() != header + count * Fighter.CANONICAL_SIZE
	):
		return null
	var w := WorldState.new(capacity_value)
	w.tick = values[0]
	w.rng.state = values[1]
	w.rng.inc = values[2]
	w.next_id = values[3]
	w.min_x = values[4]
	w.max_x = values[5]
	w.min_z = values[6]
	w.max_z = values[7]
	w.camera_x = values[8]
	w.camera_min = values[9]
	w.camera_max = values[10]
	w.friendly_fire = values[11] != 0
	w.hitstop_pct = values[12]
	w.fighter_count = count
	var i: int = HEADER
	for a: PlayerAssists in w.assists:
		a.simplified_combos = values[i] != 0
		a.damage_taken_pct = values[i + 1]
		a.defence_window = values[i + 2]
		i += 3
	for n: int in range(count):
		w.fighters[n].from_ints(values, i)
		i += Fighter.CANONICAL_SIZE
	return w
