extends SceneTree
## Headless stress run (U2-NFR-REL-03): plays the u2_stress stage with the scripted inputs,
## one tick per frame, through the real fight view (every layer, gauges and audio) with every
## effect at maximum. Prints the tick and view times at the end.
## Usage: godot --headless -s res://tools/stress_run.gd -- [ticks]   (default 18000 = 5 min)
## tools/stress_run.sh fails the run on any engine error or warning in the log.

const DEFAULT_TICKS: int = 18000

var _sim: GameSimulation
var _camera: CameraView
var _flash: FlashLayer
var _gauges: PlayerGauges
var _audio: AudioView
var _ticks: int = DEFAULT_TICKS
var _t: int = 0
var _tick_usec := PackedInt64Array()
var _view_usec := PackedInt64Array()


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_valid_int():
		_ticks = maxi(1, args[0].to_int())
	var config: SimConfig = load(ReplayRecorder.SIM_CONFIG_PATH)
	var stage: StageData = load(StressInputs.STAGE_PATH)
	_sim = GameSimulation.new(config, stage, GameDefs.new(), 20261213)
	_camera = CameraView.new()
	for pair: Array in [
		["FloorLayer", FloorLayer],
		["ShadowLayer", ShadowLayer],
		["FighterLayer", FighterLayer],
		["FxLayer", FxView],
		["HitboxOverlay", HitboxOverlay],
	]:
		var script: GDScript = pair[1]
		var node: Node2D = script.new()
		node.name = pair[0]
		_camera.add_child(node)
	root.add_child(_camera)
	_flash = FlashLayer.new()
	root.add_child(_flash)
	_gauges = PlayerGauges.new()
	root.add_child(_gauges)
	_audio = AudioView.new()
	root.add_child(_audio)
	print("stress_run: %d ticks on %s" % [_ticks, StressInputs.STAGE_PATH])


func _process(_delta: float) -> bool:
	if _t == 0:
		# The layers are ready (their @onready links are set) from the first frame.
		_camera.fx_view.floor_layer = _camera.floor_layer
		_camera.fx_view.flash_layer = _flash
		_camera.hitbox_overlay.visible = true
	if _t == _ticks:
		_report()
		# Stop the sounds, then quit some frames later so the audio server lets go of them.
		_audio.stop_all()
		_t += 1
		return false
	if _t > _ticks + 30:
		return true
	if _t > _ticks:
		_t += 1
		return false
	var start: int = Time.get_ticks_usec()
	var result: TickResult = _sim.tick(StressInputs.inputs(_t))
	var mid: int = Time.get_ticks_usec()
	_camera.fx_view.on_events(result, 100, 100, FxView.Blood.FULL)
	_gauges.on_events(result)
	_audio.on_events(result)
	_camera.fx_view.advance()
	_flash.advance()
	_camera.show_state(_sim.get_state(), _sim.get_moves())
	_gauges.show_state(_sim.get_state())
	_audio.begin_frame()
	_tick_usec.append(mid - start)
	_view_usec.append(Time.get_ticks_usec() - mid)
	_t += 1
	return false


func _report() -> void:
	var ticks: Array = Array(_tick_usec)
	var views: Array = Array(_view_usec)
	ticks.sort()
	views.sort()
	print(
		(
			"stress_run: %d ticks, %d fighters; tick median %d us worst %d us; view median %d us worst %d us"
			% [
				_t,
				_sim.get_state().fighter_count,
				ticks[ticks.size() >> 1],
				ticks[-1],
				views[views.size() >> 1],
				views[-1],
			]
		)
	)
