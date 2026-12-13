extends GdUnitTestSuite
## Player slots: joining (BR-INP-01, BR-INP-02), disconnect and reconnect (Q5).


func test_devices_join_the_lowest_empty_slot() -> void:
	var s := SlotManager.new()
	assert_int(s.try_join(DeviceRef.joypad(3))).is_equal(0)
	assert_int(s.try_join(DeviceRef.keyboard())).is_equal(1)
	assert_int(s.try_join(DeviceRef.joypad(0))).is_equal(2)
	assert_array(s.active_slots()).is_equal([0, 1, 2])


func test_rejoining_device_keeps_its_slot() -> void:
	var s := SlotManager.new()
	s.try_join(DeviceRef.joypad(1))
	var why: Array = []
	assert_int(s.try_join(DeviceRef.joypad(1), why)).is_equal(0)
	assert_array(why).is_equal([SlotManager.JoinResult.ALREADY_JOINED])


func test_only_one_keyboard_player() -> void:
	var s := SlotManager.new()
	s.try_join(DeviceRef.keyboard())
	var why: Array = []
	# The same keyboard again is the same device, so it is "already joined".
	assert_int(s.try_join(DeviceRef.keyboard(), why)).is_equal(0)
	assert_array(why).is_equal([SlotManager.JoinResult.ALREADY_JOINED])
	assert_bool(s.has_keyboard_player()).is_true()


func test_five_devices_fill_four_slots() -> void:
	var s := SlotManager.new()
	for i: int in range(4):
		s.try_join(DeviceRef.joypad(i))
	var why: Array = []
	assert_int(s.try_join(DeviceRef.joypad(9), why)).is_equal(-1)
	assert_array(why).is_equal([SlotManager.JoinResult.FULL])


func test_disconnect_and_reconnect_any_free_device() -> void:
	var s := SlotManager.new()
	s.try_join(DeviceRef.joypad(0))
	s.try_join(DeviceRef.joypad(1))
	assert_int(s.disconnect_joypad(1)).is_equal(1)
	assert_int(s.state(1)).is_equal(SlotManager.State.DISCONNECTED)
	assert_array(s.disconnected_slots()).is_equal([1])
	# A device already in another slot cannot take it.
	assert_int(s.try_reconnect(DeviceRef.joypad(0))).is_equal(-1)
	# A different controller (or the keyboard) can.
	assert_int(s.try_reconnect(DeviceRef.keyboard())).is_equal(1)
	assert_array(s.disconnected_slots()).is_empty()


func test_unknown_disconnect_is_ignored() -> void:
	var s := SlotManager.new()
	s.try_join(DeviceRef.keyboard())
	assert_int(s.disconnect_joypad(5)).is_equal(-1)
	assert_array(s.active_slots()).is_equal([0])
