class_name StageData
extends Resource
## Base stage description (DATA-01). U2 uses the floor, spawn points, width (for the camera)
## and training dummies; U5's StageBuilder fills in the rest. Values are whole pixels in the
## 384x216 game space.

enum DummyMode { STAND, BLOCK, ATTACK }

@export var id: StringName = &"test_floor"
## Walkable floor band, inclusive.
@export var floor_min_x: int = 16
@export var floor_max_x: int = 368
@export var floor_min_z: int = 128
@export var floor_max_z: int = 200
## Total stage width; the camera stays inside it (BR-MOV-05).
@export var width: int = 384
## Spawn point for each player slot P1 to P4.
@export var spawn_points: Array[Vector2i] = [
	Vector2i(80, 150), Vector2i(80, 178), Vector2i(120, 150), Vector2i(120, 178)
]
## Training dummies (playtest builds and tests only; BR-DUM-01).
@export var dummy_count: int = 0
@export var dummy_mode: DummyMode = DummyMode.STAND
## Where dummies stand; dummies beyond this list are placed at random (seeded) on the floor.
@export var dummy_points: Array[Vector2i] = []
