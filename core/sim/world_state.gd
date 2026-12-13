class_name WorldState
extends RefCounted
## The whole simulation state (SIM-02, U1 scope).
##
## Entities live in a fixed-capacity array made once (NFR design PAT-PRF-03). Active entities
## are kept at the front, in ascending id order, so iteration order is always defined
## (BR-DET-03). Ids only increase within a session.

var tick: int = 0
var rng: SimRng = SimRng.new()
var entities: Array[SimEntity] = []
var entity_count: int = 0
var next_id: int = 1
## Floor bounds, fixed point, inclusive.
var min_x: int = 0
var max_x: int = 0
var min_z: int = 0
var max_z: int = 0
## Rule settings (BR-SET-04).
var friendly_fire: bool = false
var assists: Array[PlayerAssists] = []


func _init(entity_capacity: int = 0) -> void:
	entities.resize(entity_capacity)
	for i: int in range(entity_capacity):
		entities[i] = SimEntity.new()
	assists.resize(4)
	for i: int in range(4):
		assists[i] = PlayerAssists.new()


func capacity() -> int:
	return entities.size()


## Takes the next free entity from the pool, or null when full.
func spawn(kind: int, slot: int) -> SimEntity:
	if entity_count >= entities.size():
		return null
	var e: SimEntity = entities[entity_count]
	e.reset()
	e.active = true
	e.id = next_id
	e.kind = kind
	e.slot = slot
	next_id += 1
	entity_count += 1
	return e


func player_box(slot: int) -> SimEntity:
	for i: int in range(entity_count):
		var e: SimEntity = entities[i]
		if e.kind == SimEntity.KIND_PLAYER_BOX and e.slot == slot:
			return e
	return null


## Player entities in slot order.
func players() -> Array[SimEntity]:
	var out: Array[SimEntity] = []
	for s: int in range(4):
		var e: SimEntity = player_box(s)
		if e != null:
			out.append(e)
	return out


func duplicate_deep() -> WorldState:
	var w := WorldState.new(entities.size())
	w.tick = tick
	w.rng = rng.copy()
	w.entity_count = entity_count
	for i: int in range(entity_count):
		w.entities[i].copy_from(entities[i])
	w.next_id = next_id
	w.min_x = min_x
	w.max_x = max_x
	w.min_z = min_z
	w.max_z = max_z
	w.friendly_fire = friendly_fire
	for i: int in range(4):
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
	out.append(1 if friendly_fire else 0)
	for a: PlayerAssists in assists:
		out.append(1 if a.simplified_combos else 0)
		out.append(a.damage_taken_pct)
		out.append(a.defence_window)
	out.append(entity_count)
	for i: int in range(entity_count):
		entities[i].append_canonical(out)
	return out
