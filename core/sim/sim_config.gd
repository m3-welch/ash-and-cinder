class_name SimConfig
extends Resource
## Tunable simulation numbers (NFR-MNT-01). Distances and speeds are fixed point (Fx):
## 256 = one pixel, speeds per tick.

## Player test-box speed: 384 = 1.5 px per tick (90 px per second).
@export var box_speed: int = 384
## Stand-in drifter speed for the stress scene.
@export var drifter_speed: int = 256
## Drifters pick a new direction every this many ticks.
@export var drifter_turn_ticks: int = 30
## Fixed entity pool size (PAT-PRF-03). Running out is a test failure.
@export var max_entities: int = 64
