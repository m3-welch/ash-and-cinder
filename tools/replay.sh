#!/usr/bin/env bash
# Replays a bug report headless and prints the hash every 60 ticks.
# Usage: tools/replay.sh <bug report folder or replay.json>. Needs GODOT_BIN.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_BIN:?Set GODOT_BIN to the Godot 4.8 binary}"
target="$(realpath "$1")"
"$GODOT_BIN" --headless --path . -s res://tools/replay_cli.gd -- "$target"
