class_name PbtResult
extends RefCounted
## Outcome of a property run: whether it held, the seed to reproduce it, and on failure the
## original and shrunk failing inputs (PBT-08).

var label: String = ""
var passed: bool = true
var seed_value: int = 0
var runs_done: int = 0
var rejected_cases: int = 0
var failing_case: int = -1
var original_args: Array = []
var shrunk_args: Array = []
var shrink_steps: int = 0
var message: String = ""


func report() -> String:
	if passed:
		return "PBT %s passed: %d cases, seed=%d" % [label, runs_done, seed_value]
	var lines: PackedStringArray = [
		"PBT %s FAILED: %s" % [label, message],
		"  reproduce with: PBT_SEED=%d" % seed_value,
		"  failing case #%d after %d shrink steps" % [failing_case, shrink_steps],
		"  shrunk input:   %s" % str(shrunk_args),
		"  original input: %s" % str(original_args),
	]
	return "\n".join(lines)
