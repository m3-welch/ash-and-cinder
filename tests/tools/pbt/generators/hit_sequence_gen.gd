class_name HitSequenceGen
extends RefCounted
## Attack sequences for juggle properties (P13): presses with short waits between them, mixing
## lights, heavies and jump-ins, the way a player chases a launched target.


## [wait ticks, buttons] pairs.
static func presses(max_len: int) -> Gen:
	var step: Gen = (
		Gen
		. tuple(
			[
				Gen.int_range(0, 10),
				(
					Gen
					. one_of(
						[
							InputFrame.BTN_LIGHT,
							InputFrame.BTN_LIGHT,
							InputFrame.BTN_HEAVY,
							InputFrame.BTN_JUMP,
							InputFrame.BTN_SUPER,
						]
					)
				),
			]
		)
	)
	return Gen.array_of(step, 1, max_len)
