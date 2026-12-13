class_name ProfileData
extends RefCounted
## Everything saved for the player (domain-entities §3). U1 saves settings only;
## progression is filled from U5 and U7.

var settings: SettingsModel = SettingsModel.new()
var progression: Dictionary = {}


static func defaults() -> ProfileData:
	return ProfileData.new()


func to_dict() -> Dictionary:
	return {"settings": settings.to_data(), "progression": progression.duplicate(true)}


## Reads the save form. Invalid or missing values are repaired with defaults; the number
## repaired is appended to [param repaired].
static func from_dict(data: Dictionary, repaired: Array = []) -> ProfileData:
	var p := ProfileData.new()
	var fixes: int = 0
	var s: Variant = data.get("settings")
	if s is Dictionary:
		var sd: Dictionary = s
		var counts: Array = []
		p.settings = SettingsModel.from_data(sd, counts)
		var n: int = counts[0]
		fixes += n
	else:
		fixes += 1
	var prog: Variant = data.get("progression")
	if prog is Dictionary:
		var pd: Dictionary = prog
		p.progression = pd.duplicate(true)
	else:
		fixes += 1
	repaired.append(fixes)
	return p


func equals(other: ProfileData) -> bool:
	return to_dict() == other.to_dict()
