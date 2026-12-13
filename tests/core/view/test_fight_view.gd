extends GdUnitTestSuite
## The fight's view layers (BR-FX-01 to 06, U2-NFR-DET-03, DET-04, PRF-04).

const L: int = InputFrame.BTN_LIGHT
const STRESS: StageData = preload("res://data/stages/u2_stress.tres")


## A hit event at (x, z) px, as the resolver makes it.
static func _hit(tick: int, heavy: bool = false, launch: bool = false) -> TickResult:
	var r := TickResult.new()
	r.tick = tick
	var pos: Dictionary = {"x": Fx.from_px(120), "z": Fx.from_px(160), "y": Fx.from_px(22)}
	r.add(CombatEvents.HIT_LANDED, {"pos": pos, "heavy": heavy, "launch": launch})
	return r


static func _event(tick: int, type: StringName) -> TickResult:
	var r := TickResult.new()
	r.tick = tick
	var pos: Dictionary = {"x": Fx.from_px(120), "z": Fx.from_px(160), "y": Fx.from_px(22)}
	r.add(type, {"pos": pos})
	return r


func _fx_view() -> FxView:
	var fx: FxView = auto_free(FxView.new())
	fx.floor_layer = auto_free(FloorLayer.new())
	fx.flash_layer = auto_free(FlashLayer.new())
	return fx


func test_blood_follows_the_setting() -> void:
	var full: FxView = _fx_view()
	full.on_events(_hit(1), 100, 100, FxView.Blood.FULL)
	assert_int(full.active_drops()).is_equal(FxView.FULL_DROPS)
	assert_int(full.floor_layer.active_marks()).is_equal(1)
	var reduced: FxView = _fx_view()
	reduced.on_events(_hit(1), 100, 100, FxView.Blood.REDUCED)
	assert_int(reduced.active_drops()).is_equal(FxView.REDUCED_DROPS)
	assert_int(reduced.floor_layer.active_marks()).is_equal(0)
	var off: FxView = _fx_view()
	off.on_events(_hit(1), 100, 100, FxView.Blood.OFF)
	assert_int(off.active_drops()).is_equal(0)
	assert_int(off.floor_layer.active_marks()).is_equal(0)
	# Every hit still shows a spark (BR-FX-04).
	assert_int(off.active_sparks()).is_equal(1)


func test_blood_setting_names_map_to_levels() -> void:
	assert_int(FxView.blood_from_setting("FULL")).is_equal(FxView.Blood.FULL)
	assert_int(FxView.blood_from_setting("REDUCED")).is_equal(FxView.Blood.REDUCED)
	assert_int(FxView.blood_from_setting("OFF")).is_equal(FxView.Blood.OFF)


func test_floor_marks_fade_over_four_seconds() -> void:
	var fx: FxView = _fx_view()
	fx.on_events(_hit(1), 100, 100, FxView.Blood.FULL)
	for i: int in range(FloorLayer.MARK_FRAMES - 1):
		fx.floor_layer.show_state(null)
	assert_int(fx.floor_layer.active_marks()).is_equal(1)
	fx.floor_layer.show_state(null)
	assert_int(fx.floor_layer.active_marks()).is_equal(0)


func test_records_are_reused_when_full() -> void:
	var fx: FxView = _fx_view()
	for t: int in range(40):
		fx.on_events(_hit(t), 100, 100, FxView.Blood.FULL)
	assert_int(fx.active_sparks()).is_equal(FxView.SPARKS)
	assert_int(fx.active_drops()).is_equal(FxView.DROPS)
	assert_int(fx.floor_layer.active_marks()).is_equal(FloorLayer.MARKS)


func test_shake_is_scaled_whole_pixels_and_off_at_zero() -> void:
	assert_int(FxView.scaled_shake(2, 100)).is_equal(2)
	assert_int(FxView.scaled_shake(2, 50)).is_equal(1)
	assert_int(FxView.scaled_shake(2, 49)).is_equal(0)
	assert_int(FxView.scaled_shake(4, 75)).is_equal(3)
	var fx: FxView = _fx_view()
	fx.on_events(_hit(1, true), 100, 100, FxView.Blood.OFF)
	fx.advance()
	assert_int(absi(fx.shake_offset().x)).is_equal(2)
	var still: FxView = _fx_view()
	still.on_events(_hit(1, true), 0, 100, FxView.Blood.OFF)
	assert_object(still.shake_offset()).is_equal(Vector2i.ZERO)
	var light: FxView = _fx_view()
	light.on_events(_hit(1), 100, 100, FxView.Blood.OFF)
	assert_object(light.shake_offset()).is_equal(Vector2i.ZERO)


func test_super_shakes_and_flashes_scaled_by_the_settings() -> void:
	var fx: FxView = _fx_view()
	fx.on_events(_event(1, CombatEvents.SUPER_STARTED), 50, 50, FxView.Blood.FULL)
	assert_int(absi(fx.shake_offset().x)).is_equal(2)
	assert_int(fx.flash_layer.opacity_pct).is_equal(15)
	assert_int(fx.flash_layer.frames_left).is_equal(4)
	var off: FxView = _fx_view()
	off.on_events(_event(1, CombatEvents.SUPER_STARTED), 0, 0, FxView.Blood.FULL)
	assert_int(off.flash_layer.frames_left).is_equal(0)
	assert_object(off.shake_offset()).is_equal(Vector2i.ZERO)


func test_parry_flashes_briefly() -> void:
	var fx: FxView = _fx_view()
	fx.on_events(_event(1, CombatEvents.HIT_PARRIED), 100, 100, FxView.Blood.FULL)
	assert_int(fx.flash_layer.opacity_pct).is_equal(20)
	fx.flash_layer.advance()
	fx.flash_layer.advance()
	assert_int(fx.flash_layer.frames_left).is_equal(0)


func test_same_events_give_the_same_effects() -> void:
	var a: FxView = _fx_view()
	var b: FxView = _fx_view()
	a.log_spawns = true
	b.log_spawns = true
	for t: int in range(10):
		a.on_events(_hit(t, t % 3 == 0), 100, 100, FxView.Blood.FULL)
		b.on_events(_hit(t, t % 3 == 0), 100, 100, FxView.Blood.FULL)
		a.advance()
		b.advance()
	assert_array(Array(a.spawn_log)).is_equal(Array(b.spawn_log))
	assert_array(a.drop_pos).is_equal(b.drop_pos)


func test_same_replay_gives_the_same_effect_spawns() -> void:
	var runs: Array[PackedStringArray] = []
	for n: int in range(2):
		var fx := CombatFixture.make(1, 1)
		CombatFixture.place(fx.p(0), 100, 160)
		CombatFixture.place(fx.d(0), 124, 160, -1)
		var view: FxView = _fx_view()
		view.log_spawns = true
		for i: int in range(60):
			if i % 20 == 0:
				fx.hold(0, L)
			else:
				fx.hold(0, 0)
			view.on_events(fx.tick(), 100, 100, FxView.Blood.FULL)
			view.advance()
		runs.append(view.spawn_log)
	assert_int(runs[0].size()).is_greater(0)
	assert_array(Array(runs[0])).is_equal(Array(runs[1]))


func test_state_hash_is_the_same_with_effects_at_zero_and_full() -> void:
	var hashes: Array[int] = []
	for pct: int in [0, 100]:
		var fx := CombatFixture.make(2, 2, StageData.DummyMode.ATTACK)
		var view: FxView = _fx_view()
		var blood: FxView.Blood = FxView.Blood.OFF if pct == 0 else FxView.Blood.FULL
		for i: int in range(300):
			fx.hold(0, L if i % 9 == 0 else 0, 1, 0)
			fx.hold(1, InputFrame.BTN_HEAVY if i % 31 == 0 else 0, -1, 0)
			view.on_events(fx.tick(), pct, pct, blood)
			view.advance()
		hashes.append(fx.sim.state_hash())
	assert_int(hashes[0]).is_equal(hashes[1])


func test_body_lies_flat_when_knocked_down() -> void:
	var f := Fighter.new()
	f.hurt_w = Fx.from_px(20)
	f.hurt_h = Fx.from_px(44)
	f.x = Fx.from_px(100)
	f.z = Fx.from_px(160)
	var standing: Rect2i = FighterLayer.body_rect(f)
	assert_object(standing).is_equal(Rect2i(90, 116, 20, 44))
	f.state = FighterState.KNOCKDOWN
	var lying: Rect2i = FighterLayer.body_rect(f)
	assert_int(lying.size.x).is_greater(lying.size.y)


func test_camera_offset_is_whole_pixels() -> void:
	assert_int(CameraView.left_edge_px(Fx.from_px(192))).is_equal(0)
	assert_int(CameraView.left_edge_px(Fx.from_px(300) + 77)).is_equal(108)


func test_node_count_is_unchanged_over_600_stress_ticks() -> void:
	var camera: CameraView = auto_free(CameraView.new())
	for pair: Array in [
		["FloorLayer", FloorLayer],
		["ShadowLayer", ShadowLayer],
		["FighterLayer", FighterLayer],
		["FxLayer", FxView],
		["HitboxOverlay", HitboxOverlay]
	]:
		var script: GDScript = pair[1]
		var node: Node2D = script.new()
		node.name = pair[0]
		camera.add_child(node)
	var flash: FlashLayer = auto_free(FlashLayer.new())
	add_child(camera)
	add_child(flash)
	camera.fx_view.floor_layer = camera.floor_layer
	camera.fx_view.flash_layer = flash
	camera.hitbox_overlay.visible = true
	var sim := GameSimulation.new(CombatFixture.SIM_CONFIG, STRESS, GameDefs.new(), 9)
	var nodes_at_start: int = _count_nodes(camera)
	for t: int in range(600):
		var inputs: Dictionary = {}
		for slot: int in range(4):
			var b: int = InputFrame.BTN_LIGHT if (t + slot * 5) % 12 == 0 else 0
			inputs[slot] = InputFrame.make(((t >> 5) + slot) % 3 - 1, 0, b, b, 0)
		camera.fx_view.on_events(sim.tick(inputs), 100, 100, FxView.Blood.FULL)
		camera.fx_view.advance()
		flash.advance()
		camera.show_state(sim.get_state(), sim.get_moves())
	assert_int(_count_nodes(camera)).is_equal(nodes_at_start)
	assert_int(camera.fx_view.active_sparks()).is_greater(0)


static func _count_nodes(n: Node) -> int:
	var total: int = 1
	for c: Node in n.get_children():
		total += _count_nodes(c)
	return total
