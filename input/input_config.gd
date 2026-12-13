class_name InputConfig
extends Resource
## Tunable input numbers (domain-entities; NFR-MNT-01).

## Radial stick dead zone, 0 to 1 (BR-INP-03).
@export_range(0.0, 0.95) var dead_zone: float = 0.3
## Hold-instead-of-mash: one LIGHT press every this many ticks while held (BR-INP-08).
@export_range(1, 60) var mash_interval: int = 8
## Trigger travel (0 to 1) that counts as pressed, for actions bound to a trigger.
@export_range(0.05, 0.95) var trigger_threshold: float = 0.5
## Stick travel that counts as a menu up or down.
@export_range(0.1, 0.95) var menu_stick_threshold: float = 0.6
