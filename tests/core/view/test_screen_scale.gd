extends PbtTestSuite
## Whole-number scaling (BR-VID-01, BR-VID-02): P10 and known screens.


## P10: scale is at least 1, the area fits a window at least 384x216, scale+1 would not fit,
## and the area is centred.
func test_p10_scaling_property() -> void:
	assert_property(
		[WindowGen.size()],
		func(window: Vector2i) -> String:
			var s: ScreenScale = ScreenScale.for_window(window)
			var native: Vector2i = ScreenScale.NATIVE
			if s.factor < 1:
				return "factor %d below 1" % s.factor
			if s.area.size != native * s.factor:
				return "area %s is not native x %d" % [s.area.size, s.factor]
			if window.x >= native.x and window.y >= native.y:
				if s.area.position.x < 0 or s.area.position.y < 0:
					return "area starts outside the window"
				if s.area.end.x > window.x or s.area.end.y > window.y:
					return "area ends outside the window"
				var bigger: Vector2i = native * (s.factor + 1)
				if bigger.x <= window.x and bigger.y <= window.y:
					return "factor %d is not the largest that fits" % s.factor
			elif s.factor != 1:
				return "small window must use factor 1"
			var left: int = s.area.position.x
			var right: int = window.x - s.area.end.x
			var top: int = s.area.position.y
			var bottom: int = window.y - s.area.end.y
			if absi(left - right) > 1 or absi(top - bottom) > 1:
				return "not centred: %d/%d %d/%d" % [left, right, top, bottom]
			return "",
		"P10 scaling"
	)


func test_known_screens() -> void:
	var cases: Array = [
		[Vector2i(1280, 800), 3, Rect2i(64, 76, 1152, 648)],
		[Vector2i(1920, 1080), 5, Rect2i(0, 0, 1920, 1080)],
		[Vector2i(2560, 1440), 6, Rect2i(128, 72, 2304, 1296)],
		[Vector2i(3840, 2160), 10, Rect2i(0, 0, 3840, 2160)],
		[Vector2i(384, 216), 1, Rect2i(0, 0, 384, 216)],
	]
	for c: Array in cases:
		var window: Vector2i = c[0]
		var factor: int = c[1]
		var area: Rect2i = c[2]
		var s: ScreenScale = ScreenScale.for_window(window)
		assert_int(s.factor).override_failure_message(str(window)).is_equal(factor)
		(
			assert_bool(s.area == area)
			. override_failure_message("%s gave %s" % [window, s.area])
			. is_true()
		)
