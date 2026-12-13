class_name PlayerAssists
extends RefCounted
## Per-player assist settings that change the rules for that player (BR-SET-04).
## Read by the simulation from U2 (damage) and U3 (defence window); stored from U1.

const DEFENCE_NORMAL: int = 0
const DEFENCE_WIDE: int = 1
const DEFENCE_WIDEST: int = 2

var simplified_combos: bool = false
## Percentage of normal damage taken: 100, 75 or 50.
var damage_taken_pct: int = 100
var defence_window: int = DEFENCE_NORMAL


func copy() -> PlayerAssists:
	var a := PlayerAssists.new()
	a.simplified_combos = simplified_combos
	a.damage_taken_pct = damage_taken_pct
	a.defence_window = defence_window
	return a


func equals(other: PlayerAssists) -> bool:
	return (
		simplified_combos == other.simplified_combos
		and damage_taken_pct == other.damage_taken_pct
		and defence_window == other.defence_window
	)
