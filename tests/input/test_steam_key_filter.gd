extends GdUnitTestSuite
## SteamKeyFilter: keys that Steam's Desktop Mode layout sends with Deck buttons are dropped
## when the pad button follows; real key presses are released after the hold.


func _key(code: Key) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.pressed = true
	return k


func test_key_followed_by_its_deck_button_is_dropped() -> void:
	var f := SteamKeyFilter.new()
	# Measured on the Deck: Enter at 11776 ms, pad A at 11792 ms.
	f.hold(KEY_ENTER, 11776, _key(KEY_ENTER))
	assert_bool(f.on_pad(JOY_BUTTON_A, 11792)).is_true()
	assert_int(f.held_count()).is_equal(0)
	assert_array(f.due(20000)).is_empty()


func test_escape_is_dropped_by_b_not_by_a() -> void:
	var f := SteamKeyFilter.new()
	f.hold(KEY_ESCAPE, 1000, _key(KEY_ESCAPE))
	assert_bool(f.on_pad(JOY_BUTTON_A, 1010)).is_false()
	assert_bool(f.on_pad(JOY_BUTTON_B, 1016)).is_true()


func test_real_key_is_released_after_the_hold() -> void:
	var f := SteamKeyFilter.new()
	var enter := _key(KEY_ENTER)
	f.hold(KEY_ENTER, 1000, enter)
	assert_array(f.due(1000 + SteamKeyFilter.HOLD_MS - 1)).is_empty()
	var out: Array[InputEvent] = f.due(1000 + SteamKeyFilter.HOLD_MS)
	assert_int(out.size()).is_equal(1)
	assert_object(out[0]).is_same(enter)
	assert_int(f.held_count()).is_equal(0)


func test_late_pad_press_does_not_drop_a_real_key() -> void:
	var f := SteamKeyFilter.new()
	f.hold(KEY_SPACE, 1000, _key(KEY_SPACE))
	assert_bool(f.on_pad(JOY_BUTTON_Y, 1000 + SteamKeyFilter.HOLD_MS + 1)).is_false()
	assert_int(f.due(5000).size()).is_equal(1)


func test_only_steam_mapped_keys_are_held() -> void:
	assert_bool(SteamKeyFilter.holds(KEY_ENTER)).is_true()
	assert_bool(SteamKeyFilter.holds(KEY_ESCAPE)).is_true()
	assert_bool(SteamKeyFilter.holds(KEY_SPACE)).is_true()
	assert_bool(SteamKeyFilter.holds(KEY_W)).is_false()
	assert_bool(SteamKeyFilter.holds(KEY_BACKSPACE)).is_false()


func test_steam_deck_is_recognised_by_name() -> void:
	assert_bool(SteamKeyFilter.is_steam_deck("Steam Deck Controller")).is_true()
	assert_bool(SteamKeyFilter.is_steam_deck("Xbox Wireless Controller")).is_false()
