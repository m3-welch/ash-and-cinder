class_name MoveTable
extends RefCounted
## Every move and kit compiled to integers (PAT-PRF-08). Built once at load by MoveCompiler;
## read-only during play. Fighters refer to moves and kits by their index here, so snapshots
## and the state hash contain only integers.
##
## A move is one PackedInt32Array: a header (M_* offsets) followed by ROW_SIZE values per
## hitbox. Distances in rows are fixed point (Fx). A kit is one PackedInt32Array (KIT_*).

# Move kinds (same order as MoveDef.Kind).
const KIND_LIGHT: int = 0
const KIND_HEAVY: int = 1
const KIND_LAUNCHER: int = 2
const KIND_AIR: int = 3
const KIND_GRAB_STRIKE: int = 4
const KIND_THROW: int = 5
const KIND_SUPER: int = 6
const KIND_TEAM: int = 7
const KIND_ENEMY: int = 8

# Move header offsets.
const M_KIND: int = 0
const M_STARTUP: int = 1
const M_ACTIVE: int = 2
const M_RECOVERY: int = 3
const M_TOTAL: int = 4
const M_DAMAGE: int = 5
const M_HITSTUN: int = 6
const M_BLOCKSTUN: int = 7
const M_HITSTOP: int = 8
const M_KB_X: int = 9
const M_KB_Y: int = 10
const M_LIFT: int = 11
const M_FLAGS: int = 12
const M_STEP_X: int = 13
const M_CANCEL_FROM: int = 14
const M_CANCEL_TO: int = 15
const M_NEXT: int = 16
const M_INV_FROM: int = 17
const M_INV_TO: int = 18
const M_METER_PCT: int = 19
const M_BODY_DAMAGE: int = 20
const M_ROWS: int = 21
const M_HEADER: int = 22

# Hitbox row offsets (Fx).
const R_FROM: int = 0
const R_TO: int = 1
const R_OX: int = 2
const R_OY: int = 3
const R_W: int = 4
const R_H: int = 5
const ROW_SIZE: int = 6

# Move flags.
const F_LAUNCHES: int = 1
const F_KNOCKS_DOWN: int = 2
const F_BLOCKABLE: int = 4
const F_PARRYABLE: int = 8
const F_STAGGERS_ARMOUR: int = 16
const F_HITS_AIRBORNE: int = 32
const F_HITS_GROUNDED: int = 64

# Kit offsets. Move entries are move indices, or -1 when the kit has no such move.
const KIT_HEALTH: int = 0
const KIT_HURT_W: int = 1
const KIT_HURT_H: int = 2
const KIT_CAN_JUMP: int = 3
const KIT_CAN_DODGE: int = 4
const KIT_GRABBABLE: int = 5
const KIT_LAUNCHABLE: int = 6
const KIT_DEFENCE: int = 7
const KIT_LIGHT: int = 8
const KIT_HEAVY: int = 9
const KIT_LAUNCHER: int = 10
const KIT_AIR_LIGHT: int = 11
const KIT_AIR_HEAVY: int = 12
const KIT_GRAB_STRIKE: int = 13
const KIT_THROW_F: int = 14
const KIT_THROW_B: int = 15
const KIT_THROW_U: int = 16
const KIT_THROW_D: int = 17
const KIT_SUPER: int = 18
const KIT_TEAM: int = 19
const KIT_AUTO_COUNT: int = 20
const KIT_AUTO_0: int = 21
const AUTO_MAX: int = 4
const KIT_SIZE: int = 25

var moves: Array[PackedInt32Array] = []
var move_names: Array[StringName] = []
var kits: Array[PackedInt32Array] = []
var kit_names: Array[StringName] = []


func move_count() -> int:
	return moves.size()


func get_move(move_id: int, field: int) -> int:
	return moves[move_id][field]


func has_flag(move_id: int, flag: int) -> bool:
	return (moves[move_id][M_FLAGS] & flag) != 0


func row_count(move_id: int) -> int:
	return moves[move_id][M_ROWS]


func row(move_id: int, r: int, field: int) -> int:
	return moves[move_id][M_HEADER + r * ROW_SIZE + field]


func move_index(move_name: StringName) -> int:
	return move_names.find(move_name)


func kit_index(kit_name: StringName) -> int:
	return kit_names.find(kit_name)


func get_kit(kit_id: int, field: int) -> int:
	return kits[kit_id][field]


## True while [param tick] is inside the move's cancel window.
func in_cancel_window(move_id: int, tick: int) -> bool:
	var m: PackedInt32Array = moves[move_id]
	return m[M_CANCEL_FROM] >= 0 and tick >= m[M_CANCEL_FROM] and tick <= m[M_CANCEL_TO]


## True while [param tick] is inside the move's invulnerable frames.
func is_invulnerable_at(move_id: int, tick: int) -> bool:
	var m: PackedInt32Array = moves[move_id]
	return m[M_INV_FROM] >= 0 and tick >= m[M_INV_FROM] and tick <= m[M_INV_TO]
