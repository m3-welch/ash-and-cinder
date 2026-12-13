class_name ProfileGen
extends RefCounted
## Valid profiles for the save round-trip (P1). Progression is empty until U5 defines it.


static func profile() -> Gen:
	return SettingsGen.model().map(
		func(m: SettingsModel) -> ProfileData:
			var p := ProfileData.new()
			p.settings = m
			return p
	)
