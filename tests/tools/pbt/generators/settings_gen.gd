class_name SettingsGen
extends RefCounted
## Settings generators (PBT-07): set_value requests that are valid or deliberately invalid
## (wrong type, out of range, unknown key), and complete valid settings models.

const BAD_VALUES: Array = [-1, 101, 1000, 0.5, "", "HUGE", null, true, [], {}]
const BAD_KEYS: Array[String] = ["", "audio", "slot4.hold_to_mash", "slot0.audio.master", "x"]


static func any_key() -> Gen:
	return Gen.one_of_gens(
		[Gen.one_of(Array(SettingsSchema.all_keys())), Gen.one_of(BAD_KEYS)]
	)


## A valid value for a known key.
static func valid_value(key: String) -> Gen:
	var setting_name: String = SettingsSchema.name_of(key)
	var allowed: Array = SettingsSchema.allowed_of(setting_name)
	match SettingsSchema.type_of(setting_name):
		SettingsSchema.Type.INT:
			var lo: int = allowed[0]
			var hi: int = allowed[1]
			return Gen.int_range(lo, hi)
		SettingsSchema.Type.BOOL:
			return Gen.boolean()
		SettingsSchema.Type.ENUM:
			return Gen.one_of(allowed)
		SettingsSchema.Type.BINDINGS_KEYBOARD:
			return bindings(GameAction.KIND_KEYBOARD)
		_:
			return bindings(GameAction.KIND_JOYPAD)


## A binding set reached by random rebinds from the defaults (always valid).
static func bindings(kind: int) -> Gen:
	return RebindGen.requests(12).map(
		func(reqs: Array) -> BindingSet:
			var b: BindingSet = BindingSet.default_for(kind)
			for r: Array in reqs:
				var action: int = r[0]
				var index: int = r[1]
				b.rebind(action, RebindGen.code_for(kind, index))
			return b
	)


## [key, value] where the value is valid about half the time.
static func request() -> Gen:
	var keys: Gen = any_key()
	return Gen.new(
		func(src: PbtSource) -> Array:
			var key: String = keys.generate(src)
			if src.draw(2) == 1 and SettingsSchema.name_of(key) != "":
				return [key, valid_value(key).generate(src)]
			return [key, BAD_VALUES[src.draw(BAD_VALUES.size())]]
	)


## A full valid SettingsModel with random values.
static func model() -> Gen:
	return Gen.new(
		func(src: PbtSource) -> SettingsModel:
			var m := SettingsModel.new()
			for key: String in SettingsSchema.all_keys():
				m.set_value(key, valid_value(key).generate(src))
			return m
	)
