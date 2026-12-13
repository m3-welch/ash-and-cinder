class_name SimEntity
extends RefCounted
## One entity in the U1 world: a player's test box, or a stand-in "drifter" used by the
## stress scene. Fighters replace this in U2. Positions and speeds are fixed point (Fx).

const KIND_PLAYER_BOX: int = 0
const KIND_DRIFTER: int = 1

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
