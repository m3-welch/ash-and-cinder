#!/usr/bin/env bash
# Runs the gdUnit4 suite headless. Usage: tools/run_tests.sh [test path ...]
# Needs GODOT_BIN. Honours PBT_SEED and PBT_RUNS. Writes reports/ (JUnit XML and HTML).
set -uo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_BIN:?Set GODOT_BIN to the Godot 4.8 binary}"
paths=("$@")
if [ ${#paths[@]} -eq 0 ]; then paths=(res://tests); fi
args=()
for p in "${paths[@]}"; do args+=(-a "$p"); done
log="$(mktemp)"
# Refresh the import cache and the global class list (new class_name scripts).
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path . -s \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -c -rc 3 "${args[@]}" 2>&1 \
  | sed -u 's/\x1b\[[0-9;]*m//g' | tee "$log" | grep -E "FAILED|ERROR|WARNING|Overall Summary|PBT |Exit code|SCRIPT"
status=${PIPESTATUS[0]}
"$GODOT_BIN" --headless --path . --quiet -s res://addons/gdUnit4/bin/GdUnitCopyLog.gd >/dev/null 2>&1 || true
# Any engine error or warning in the log fails the run (U1-NFR-REL-04), even if tests passed.
if grep -E "^(ERROR|WARNING|SCRIPT ERROR|USER ERROR|USER WARNING):" "$log" >/dev/null; then
  echo "run_tests: engine errors or warnings found in the log"
  status=1
fi
rm -f "$log"
exit "$status"
