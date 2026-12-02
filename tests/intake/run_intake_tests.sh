#!/usr/bin/env bash
set -euo pipefail
GODOT_BIN="${GODOT_BIN:-godot}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
export GODOT_SILENCE_ROOT_WARNING=1
run() {
  local label="$1"; shift
  timeout 180 "$GODOT_BIN" --headless --path . "$@" 2>&1 | tee "$scratch/$label.log"
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:|ObjectDB instances were leaked at exit' "$scratch/$label.log"; then exit 1; fi
}
run import --editor --import -- --test-memory
run intake --script res://tests/intake/intake_test.gd -- --test-memory
if find "$scratch" -name 'gh0st_st0ries_save.json' -print -quit | grep -q .; then exit 1; fi
