class_name GameDefs
extends Resource
## Root of the game's data definitions (DATA-01). Empty in U1; U2 adds moves, U3 classes,
## U4 enemies and waves, U6 the boss. Kept now so the simulation's constructor is stable.

@export var version: int = 1
