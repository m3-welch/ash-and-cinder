#!/usr/bin/env bash
# Runs the CI steps locally (and in CI). Usage:
#   tools/ci_local.sh [checks] [test] [stress] [export] [fetch-godot] [fetch-templates]
# With no arguments: checks and test. test and export need GODOT_BIN (fetch-godot sets it up in
# .ci/godot, ignored by git). Honours PBT_SEED and PBT_RUNS.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(cat tools/godot-version.txt)"
release_url="https://github.com/godotengine/godot/releases/download/${version}"
steps=("$@")
if [ ${#steps[@]} -eq 0 ]; then steps=(checks test); fi

run_checks() {
  echo "== format and lint"
  gdformat --check $(git ls-files '*.gd' | grep -v '^addons/')
  gdlint $(git ls-files '*.gd' | grep -v '^addons/')
  echo "== repository checks"
  python3 tools/check_sim_purity.py
  python3 tools/check_player_text.py
  python3 tools/check_binary_resources.py
  python3 tools/check_warning_settings.py
  python3 tools/check_asset_manifest.py
  python3 -m unittest discover -s tools/tests
}

run_tests() {
  : "${GODOT_BIN:?Set GODOT_BIN to the Godot ${version} binary (or run fetch-godot)}"
  echo "== script compile check"
  "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
  "$GODOT_BIN" --headless --path . res://tools/check_scripts.tscn
  echo "== tests"
  tools/run_tests.sh
}

run_stress() {
  : "${GODOT_BIN:?Set GODOT_BIN to the Godot ${version} binary (or run fetch-godot)}"
  echo "== headless stress run (5 minutes, u2_stress)"
  tools/stress_run.sh
}

run_export() {
  : "${GODOT_BIN:?Set GODOT_BIN to the Godot ${version} binary (or run fetch-godot)}"
  git rev-parse HEAD > build_commit.txt
  rm -rf export/linux-playtest
  mkdir -p export/linux-playtest
  "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
  log="$(mktemp)"
  "$GODOT_BIN" --headless --path . --export-release "Linux Playtest" \
    export/linux-playtest/ash-and-cinder.x86_64 2>&1 | tee "$log"
  rm -f build_commit.txt
  if grep -E "^(ERROR|SCRIPT ERROR):" "$log" >/dev/null || [ ! -f export/linux-playtest/ash-and-cinder.x86_64 ]; then
    echo "export failed"
    exit 1
  fi
  python3 tools/check_export_size.py export/linux-playtest
}

fetch_godot() {
  mkdir -p .ci/godot
  if [ ! -x ".ci/godot/Godot_v${version}_linux.x86_64" ]; then
    curl -fsSL -o .ci/godot/godot.zip "${release_url}/Godot_v${version}_linux.x86_64.zip"
    unzip -o -q .ci/godot/godot.zip -d .ci/godot
    rm .ci/godot/godot.zip
  fi
  "./.ci/godot/Godot_v${version}_linux.x86_64" --headless --version
}

fetch_templates() {
  local dest="${HOME}/.local/share/godot/export_templates/${version/-/.}"
  if [ ! -f "${dest}/linux_release.x86_64" ]; then
    mkdir -p "$dest"
    tmp="$(mktemp -d)"
    curl -fsSL -o "${tmp}/templates.tpz" "${release_url}/Godot_v${version}_export_templates.tpz"
    unzip -q "${tmp}/templates.tpz" -d "$tmp"
    cp -r "${tmp}/templates/." "$dest/"
    rm -rf "$tmp"
  fi
  ls "$dest" | head -3
}

for step in "${steps[@]}"; do
  case "$step" in
    checks) run_checks ;;
    test) run_tests ;;
    stress) run_stress ;;
    export) run_export ;;
    fetch-godot) fetch_godot ;;
    fetch-templates) fetch_templates ;;
    *) echo "unknown step: $step"; exit 2 ;;
  esac
done
