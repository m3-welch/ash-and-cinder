class_name SettingsSchema
extends RefCounted
## Every setting: scope, type, default and allowed values (domain-entities §2, BR-SET-01).
##
## Global keys are used as written. Slot keys are stored once per player slot as
## "slot<N>.<name>", N = 0 to 3 for P1 to P4 (BR-SET-02).

enum Scope { GLOBAL, SLOT }
enum Type { INT, BOOL, ENUM, BINDINGS_KEYBOARD, BINDINGS_JOYPAD }

const SLOT_COUNT: int = 4
const LOCALES: Array[String] = ["en"]

## key -> [scope, type, default, allowed]; allowed is [min, max] for INT, a list for ENUM.
const ENTRIES: Dictionary = {
	"audio.master": [Scope.GLOBAL, Type.INT, 80, [0, 100]],
	"audio.music": [Scope.GLOBAL, Type.INT, 80, [0, 100]],
	"audio.sfx": [Scope.GLOBAL, Type.INT, 80, [0, 100]],
	"video.fullscreen": [Scope.GLOBAL, Type.BOOL, true, []],
	"video.vsync": [Scope.GLOBAL, Type.BOOL, true, []],
	"access.subtitles": [Scope.GLOBAL, Type.BOOL, true, []],
	"access.subtitle_size":
	[Scope.GLOBAL, Type.ENUM, "MEDIUM", ["SMALL", "MEDIUM", "LARGE", "XLARGE"]],
	"access.subtitle_background": [Scope.GLOBAL, Type.BOOL, true, []],
	"access.screen_shake": [Scope.GLOBAL, Type.INT, 100, [0, 100]],
	"access.flash": [Scope.GLOBAL, Type.INT, 100, [0, 100]],
	"access.hitstop": [Scope.GLOBAL, Type.INT, 100, [0, 100]],
	"access.colour_mode":
	[Scope.GLOBAL, Type.ENUM, "OFF", ["OFF", "PROTANOPIA", "DEUTERANOPIA", "TRITANOPIA"]],
	"content.blood": [Scope.GLOBAL, Type.ENUM, "FULL", ["FULL", "REDUCED", "OFF"]],
	"rules.friendly_fire": [Scope.GLOBAL, Type.BOOL, false, []],
	"locale": [Scope.GLOBAL, Type.ENUM, "en", LOCALES],
	"bindings.keyboard": [Scope.SLOT, Type.BINDINGS_KEYBOARD, null, []],
	"bindings.joypad": [Scope.SLOT, Type.BINDINGS_JOYPAD, null, []],
	"hold_to_mash": [Scope.SLOT, Type.BOOL, false, []],
	"simplified_combos": [Scope.SLOT, Type.BOOL, false, []],
	"assist.damage_taken": [Scope.SLOT, Type.ENUM, "NORMAL", ["NORMAL", "REDUCED", "LOW"]],
	"assist.defence_window": [Scope.SLOT, Type.ENUM, "NORMAL", ["NORMAL", "WIDE", "WIDEST"]],
}

## Settings that change the rules and go to the simulation (BR-SET-04).
const RULE_NAMES: Array[String] = [
	"rules.friendly_fire",
	"access.hitstop",
	"simplified_combos",
	"assist.damage_taken",
	"assist.defence_window",
]

const DAMAGE_TAKEN_PCT: Dictionary = {"NORMAL": 100, "REDUCED": 75, "LOW": 50}
const DEFENCE_WINDOW: Dictionary = {
	"NORMAL": PlayerAssists.DEFENCE_NORMAL,
	"WIDE": PlayerAssists.DEFENCE_WIDE,
	"WIDEST": PlayerAssists.DEFENCE_WIDEST,
}


static func slot_key(slot: int, setting_name: String) -> String:
	return "slot%d.%s" % [slot, setting_name]


## Every stored key, slot keys expanded, in a fixed order.
static func all_keys() -> PackedStringArray:
	var out := PackedStringArray()
	for setting_name: String in ENTRIES:
		if scope_of(setting_name) == Scope.GLOBAL:
			out.append(setting_name)
	for slot: int in range(SLOT_COUNT):
		for setting_name: String in ENTRIES:
			if scope_of(setting_name) == Scope.SLOT:
				out.append(slot_key(slot, setting_name))
	return out


## The schema name for a stored key ("slot2.hold_to_mash" -> "hold_to_mash"), or "".
static func name_of(key: String) -> String:
	if ENTRIES.has(key) and scope_of(key) == Scope.GLOBAL:
		return key
	if key.begins_with("slot") and key.length() > 6 and key[5] == ".":
		var slot_text: String = key.substr(4, 1)
		var rest: String = key.substr(6)
		if slot_text.is_valid_int() and slot_text.to_int() < SLOT_COUNT and ENTRIES.has(rest):
			if scope_of(rest) == Scope.SLOT:
				return rest
	return ""


static func slot_of(key: String) -> int:
	if key.begins_with("slot") and name_of(key) != "" and scope_of(name_of(key)) == Scope.SLOT:
		return key.substr(4, 1).to_int()
	return -1


static func scope_of(setting_name: String) -> Scope:
	var e: Array = ENTRIES[setting_name]
	return e[0]


static func type_of(setting_name: String) -> Type:
	var e: Array = ENTRIES[setting_name]
	return e[1]


static func default_of(setting_name: String) -> Variant:
	match type_of(setting_name):
		Type.BINDINGS_KEYBOARD:
			return BindingSet.default_keyboard()
		Type.BINDINGS_JOYPAD:
			return BindingSet.default_joypad()
	var e: Array = ENTRIES[setting_name]
	return e[2]


static func allowed_of(setting_name: String) -> Array:
	var e: Array = ENTRIES[setting_name]
	return e[3]


static func is_rule(setting_name: String) -> bool:
	return RULE_NAMES.has(setting_name)


## Whether [param value] is allowed for [param key] (BR-SET-01). Types are strict.
static func is_valid(key: String, value: Variant) -> bool:
	var setting_name: String = name_of(key)
	if setting_name.is_empty():
		return false
	var allowed: Array = allowed_of(setting_name)
	match type_of(setting_name):
		Type.INT:
			if not value is int:
				return false
			var i: int = value
			var lo: int = allowed[0]
			var hi: int = allowed[1]
			return i >= lo and i <= hi
		Type.BOOL:
			return value is bool
		Type.ENUM:
			return value is String and allowed.has(value)
		Type.BINDINGS_KEYBOARD:
			return _is_binding_set(value, GameAction.KIND_KEYBOARD)
		Type.BINDINGS_JOYPAD:
			return _is_binding_set(value, GameAction.KIND_JOYPAD)
	return false


static func _is_binding_set(value: Variant, kind: int) -> bool:
	if not value is BindingSet:
		return false
	var b: BindingSet = value
	return b.kind == kind and b.is_valid()
