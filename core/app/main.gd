extends Node
## Main scene (frontend-components): boots the services, then draws the latest simulation
## state each frame.
##
## Boot order: translations, the profile (with a notice if it was damaged or too new), the
## settings from the profile (saved through SaveService), then GameSession shows the title.

## Tests turn this off to set up the services before booting by hand.
@export var auto_boot: bool = true

@onready var screen_root: ScreenScaler = $ScreenRoot
@onready var camera_view: CameraView = $ScreenRoot/GameArea/GameViewport/WorldRoot/CameraView
@onready var flash_layer: FlashLayer = $ScreenRoot/GameArea/GameViewport/FlashCanvas/FlashLayer
@onready var player_tags: PlayerTags = $ScreenRoot/TextLayer/PlayerTags
@onready var shell_ui: ShellUi = $ScreenRoot/ShellUi


func _ready() -> void:
	screen_root.layout_changed.connect(_on_layout_changed)
	_on_layout_changed(screen_root.layout)
	camera_view.fx_view.floor_layer = camera_view.floor_layer
	camera_view.fx_view.flash_layer = flash_layer
	GameSession.sim_events.connect(_on_sim_events)
	if auto_boot:
		boot()


func boot() -> void:
	Loc.load_tables()
	var loaded: SaveLoadResult = SaveService.load_profile()
	SettingsService.use_model(SaveService.profile.settings)
	SettingsService.save_writer = SaveService.save_current
	shell_ui.set_notice(loaded.notice_key)
	GameSession.boot()


func _process(_delta: float) -> void:
	var state: WorldState = null
	var moves: MoveTable = null
	if GameSession.sim != null:
		state = GameSession.sim.get_state()
		moves = GameSession.sim.get_moves()
	camera_view.fx_view.advance()
	flash_layer.advance()
	camera_view.show_state(state, moves)
	player_tags.show_rects(FighterLayer.player_rects(state))


## Effects for each tick's events, with the effect settings as they are now (BR-FX-01).
func _on_sim_events(result: TickResult) -> void:
	var shake: int = SettingsService.get_value("access.screen_shake")
	var flash: int = SettingsService.get_value("access.flash")
	var blood: String = SettingsService.get_value("content.blood")
	camera_view.fx_view.on_events(result, shake, flash, FxView.blood_from_setting(blood))


func _on_layout_changed(layout: ScreenScale) -> void:
	player_tags.set_scale_factor(layout.factor)
