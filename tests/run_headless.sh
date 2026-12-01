#!/usr/bin/env bash
# Run from repository root on Linux. Never reuse a player's data directory.
set -euo pipefail
GODOT_BIN="${GODOT_BIN:-godot}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data"
export XDG_CONFIG_HOME="$scratch/config"
export XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
export GODOT_SILENCE_ROOT_WARNING=1
run() {
  local label="$1"; shift
  local log="$scratch/$label.log"
  echo "::group::$label"
  timeout 180 "$GODOT_BIN" --headless --path . "$@" 2>&1 | tee "$log"
  # Godot can emit parser/runtime errors but exit zero. Check both.
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$log"; then
    echo "Engine errors in $label"
    exit 1
  fi
  echo "::endgroup::"
}
fresh() {
  export XDG_DATA_HOME="$scratch/$1"
  mkdir -p "$XDG_DATA_HOME"
}
"$GODOT_BIN" --version
fresh import
run import --editor --import -- --test-memory
fresh parse
run parse --script res://tests/parse_all.gd -- --test-memory
fresh persistence
run persistence-seed --script res://tests/persistence/persistence_test.gd -- --persistence-test seed
run persistence-check --script res://tests/persistence/persistence_test.gd -- --persistence-test check
run persistence-recovery --script res://tests/persistence/persistence_test.gd -- --persistence-test suite
fresh transactions-memory
run transactions-memory --script res://tests/persistence/transaction_test.gd -- --test-memory
fresh transactions-disk
run transactions-seed --script res://tests/persistence/transaction_test.gd -- --transaction-test seed
run transactions-check --script res://tests/persistence/transaction_test.gd -- --transaction-test check
fresh story
run story-runtime --script res://tests/story/test_story_runtime.gd -- --test-memory
fresh vn
run vn-runtime --script res://gameplay/visual_novel/tests/test_vn_runtime.gd -- --test-memory
fresh topdown
run topdown res://gameplay/top_down/tests/smoke.tscn -- --test-memory
fresh terminal
run terminal res://ui/employee_terminal/tests/terminal_smoke.tscn -- --test-memory
fresh cross-story
run integrated-seed res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test seed
run integrated-check-and-replay res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test check
# No test should ever create the production filename even in disposable directories.
if find "$scratch" -name 'employee_profile.json*' -print | grep -q .; then
  echo "Production profile was touched by tests."
  exit 1
fi
echo "All headless checks completed."
