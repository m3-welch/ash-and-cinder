class_name SteamKeyFilter
extends RefCounted
## Drops the keyboard keys that Steam's Desktop Mode layout sends alongside Steam Deck buttons.
##
## In SteamOS Desktop Mode, outside a Steam launch, Steam's desktop controller layout makes the
## Deck's A also press Enter, B Escape and Y Space. Each press then reaches the game twice: the
## key first, then the pad button about 16 ms later (measured on the Deck). Without a filter,
## one A press joins both the keyboard and the pad, and B (dodge) pauses the game for a joined
## keyboard player.
##
## While a Steam Deck controller is connected, InputService holds a menu key that Steam maps
## from a Deck button for up to HOLD_MS. If the matching pad button arrives in that time, the
## key is dropped; otherwise it is released and acts as normal, so a real keyboard still works
## (with that much delay). Gameplay reads keys directly and is not filtered: launching through
## Steam, which gives the Deck a gamepad layout, avoids the keys altogether.

## How long a key waits for its pad button. The measured gap is about 16 ms.
const HOLD_MS: int = 60
## Keys Steam's desktop layout sends for Deck buttons (controller_base/desktop_neptune.vdf).
const STEAM_KEYS: Dictionary = {
	KEY_ENTER: JOY_BUTTON_A,
	KEY_ESCAPE: JOY_BUTTON_B,
	KEY_SPACE: JOY_BUTTON_Y,
}

## Held keys, oldest first: [physical keycode, time in ms, the event].
var _held: Array[Array] = []


## Whether a joypad name is the Steam Deck's built-in controller.
static func is_steam_deck(joy_name: String) -> bool:
	return joy_name.contains("Steam Deck")


## Whether [param code] is a key this filter may hold.
static func holds(code: int) -> bool:
	return STEAM_KEYS.has(code)


## Holds a key press until [method due] releases it or [method on_pad] drops it.
func hold(code: int, now_ms: int, event: InputEvent) -> void:
	_held.append([code, now_ms, event])


## A pad button press: drops the oldest held key that Steam maps from this button. Returns
## whether one was dropped.
func on_pad(button: int, now_ms: int) -> bool:
	for i: int in range(_held.size()):
		var code: int = _held[i][0]
		var at: int = _held[i][1]
		if STEAM_KEYS[code] == button and now_ms - at <= HOLD_MS:
			_held.remove_at(i)
			return true
	return false


## Held key events whose wait is over, oldest first; they are removed from the filter.
func due(now_ms: int) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	while not _held.is_empty():
		var at: int = _held[0][1]
		if now_ms - at < HOLD_MS:
			break
		var event: InputEvent = _held[0][2]
		out.append(event)
		_held.remove_at(0)
	return out


func held_count() -> int:
	return _held.size()
