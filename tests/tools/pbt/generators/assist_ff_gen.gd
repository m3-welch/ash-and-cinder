class_name AssistFfGen
extends RefCounted
## Damage cases for P19: a base damage, whether attacker and target are on the same team, the
## friendly-fire rule, and the target's damage-taken assist.

const PCTS: Array[int] = [100, 75, 50]


## [base, same_team, assist index 0 to 2]
static func damage_case() -> Gen:
	return (
		Gen
		. tuple(
			[
				Gen.one_of_gens([Gen.int_range(0, 3), Gen.int_range(0, 400)]),
				Gen.boolean(),
				Gen.int_range(0, PCTS.size() - 1),
			]
		)
	)
