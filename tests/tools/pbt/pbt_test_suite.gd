class_name PbtTestSuite
extends GdUnitTestSuite
## Base for test suites with property tests: runs a property and reports the seed and the
## shrunk failing input through gdUnit4 (PBT-08).


func assert_property(
	gens: Array[Gen], property: Callable, label: String, runs: int = -1, seed_value: int = -1
) -> PbtResult:
	var r: PbtResult = Pbt.for_all(gens, property, runs, seed_value, label)
	assert_bool(r.passed).override_failure_message(r.report()).is_true()
	return r
