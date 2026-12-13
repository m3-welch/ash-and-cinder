class_name SimEntity
extends RefCounted
## One entity in the U1 world: a player's test box, or a stand-in "drifter" used by the
## stress scene. Fighters replace this in U2. Positions and speeds are fixed point (Fx).

const KIND_PLAYER_BOX: int = 0
const KIND_DRIFTER: int = 1
## Number of values [method append_canonical] writes.
const CANONICAL_SIZE: int = 7

var active: bool = false
var id: int = 0
var kind: int = KIND_PLAYER_BOX
## Player slot 0 to 3, or -1 for non-player entities.
var slot: int = -1
var x: int = 0
var z: int = 0
var vx: int = 0
var vz: int = 0


func reset() -> void:
	active = false
	id = 0
	kind = KIND_PLAYER_BOX
	slot = -1
	x = 0
	z = 0
	vx = 0
	vz = 0


func copy_from(o: SimEntity) -> void:
	active = o.active
	id = o.id
	kind = o.kind
	slot = o.slot
	x = o.x
	z = o.z
	vx = o.vx
	vz = o.vz


## Integers in a fixed order, for hashing and replays.
func append_canonical(out: PackedInt64Array) -> void:
	out.append(id)
	out.append(kind)
	out.append(slot)
	out.append(x)
	out.append(z)
	out.append(vx)
	out.append(vz)


## Reads the values [method append_canonical] wrote, starting at [param at].
func read_canonical(values: PackedInt64Array, at: int) -> void:
	reset()
	active = true
	id = values[at]
	kind = values[at + 1]
	slot = values[at + 2]
	x = values[at + 3]
	z = values[at + 4]
	vx = values[at + 5]
	vz = values[at + 6]
