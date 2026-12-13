extends GdUnitTestSuite
## AppFlow transitions (BR-FLOW-01 to 03).


func test_happy_path() -> void:
	var f := AppFlow.new()
	assert_bool(f.boot_done()).is_true()
	assert_bool(f.open_join()).is_true()
	assert_bool(f.start_play(0)).is_false()
	assert_bool(f.start_play(2)).is_true()
	assert_bool(f.ticks_allowed()).is_true()


func test_only_playing_allows_ticks() -> void:
	var f := AppFlow.new()
	for step: Callable in [f.boot_done, f.open_join]:
		assert_bool(f.ticks_allowed()).is_false()
		step.call()
	assert_bool(f.ticks_allowed()).is_false()
	f.start_play(1)
	f.pause(AppFlow.PauseReason.PLAYER, 0)
	assert_bool(f.ticks_allowed()).is_false()


func test_disconnect_blocks_resume_until_reconnected() -> void:
	var f := AppFlow.new()
	f.boot_done()
	f.open_join()
	f.start_play(2)
	assert_bool(f.pause(AppFlow.PauseReason.DISCONNECT)).is_true()
	assert_bool(f.resume(1)).is_false()
	assert_int(f.state).is_equal(AppFlow.State.PAUSED)
	assert_bool(f.resume(0)).is_true()


func test_disconnect_while_paused_upgrades_the_reason() -> void:
	var f := AppFlow.new()
	f.boot_done()
	f.open_join()
	f.start_play(1)
	f.pause(AppFlow.PauseReason.PLAYER, 0)
	assert_bool(f.pause(AppFlow.PauseReason.DISCONNECT)).is_true()
	assert_int(f.pause_reason).is_equal(AppFlow.PauseReason.DISCONNECT)


func test_invalid_transitions_are_refused() -> void:
	var f := AppFlow.new()
	assert_bool(f.open_join()).is_false()
	assert_bool(f.pause(AppFlow.PauseReason.PLAYER)).is_false()
	assert_bool(f.quit_to_title()).is_false()
	assert_int(f.state).is_equal(AppFlow.State.BOOT)
