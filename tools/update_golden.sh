#!/usr/bin/env bash
# Rewrites tests/golden/u1_boxes.replay.json and u2_combat.replay.json. Only run this when a simulation change is meant
# to change results, and say why in the commit message. Needs GODOT_BIN.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_BIN:?Set GODOT_BIN to the Godot 4.8 binary}"
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path . -s res://tools/make_golden.gd
