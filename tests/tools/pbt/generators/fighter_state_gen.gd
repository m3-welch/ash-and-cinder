class_name FighterStateGen
extends RefCounted
## Reachable fight states for properties (PAT-TST-03): a state is never written by hand; it is
## reached by playing generated inputs from a fresh fight. The generated value is the recipe
## (seed and inputs), so a failing case can be replayed and shrunk; play() turns it into the
## fight.


## {seed, ticks} for [param players] players; up to [param max_runs] held runs per player.
static func reached(max_runs: int, players: int) -> Gen:
	return Gen.tuple([Gen.int_range(0, 0x7FFFFFFF), InputStreamGen.fight(max_runs, players)]).map(
		func(t: Array) -> Dictionary: return {"seed": t[0], "ticks": t[1]}
	)


## Plays [param recipe] into a new fight with [param players] players and [param dummies]
## dummies in [param mode] (friendly fire as given, so players can reach every hit state).
static func play(
	recipe: Dictionary, players: int, dummies: int, mode: int, friendly_fire: bool
) -> CombatFixture:
	var seed_value: int = recipe["seed"]
	var fx := CombatFixture.make(players, dummies, mode, seed_value)
	fx.sim.set_rules(friendly_fire)
	var ticks: Array = recipe["ticks"]
	for inputs: Dictionary in ticks:
		fx.sim.tick(inputs)
	return fx
