class_name HitboxDef
extends Resource
## One hitbox in a move's timeline (domain-entities §4). Sizes are whole pixels.
##
## The box is centred `offset_x` pixels in front of the fighter (flipped by facing), and rises
## from `offset_y` pixels above the feet. Depth reach is not set here: it is the global depth
## tolerance (BR-HIT-02). Each hitbox in a move is its own "hit index" (BR-HIT-04).

## First and last move frame (from 0) on which the box is active, inclusive.
@export var from_tick: int = 0
@export var to_tick: int = 0
@export var offset_x: int = 12
@export var offset_y: int = 16
@export var width: int = 20
@export var height: int = 16
