class_name AudioView
extends Node
## AudioView (VIEW-04, basic; PAT-PRF-10): placeholder sounds for the fight's events.
##
## A fixed pool of 12 players on the SFX bus, made once. Each event kind has its own sound, so
## hits stay readable with every visual effect off (BR-FX-04). When the pool is full, the
## oldest sound of the lowest priority is taken back, but only for a sound of at least that
## priority. At most 3 copies of one sound start per drawn frame. Sounds are loaded from
## assets/audio/placeholder/ when present; a missing file is silent, not an error.

const POOL: int = 12
const COPIES_PER_FRAME: int = 3
const FOLDER: String = "res://assets/audio/placeholder"
const BUS: StringName = &"SFX"

## Sound name -> priority (higher wins when the pool is full).
const PRIORITY: Dictionary = {
	&"super": 5,
	&"team": 5,
	&"not_ready": 4,
	&"parry": 4,
	&"hit_heavy": 3,
	&"throw": 3,
	&"hit_light": 2,
	&"block": 2,
	&"armour": 2,
	&"grab": 2,
	&"thud": 1,
	&"dodge": 1,
	&"whiff": 1,
}

## Event kinds that are deliberately silent (they have no sound of their own).
const SILENT: Array[StringName] = [
	CombatEvents.PLAYER_SPAWNED,
	CombatEvents.POOL_FULL,
	CombatEvents.ATTACK_STARTED,
	CombatEvents.METER_CHANGED,
	CombatEvents.LAUNCHED,
	CombatEvents.GOT_UP,
	CombatEvents.LANDED,
	CombatEvents.DEBUG_APPLIED,
]

var _players: Array[AudioStreamPlayer] = []
var _playing: PackedStringArray = PackedStringArray()
var _started_at := PackedInt64Array()
var _streams: Dictionary = {}
var _this_frame: Dictionary = {}
var _serial: int = 0


func _ready() -> void:
	for i: int in range(POOL):
		var p := AudioStreamPlayer.new()
		p.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		add_child(p)
		_players.append(p)
	_playing.resize(POOL)
	_started_at.resize(POOL)
	for sound: StringName in PRIORITY:
		var path: String = "%s/%s.ogg" % [FOLDER, sound]
		_streams[sound] = load(path) if ResourceLoader.exists(path) else null


func _process(_delta: float) -> void:
	begin_frame()


## The sound for an event, or &"" for none.
static func sound_for(e: SimEvent) -> StringName:
	match e.type:
		CombatEvents.HIT_LANDED:
			if e.payload.get("armour", false):
				return &""  # ArmourAbsorbed plays the armour sound
			return &"hit_heavy" if e.payload.get("heavy", false) else &"hit_light"
		CombatEvents.HIT_BLOCKED:
			return &"block"
		CombatEvents.HIT_PARRIED:
			return &"parry"
		CombatEvents.ARMOUR_ABSORBED:
			return &"armour"
		CombatEvents.WHIFFED, CombatEvents.GRAB_BROKEN:
			return &"whiff"
		CombatEvents.GRAB_STARTED:
			return &"grab"
		CombatEvents.THROWN:
			return &"throw"
		CombatEvents.KNOCKED_DOWN:
			return &"thud"
		CombatEvents.DODGE_STARTED:
			return &"dodge"
		CombatEvents.SUPER_STARTED:
			return &"super"
		CombatEvents.TEAM_ATTACK_STARTED:
			return &"team"
		CombatEvents.SUPER_NOT_READY, CombatEvents.TEAM_ATTACK_UNAVAILABLE:
			return &"not_ready"
	return &""


func on_events(result: TickResult) -> void:
	for e: SimEvent in result.events:
		var sound: StringName = sound_for(e)
		if sound != &"":
			play(sound)


## Starts [param sound] if the per-frame limit and the pool allow. Returns the player used,
## or -1.
func play(sound: StringName) -> int:
	var copies: int = _this_frame.get(sound, 0)
	if copies >= COPIES_PER_FRAME:
		return -1
	var priority: int = PRIORITY.get(sound, 0)
	var slot: int = _pick_player(priority)
	if slot < 0:
		return -1
	_this_frame[sound] = copies + 1
	_serial += 1
	_playing[slot] = String(sound)
	_started_at[slot] = _serial
	var p: AudioStreamPlayer = _players[slot]
	p.stop()
	var stream: AudioStream = _streams.get(sound)
	p.stream = stream
	if stream != null:
		p.play()
	return slot


## Marks a player free once its sound has ended (and for tests, by hand).
func release(slot: int) -> void:
	_playing[slot] = ""
	_players[slot].stop()


## Stops every sound and drops the streams, so no playback outlives the view (a playback
## still sounding at quit is reported by the engine as leaked).
func stop_all() -> void:
	for i: int in range(_players.size()):
		release(i)
		_players[i].stream = null


func _exit_tree() -> void:
	stop_all()


func begin_frame() -> void:
	_this_frame.clear()
	for i: int in range(_players.size()):
		if _playing[i] != "" and _players[i].stream != null and not _players[i].playing:
			_playing[i] = ""


func playing_count() -> int:
	var n: int = 0
	for s: String in _playing:
		if s != "":
			n += 1
	return n


func playing_sound(slot: int) -> StringName:
	return StringName(_playing[slot])


## A free player, else the oldest of the lowest priority if that is not above [param priority].
func _pick_player(priority: int) -> int:
	var victim: int = -1
	var victim_priority: int = 0
	for i: int in range(_players.size()):
		if _playing[i] == "":
			return i
		var p: int = PRIORITY.get(StringName(_playing[i]), 0)
		if (
			victim < 0
			or p < victim_priority
			or (p == victim_priority and _started_at[i] < _started_at[victim])
		):
			victim = i
			victim_priority = p
	if victim >= 0 and victim_priority <= priority:
		return victim
	return -1
