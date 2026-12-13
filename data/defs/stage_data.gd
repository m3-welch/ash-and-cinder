class_name StageData
extends Resource
## Base stage description (DATA-01). U1 uses only the floor and spawn points; U5's
## StageBuilder fills in the rest. Values are whole pixels in the 384x216 game space.

@export var id: StringName = &"test_floor"
## Walkable floor band, inclusive.
@export var floor_min_x: int = 16
@export var floor_max_x: int = 368
@export var floor_min_z: int = 128
@export var floor_max_z: int = 200
## Spawn point for each player slot P1 to P4.
@export var spawn_points: Array[Vector2i] = [
	Vector2i(80, 150), Vector2i(80, 178), Vector2i(120, 150), Vector2i(120, 178)
]
## Stand-in entities for the stress scene (0 in normal stages).
@export var stress_entities: int = 0
