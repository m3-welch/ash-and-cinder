class_name RebindGen
extends RefCounted
## Rebind request sequences for P7 (PBT-06 style stateful test): actions and inputs drawn
## mostly from codes that are already bound, so swaps and fixed-input clashes are common.

const KEY_POOL: Array[int] = [
	KEY_J,
	KEY_K,
	KEY_L,
	KEY_I,
	KEY_U,
	KEY_O,
	KEY_SPACE,
	KEY_W,
	KEY_A,
	KEY_S,
	KEY_D,
	KEY_ESCAPE,
	KEY_Q,
	KEY_E,
	KEY_SHIFT,
	KEY_ENTER,
	KEY_UP,
	KEY_LEFT,
	0
]


static func joypad_pool() -> Array[int]:
	var pool: Array[int] = []
	for b: int in range(GameAction.MAX_JOY_BUTTON + 1):
		pool.append(b)
	pool.append(GameAction.axis_code(JOY_AXIS_TRIGGER_LEFT))
	pool.append(GameAction.axis_code(JOY_AXIS_TRIGGER_RIGHT))
	pool.append(GameAction.axis_code(JOY_AXIS_LEFT_X))
	pool.append(999)
	return pool


static func device_kind() -> Gen:
	return Gen.one_of([GameAction.KIND_KEYBOARD, GameAction.KIND_JOYPAD])


## Pairs [action, code index]; the index is mapped into the pool for the chosen kind.
static func requests(max_len: int) -> Gen:
	var req: Gen = Gen.tuple([Gen.int_range(0, GameAction.COUNT - 1), Gen.int_range(0, 40)])
	return Gen.array_of(req, 1, max_len)


static func code_for(kind: int, index: int) -> int:
	var pool: Array[int] = KEY_POOL if kind == GameAction.KIND_KEYBOARD else joypad_pool()
	return pool[index % pool.size()]
