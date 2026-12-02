#!/usr/bin/env bash
# Run from repository root. Disposable XDG paths protect real player saves.
set -euo pipefail
GODOT_BIN="${GODOT_BIN:-godot}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data"
export XDG_CONFIG_HOME="$scratch/config"
export XDG_CACHE_HOME="$scratch/cache"
export GODOT_SILENCE_ROOT_WARNING=1
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
run() {
  local label="$1"; shift
  timeout 180 "$GODOT_BIN" --headless --path . "$@" 2>&1 | tee "$scratch/$label.log"
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$scratch/$label.log"; then
    exit 1
  fi
}
run import --editor --import -- --test-memory
run memory --script res://tests/onboarding/onboarding_test.gd -- --test-memory
run seed --script res://tests/onboarding/onboarding_test.gd -- --test-memory seed
run check --script res://tests/onboarding/onboarding_test.gd -- --test-memory check
if find "$scratch" -name 'employee_profile.json*' -print | grep -q .; then
  echo "Production profile touched"
  exit 1
fi
echo "Onboarding isolated suites passed."
