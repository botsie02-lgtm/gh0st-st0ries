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
  if grep -E 'SCRIPT ERROR:|Parse Error:|^ERROR:|ObjectDB instances were leaked at exit' "$log"; then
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
fresh company-memory
run company-memory --script res://tests/companies/company_test.gd -- --test-memory
fresh company-disk
run company-seed --script res://tests/companies/company_test.gd -- --test-memory --company-test seed
run company-check --script res://tests/companies/company_test.gd -- --test-memory --company-test check
fresh economy-memory
run economy-memory --script res://tests/economy/test_economy.gd -- --test-memory
fresh economy-disk
run economy-seed --script res://tests/economy/test_economy.gd -- --test-memory seed
run economy-check --script res://tests/economy/test_economy.gd -- --test-memory check
fresh stage-b-memory
run stage-b-access --script res://tests/integration/stage_b_test.gd -- --test-memory
fresh stage-b-disk
run stage-b-seed --script res://tests/integration/stage_b_test.gd -- --test-memory seed
run stage-b-check --script res://tests/integration/stage_b_test.gd -- --test-memory check
fresh housing-memory
run housing-memory --script res://tests/housing/housing_test.gd -- --test-memory
fresh housing-disk
run housing-seed --script res://tests/housing/housing_test.gd -- --test-memory seed
run housing-check --script res://tests/housing/housing_test.gd -- --test-memory check
fresh browser-memory
run browser-memory --script res://tests/browser/test_browser.gd -- --test-memory
fresh browser-disk
run browser-seed --script res://tests/browser/test_browser.gd -- --test-memory seed
run browser-check --script res://tests/browser/test_browser.gd -- --test-memory check
fresh stage-c-disk
run stage-c-seed --script res://tests/integration/stage_c_test.gd -- --test-memory seed
run stage-c-check --script res://tests/integration/stage_c_test.gd -- --test-memory check
fresh stage-c-scenes
run stage-c-scenes --script res://tests/integration/stage_c_test.gd -- --test-memory scenes
fresh balance-limit
run balance-limit-seed --script res://tests/persistence/balance_limit_test.gd -- --test-memory seed
run balance-limit-check --script res://tests/persistence/balance_limit_test.gd -- --test-memory check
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
fresh wave02-final
run wave02-final-seed res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test seed --wave02-final
run wave02-final-check res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test check --wave02-final
fresh onboarding-memory
run onboarding-memory --script res://tests/onboarding/onboarding_test.gd -- --test-memory
fresh onboarding-disk
run onboarding-seed --script res://tests/onboarding/onboarding_test.gd -- --test-memory seed
run onboarding-check --script res://tests/onboarding/onboarding_test.gd -- --test-memory check
fresh pixel-assets
run pixel-assets --script res://tests/assets/test_pixel_assets.gd -- --test-memory
fresh audio
run audio --verbose --script res://tests/audio/audio_test.gd -- --test-memory
fresh opening-contract
run opening-contract --script res://tests/integration/opening_contract_test.gd -- --test-memory
python3 tests/narrative/validate_opening.py
fresh route-zero
run route-zero --verbose --script res://tests/route_zero/route_zero_test.gd -- --test-memory
fresh office
run office --verbose --script res://tests/office/office_test.gd -- --test-memory
fresh intake
run intake --verbose --script res://tests/intake/intake_test.gd -- --test-memory
fresh wave03-stage-b
run wave03-stage-b-seed --script res://tests/integration/wave03_stage_b_test.gd -- --test-memory seed
run wave03-stage-b-resume --script res://tests/integration/wave03_stage_b_test.gd -- --test-memory resume
run wave03-stage-b-check --script res://tests/integration/wave03_stage_b_test.gd -- --test-memory check
fresh wave03-stage-b-alternative
run wave03-stage-b-alternative --script res://tests/integration/wave03_stage_b_test.gd -- --test-memory alternative
fresh wave03-final
run wave03-final-seed --verbose --script res://tests/integration/wave03_final_test.gd -- --test-memory seed
run wave03-final-resume --verbose --script res://tests/integration/wave03_final_test.gd -- --test-memory resume
run wave03-final-check --verbose --script res://tests/integration/wave03_final_test.gd -- --test-memory check
fresh wave03-final-alternative
run wave03-final-alternative --verbose --script res://tests/integration/wave03_final_test.gd -- --test-memory alternative
fresh wave03-final-legacy
run wave03-final-legacy --verbose --script res://tests/integration/wave03_final_test.gd -- --test-memory legacy
# No test should ever create the production filename even in disposable directories.
if find "$scratch" -name 'employee_profile.json*' -print | grep -q .; then
  echo "Production profile was touched by tests."
  exit 1
fi
echo "All headless checks completed."
