class_name DeviceRef
extends RefCounted
## An input device: the keyboard, or one joypad (the Steam Deck's controls are a joypad).

var kind: int = GameAction.KIND_KEYBOARD
## Godot joypad index; -1 for the keyboard.
var joy_id: int = -1
## For choosing button labels and glyphs.
var model_guid: String = ""
var display_name: String = ""


static func keyboard() -> DeviceRef:
	var d := DeviceRef.new()
	d.kind = GameAction.KIND_KEYBOARD
	d.joy_id = -1
	return d


static func joypad(id: int, guid: String = "", p_name: String = "") -> DeviceRef:
	var d := DeviceRef.new()
	d.kind = GameAction.KIND_JOYPAD
	d.joy_id = id
	d.model_guid = guid
	d.display_name = p_name
	return d


func is_keyboard() -> bool:
	return kind == GameAction.KIND_KEYBOARD


func same_device(other: DeviceRef) -> bool:
	return other != null and kind == other.kind and joy_id == other.joy_id


func _to_string() -> String:
	return "keyboard" if is_keyboard() else "joypad %d" % joy_id
