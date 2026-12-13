class_name CombatDebugKeys
extends Node
## Combat debug controls for the U2 playtest gate (playtest builds only; removed elsewhere).
##
## F4 or Back + Y: show or hide the hitbox overlay. F5 or Back + X: cycle that player's
## defence mode (block, parry, super armour); the keyboard key changes the keyboard player,
## the pad combo that pad's player. F6 or Back + B: cycle every dummy's mode. F7 or Back + RB:
## add a dummy, or remove them all at 4. Commands go to the simulation as debug commands, so
## replays record them (PAT-DET-08). A notice confirms each change.

const DEFENCE_KEYS: Dictionary = {
	FighterKit.Defence.NONE: "debug.defence.none",
	FighterKit.Defence.BLOCK: "debug.defence.block",
	FighterKit.Defence.PARRY: "debug.defence.parry",
	FighterKit.Defence.SUPER_ARMOUR: "debug.defence.armour",
}
const MODE_KEYS: Array[String] = ["debug.dummy.stand", "debug.dummy.block", "debug.dummy.attack"]

## Set by Main.
var hitbox_overlay: HitboxOverlay = null
var overlay: DebugOverlay = null


func _ready() -> void:
	if not DebugOverlay.enabled_for(OS.has_feature("playtest"), OS.is_debug_build()):
		queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo:
			_key(k.physical_keycode)
	elif event is InputEventJoypadButton:
		var b: InputEventJoypadButton = event
		if b.pressed and Input.is_joy_button_pressed(b.device, JOY_BUTTON_BACK):
			_pad(b.device, b.button_index)


func _key(code: Key) -> void:
	match code:
		KEY_F4:
			toggle_hitboxes()
		KEY_F5:
			cycle_defence(InputService.slots.slot_of(DeviceRef.keyboard()))
		KEY_F6:
			send(GameSimulation.CMD_CYCLE_DUMMY_MODE, 0)
		KEY_F7:
			send(GameSimulation.CMD_CYCLE_DUMMY_COUNT, 0)


func _pad(device: int, button: JoyButton) -> void:
	match button:
		JOY_BUTTON_Y:
			toggle_hitboxes()
		JOY_BUTTON_X:
			cycle_defence(InputService.slots.slot_of(DeviceRef.joypad(device)))
		JOY_BUTTON_B:
			send(GameSimulation.CMD_CYCLE_DUMMY_MODE, 0)
		JOY_BUTTON_RIGHT_SHOULDER:
			send(GameSimulation.CMD_CYCLE_DUMMY_COUNT, 0)


func toggle_hitboxes() -> void:
	if hitbox_overlay != null:
		hitbox_overlay.toggle()


func cycle_defence(slot: int) -> void:
	if slot >= 0:
		send(GameSimulation.CMD_CYCLE_DEFENCE, slot)


## Queues a debug command for the next tick. False when there is no fight or debug is off.
func send(command: int, argument: int) -> bool:
	if GameSession.sim == null:
		return false
	return GameSession.sim.queue_debug(command, argument)


## Confirms applied commands with a notice (Main forwards each tick's events).
func on_events(result: TickResult) -> void:
	if overlay == null or GameSession.sim == null:
		return
	for e: SimEvent in result.events:
		if e.type == CombatEvents.DEBUG_APPLIED:
			var text: String = describe(GameSession.sim.get_state(), e.payload)
			if not text.is_empty():
				overlay.show_notice(text)


## The notice for an applied command, read from the state after it applied.
static func describe(s: WorldState, payload: Dictionary) -> String:
	var command: int = payload.get("command", 0)
	var argument: int = payload.get("argument", 0)
	match command:
		GameSimulation.CMD_CYCLE_DEFENCE:
			var f: Fighter = s.player(argument)
			if f == null:
				return ""
			var mode_key: String = DEFENCE_KEYS.get(f.defence_mode, "debug.defence.none")
			var mode: String = Loc.t(mode_key)
			return Loc.t("debug.defence", {"n": argument + 1, "mode": mode})
		GameSimulation.CMD_CYCLE_DUMMY_MODE:
			for i: int in range(s.fighter_count):
				var d: Fighter = s.fighters[i]
				if d.kind == Fighter.KIND_DUMMY:
					var key: String = MODE_KEYS[clampi(d.dummy_mode, 0, 2)]
					return Loc.t("debug.dummy_mode", {"mode": Loc.t(key)})
			return Loc.t("debug.dummies", {"count": 0})
		GameSimulation.CMD_CYCLE_DUMMY_COUNT:
			return Loc.t("debug.dummies", {"count": s.dummy_count()})
	return ""
