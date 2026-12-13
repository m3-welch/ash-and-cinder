extends Node
## Main scene (frontend-components): boots the services, then draws the latest simulation
## state each frame.
##
## Boot order: translations, the profile (with a notice if it was damaged or too new), the
## settings from the profile (saved through SaveService), then GameSession shows the title.

## Tests turn this off to set up the services before booting by hand.
@export var auto_boot: bool = true

@onready var screen_root: ScreenScaler = $ScreenRoot
@onready var test_floor: TestFloorView = $ScreenRoot/GameArea/GameViewport/WorldRoot/TestFloor
@onready var player_tags: PlayerTags = $ScreenRoot/TextLayer/PlayerTags
@onready var shell_ui: ShellUi = $ScreenRoot/ShellUi


func _ready() -> void:
	screen_root.layout_changed.connect(_on_layout_changed)
	_on_layout_changed(screen_root.layout)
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
	if GameSession.sim != null:
		state = GameSession.sim.get_state()
	test_floor.show_state(state)
	player_tags.show_rects(TestFloorView.player_rects(state))


func _on_layout_changed(layout: ScreenScale) -> void:
	player_tags.set_scale_factor(layout.factor)
