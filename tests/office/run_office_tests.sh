#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
export GODOT_SILENCE_ROOT_WARNING=1
run() {
  local name="$1"; shift
  timeout 180 "${GODOT_BIN:-godot}" --headless --path . "$@" -- --test-memory 2>&1 | tee "$scratch/$name.log"
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:|ObjectDB instances were leaked at exit' "$scratch/$name.log"; then exit 1; fi
}
run import --editor --import
run office --verbose --script res://tests/office/office_test.gd -- --test-memory
if find "$scratch" -name 'employee_profile.json*' -print | grep -q .; then exit 1; fi
