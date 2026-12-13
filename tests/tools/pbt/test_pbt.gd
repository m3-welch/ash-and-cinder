extends GdUnitTestSuite
## Self-tests for PbtLib: shrinking finds known minimal cases, seeds reproduce runs.


func test_passing_property_runs_every_case() -> void:
	var r: PbtResult = Pbt.for_all(
		[Gen.int_range(0, 9)], func(v: int) -> bool: return v >= 0 and v <= 9, 50, 1, "range"
	)
	assert_bool(r.passed).is_true()
	assert_int(r.runs_done).is_equal(Pbt.run_count(50))


func test_failing_int_shrinks_to_the_boundary() -> void:
	var r: PbtResult = Pbt.for_all(
		[Gen.int_range(0, 1000)],
		func(v: int) -> bool: return v < 500,
		200,
		3,
		"expected failure: lt500"
	)
	assert_bool(r.passed).is_false()
	assert_int(r.shrunk_args[0]).is_equal(500)


func test_failing_array_shrinks_to_one_minimal_element() -> void:
	var sum_below_ten: Callable = func(xs: Array) -> bool:
		var s: int = 0
		for x: int in xs:
			s += x
		return s < 10
	var r: PbtResult = Pbt.for_all(
		[Gen.array_of(Gen.int_range(0, 20), 0, 30)], sum_below_ten, 200, 5, "expected failure: sum"
	)
	assert_bool(r.passed).is_false()
	assert_array(r.shrunk_args[0]).is_equal([10])


func test_negative_ranges_shrink_towards_zero() -> void:
	var r: PbtResult = Pbt.for_all(
		[Gen.int_range(-1000, 1000)],
		func(v: int) -> bool: return v > -300,
		200,
		9,
		"expected failure: neg"
	)
	assert_bool(r.passed).is_false()
	assert_int(r.shrunk_args[0]).is_equal(-300)


func test_same_seed_gives_same_cases() -> void:
	var seen_a: Array = []
	var seen_b: Array = []
	var gens: Array[Gen] = [Gen.array_of(Gen.int_range(-50, 50), 0, 5)]
	Pbt.for_all(
		gens,
		func(xs: Array) -> bool:
			seen_a.append(xs)
			return true,
		20,
		77,
		"seed_a"
	)
	Pbt.for_all(
		gens,
		func(xs: Array) -> bool:
			seen_b.append(xs)
			return true,
		20,
		77,
		"seed_b"
	)
	assert_array(seen_a).is_equal(seen_b)


func test_report_names_the_seed_and_both_inputs() -> void:
	var r: PbtResult = Pbt.for_all(
		[Gen.int_range(0, 100)],
		func(v: int) -> bool: return v < 50,
		100,
		11,
		"expected failure: report"
	)
	var text: String = r.report()
	assert_str(text).contains("PBT_SEED=11")
	assert_str(text).contains("shrunk input")
	assert_str(text).contains("original input")


func test_string_verdicts_are_failure_messages() -> void:
	var r: PbtResult = Pbt.for_all(
		[Gen.boolean()],
		func(b: bool) -> String: return "always fails" if b or not b else "",
		10,
		1,
		"expected failure: msg"
	)
	assert_str(r.message).is_equal("always fails")


func test_filter_rejects_and_one_of_shrinks_to_first() -> void:
	var even: Gen = Gen.int_range(0, 100).filter(func(v: int) -> bool: return v % 2 == 0)
	var r: PbtResult = Pbt.for_all(
		[even, Gen.one_of(["a", "b", "c"])],
		func(v: int, _s: String) -> bool: return v % 2 == 0 and v < 0,
		50,
		2,
		"expected failure: filter"
	)
	assert_bool(r.passed).is_false()
	assert_array(r.shrunk_args).is_equal([0, "a"])


func test_pbt_runs_overrides_every_count() -> void:
	var saved: String = OS.get_environment("PBT_RUNS")
	OS.set_environment("PBT_RUNS", "")
	assert_int(Pbt.run_count(-1)).is_equal(Pbt.DEFAULT_RUNS)
	assert_int(Pbt.run_count(Pbt.FIGHT_RUNS)).is_equal(30)
	OS.set_environment("PBT_RUNS", "1000")
	assert_int(Pbt.run_count(-1)).is_equal(1000)
	assert_int(Pbt.run_count(Pbt.FIGHT_RUNS)).is_equal(1000)
	assert_int(Pbt.run_count(7)).is_equal(1000)
	OS.set_environment("PBT_RUNS", saved)
