class_name SettingsModel
extends RefCounted
## All setting values (pure; SettingsService wraps it). Every stored value is always valid
## (P6): invalid values are refused and change nothing (BR-SET-01).

var _values: Dictionary = {}


func _init() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	_values.clear()
	for key: String in SettingsSchema.all_keys():
		_values[key] = SettingsSchema.default_of(SettingsSchema.name_of(key))


func has_key(key: String) -> bool:
	return _values.has(key)


## The value for [param key]; binding sets are returned as copies. Null for unknown keys.
func get_value(key: String) -> Variant:
	var v: Variant = _values.get(key)
	if v is BindingSet:
		var b: BindingSet = v
		return b.copy()
	return v


## Stores [param value] if it is valid for [param key]. Returns false and changes nothing
## otherwise.
func set_value(key: String, value: Variant) -> bool:
	if not SettingsSchema.is_valid(key, value):
		return false
	if value is BindingSet:
		var b: BindingSet = value
		_values[key] = b.copy()
	else:
		_values[key] = value
	return true


func bindings(slot: int, kind: int) -> BindingSet:
	var setting_name: String = (
		"bindings.keyboard" if kind == GameAction.KIND_KEYBOARD else "bindings.joypad"
	)
	return get_value(SettingsSchema.slot_key(slot, setting_name))


## Rebinds one action for one slot and device kind (BR-INP-05, US-31).
func rebind(slot: int, kind: int, action: int, code: int) -> RebindResult:
	var b: BindingSet = bindings(slot, kind)
	var r: RebindResult = b.rebind(action, code)
	if r.changed():
		var setting_name: String = (
			"bindings.keyboard" if kind == GameAction.KIND_KEYBOARD else "bindings.joypad"
		)
		set_value(SettingsSchema.slot_key(slot, setting_name), b)
	return r


func slot_bool(slot: int, setting_name: String) -> bool:
	var v: bool = _values[SettingsSchema.slot_key(slot, setting_name)]
	return v


func player_assists(slot: int) -> PlayerAssists:
	var a := PlayerAssists.new()
	a.simplified_combos = slot_bool(slot, "simplified_combos")
	var dmg: String = _values[SettingsSchema.slot_key(slot, "assist.damage_taken")]
	var win: String = _values[SettingsSchema.slot_key(slot, "assist.defence_window")]
	a.damage_taken_pct = SettingsSchema.DAMAGE_TAKEN_PCT[dmg]
	a.defence_window = SettingsSchema.DEFENCE_WINDOW[win]
	return a


func copy() -> SettingsModel:
	var m := SettingsModel.new()
	for key: String in _values:
		m.set_value(key, get_value(key))
	return m


## Save form: plain JSON types only.
func to_data() -> Dictionary:
	var d: Dictionary = {}
	for key: String in SettingsSchema.all_keys():
		var v: Variant = _values[key]
		if v is BindingSet:
			var b: BindingSet = v
			d[key] = b.to_data()
		else:
			d[key] = v
	return d


## Reads the save form. Missing or invalid values get their defaults (BR-SAVE-09); the number
## repaired is added to [param repaired] (an Array that receives one int). Unknown keys are
## ignored.
static func from_data(data: Dictionary, repaired: Array = []) -> SettingsModel:
	var m := SettingsModel.new()
	var fixes: int = 0
	for key: String in SettingsSchema.all_keys():
		if not data.has(key):
			fixes += 1
			continue
		var v: Variant = _from_json(key, data[key])
		if not m.set_value(key, v):
			fixes += 1
	repaired.append(fixes)
	return m


## JSON gives every number as a float; turn whole numbers back into ints, and binding
## dictionaries back into BindingSets.
static func _from_json(key: String, v: Variant) -> Variant:
	match SettingsSchema.type_of(SettingsSchema.name_of(key)):
		SettingsSchema.Type.INT:
			if v is float:
				var f: float = v
				if f == roundf(f) and absf(f) < 1e15:
					return roundi(f)
			return v
		SettingsSchema.Type.BINDINGS_KEYBOARD:
			return BindingSet.from_data(GameAction.KIND_KEYBOARD, v)
		SettingsSchema.Type.BINDINGS_JOYPAD:
			return BindingSet.from_data(GameAction.KIND_JOYPAD, v)
	return v


func equals(other: SettingsModel) -> bool:
	return to_data() == other.to_data()
