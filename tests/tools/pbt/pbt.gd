class_name Pbt
extends RefCounted
## Property-based testing for GDScript (TOOL-02; meets PBT-07, PBT-08, PBT-09).
##
## Pbt.for_all(gens, property) generates arguments, calls the property, and on failure shrinks
## the input to a minimal failing case. The property returns true (holds) or false, or a
## String that is empty when it holds and explains the failure otherwise.
##
## Reproducibility: every run prints its seed. Set PBT_SEED to replay a run exactly, and
## PBT_RUNS to change the number of cases: it overrides every count, the defaults and the
## counts a test passes (PAT-TST-04), so the nightly run can use 1000 everywhere.

const DEFAULT_RUNS: int = 100
## Run count for fight properties (each case plays a whole fight), unless PBT_RUNS is set.
const FIGHT_RUNS: int = 30
const MAX_SHRINK_STEPS: int = 1000
const MAX_REJECT_FACTOR: int = 5


## One replayed shrink candidate.
class Attempt:
	extends RefCounted
	var failed: bool = false
	var choices: PackedInt64Array = PackedInt64Array()
	var args: Array = []
	var verdict: String = ""


static func for_all(
	gens: Array[Gen], property: Callable, runs: int = -1, seed_value: int = -1, label: String = ""
) -> PbtResult:
	var result := PbtResult.new()
	result.label = label if not label.is_empty() else str(property.get_method())
	result.seed_value = seed_value if seed_value >= 0 else default_seed()
	var case_count: int = run_count(runs)
	print("PBT %s seed=%d runs=%d" % [result.label, result.seed_value, case_count])
	var master := SimRng.new(result.seed_value, 7)
	var case_index: int = 0
	while result.runs_done < case_count:
		case_index += 1
		var src: PbtSource = PbtSource.random(master.next_u32())
		var args: Array = _generate(gens, src)
		if src.rejected:
			result.rejected_cases += 1
			if result.rejected_cases > case_count * MAX_REJECT_FACTOR:
				result.passed = false
				result.message = "too many rejected cases (filters too strict)"
				return result
			continue
		result.runs_done += 1
		var verdict: String = _check(property, args)
		if not verdict.is_empty():
			result.passed = false
			result.failing_case = case_index
			result.original_args = args
			_shrink(gens, property, src.choices, args, verdict, result)
			print(result.report())
			return result
	return result


## Seed from PBT_SEED, or a fresh random one.
static func default_seed() -> int:
	var env: String = OS.get_environment("PBT_SEED")
	if env.is_valid_int():
		return absi(env.to_int())
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r.randi()


static func default_runs() -> int:
	return run_count(-1)


## Cases to run: PBT_RUNS if set, else [param runs] if positive, else DEFAULT_RUNS.
static func run_count(runs: int) -> int:
	var env: String = OS.get_environment("PBT_RUNS")
	if env.is_valid_int() and env.to_int() > 0:
		return env.to_int()
	return runs if runs > 0 else DEFAULT_RUNS


static func _generate(gens: Array[Gen], src: PbtSource) -> Array:
	var args: Array = []
	for g: Gen in gens:
		args.append(g.generate(src))
	return args


## Empty string when the property holds; otherwise why it failed.
static func _check(property: Callable, args: Array) -> String:
	var r: Variant = property.callv(args)
	if r is bool:
		return "" if r else "property returned false"
	if r is String:
		return r
	return "property must return bool or String, got %s" % type_string(typeof(r))


## Replays candidate choice lists, keeping any that still fail, until nothing smaller fails.
static func _shrink(
	gens: Array[Gen],
	property: Callable,
	choices: PackedInt64Array,
	args: Array,
	verdict: String,
	result: PbtResult
) -> void:
	var best: PackedInt64Array = choices
	var best_args: Array = args
	var best_verdict: String = verdict
	var steps: int = 0
	var improved: bool = true
	while improved and steps < MAX_SHRINK_STEPS:
		improved = false
		for k: int in [8, 4, 3, 2, 1]:
			var i: int = best.size() - k
			while i >= 0 and steps < MAX_SHRINK_STEPS:
				var cand: PackedInt64Array = best.slice(0, i)
				cand.append_array(best.slice(i + k))
				steps += 1
				var attempt: Attempt = _try(gens, property, cand)
				if attempt.failed:
					best = attempt.choices
					best_args = attempt.args
					best_verdict = attempt.verdict
					improved = true
				i -= 1
		for i: int in range(best.size()):
			if steps >= MAX_SHRINK_STEPS or i >= best.size():
				break
			var v: int = best[i]
			if v == 0:
				continue
			# Binary search for the smallest value at position i that still fails.
			var lo: int = -1
			var hi: int = v
			while hi - lo > 1 and steps < MAX_SHRINK_STEPS:
				var mid: int = 0 if lo < 0 else lo + ((hi - lo) >> 1)
				var cand2: PackedInt64Array = best.duplicate()
				cand2[i] = mid
				steps += 1
				var attempt2: Attempt = _try(gens, property, cand2)
				if attempt2.failed and _not_longer(attempt2.choices, best):
					best = attempt2.choices
					best_args = attempt2.args
					best_verdict = attempt2.verdict
					improved = true
					hi = mid
				else:
					lo = mid
				if i >= best.size():
					break
	result.shrunk_args = best_args
	result.shrink_steps = steps
	result.message = best_verdict


static func _try(gens: Array[Gen], property: Callable, cand: PackedInt64Array) -> Attempt:
	var out := Attempt.new()
	var src: PbtSource = PbtSource.replaying(cand)
	var args: Array = _generate(gens, src)
	if src.overrun or src.rejected:
		return out
	out.verdict = _check(property, args)
	out.failed = not out.verdict.is_empty()
	out.choices = src.choices
	out.args = args
	return out


static func _not_longer(a: PackedInt64Array, b: PackedInt64Array) -> bool:
	return a.size() <= b.size()
