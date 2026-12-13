#!/usr/bin/env bash
# Headless stress run (U2-NFR-REL-03). Usage: tools/stress_run.sh [ticks]  (default 18000)
# Needs GODOT_BIN. Fails on any engine error or warning in the log.
set -uo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_BIN:?Set GODOT_BIN to the Godot 4.8 binary}"
log="$(mktemp)"
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path . -s res://tools/stress_run.gd -- "${1:-18000}" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if grep -E "^(ERROR|WARNING|SCRIPT ERROR|USER ERROR|USER WARNING):" "$log" >/dev/null; then
  echo "stress_run: engine errors or warnings found in the log"
  status=1
fi
if ! grep -q "^stress_run: .* ticks, " "$log"; then
  echo "stress_run: the run did not finish"
  status=1
fi
rm -f "$log"
exit "$status"
