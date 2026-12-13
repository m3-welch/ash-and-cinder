class_name GameDefs
extends Resource
## Root of the game's data definitions (DATA-01). U2 adds the fighter kits: the stand-in every
## player uses until U3's classes, and the training dummy. U3 adds classes, U4 enemies and
## waves, U6 the boss.

@export var version: int = 2
@export var player_kit: FighterKit = preload("res://data/fighters/standin/kit.tres")
@export var dummy_kit: FighterKit = preload("res://data/fighters/dummy/kit.tres")


## Every kit the simulation may use, for MoveCompiler.
func all_kits() -> Array[FighterKit]:
	var out: Array[FighterKit] = []
	for k: FighterKit in [player_kit, dummy_kit]:
		if k != null and not out.has(k):
			out.append(k)
	return out
