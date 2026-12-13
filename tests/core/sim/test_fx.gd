extends GdUnitTestSuite
## Example tests for fixed-point maths (U1-NFR-DET-01).


func test_one_pixel_is_256_units() -> void:
	assert_int(Fx.ONE).is_equal(256)
	assert_int(Fx.from_px(3)).is_equal(768)


func test_to_px_floors_negative_values() -> void:
	assert_int(Fx.to_px_floor(255)).is_equal(0)
	assert_int(Fx.to_px_floor(-1)).is_equal(-1)
	assert_int(Fx.to_px_floor(-256)).is_equal(-1)
	assert_int(Fx.to_px_floor(-257)).is_equal(-2)


func test_floor_div_rounds_towards_negative_infinity() -> void:
	assert_int(Fx.floor_div(7, 2)).is_equal(3)
	assert_int(Fx.floor_div(-7, 2)).is_equal(-4)
	assert_int(Fx.floor_div(7, -2)).is_equal(-4)
	assert_int(Fx.floor_div(-7, -2)).is_equal(3)
	assert_int(Fx.floor_div(-8, 2)).is_equal(-4)


func test_floor_mod_has_sign_of_divisor() -> void:
	assert_int(Fx.floor_mod(-7, 2)).is_equal(1)
	assert_int(Fx.floor_mod(7, -2)).is_equal(-1)


func test_mul_and_div() -> void:
	assert_int(Fx.mul(Fx.from_px(3), Fx.ONE / 2)).is_equal(384)
	assert_int(Fx.div(Fx.from_px(3), Fx.from_px(2))).is_equal(384)
	assert_int(Fx.div(Fx.from_px(-3), Fx.from_px(2))).is_equal(-384)
