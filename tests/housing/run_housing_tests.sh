#!/usr/bin/env bash
set -euo pipefail
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
export GODOT_SILENCE_ROOT_WARNING=1
run() {
  local log="$scratch/$1.log"; shift
  timeout 180 "${GODOT_BIN:-godot}" --headless --path . "$@" 2>&1 | tee "$log"
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$log"; then exit 1; fi
}
run import --editor --import -- --test-memory
run memory --script res://tests/housing/housing_test.gd -- --test-memory
run seed --script res://tests/housing/housing_test.gd -- --test-memory seed
run check --script res://tests/housing/housing_test.gd -- --test-memory check
if find "$scratch" -name 'employee_profile.json*' -print | grep -q .; then exit 1; fi
