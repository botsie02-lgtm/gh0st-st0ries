# Wave 01 testing guide

## Engine and execution

CI uses the official Godot 4.7-stable Linux x86_64 release, with the release asset SHA-256 checked before extraction. Use the same engine locally. Run from the repository root on Linux (Bash, timeout, find, sort, grep):

```sh
GODOT_BIN=/path/to/godot bash tests/run_headless.sh
```

The harness runs import, loads and compiles every GDScript in an initialized project context (standalone --check-only cannot resolve autoload identifiers), then executes persistence seed/check/recovery, Story runtime, VN runtime, top-down, terminal, and two-process integrated progression. It fails on nonzero exits, timeout, or engine errors in output. Each suite gets a fresh temporary XDG_DATA_HOME; the persistence and integration phases share only their own fixture directory across process restarts. The harness removes the temporary directories on exit.

## Save isolation

Detached GameState objects are memory-only. The real autoload selects a profile at startup: --test-memory for memory-only, --persistence-test for user://persistence_test_profile.json, --integration-test for user://integration_wave01_profile.json. Explicit repository test entrypoints also default to memory-only if no disk test switch is supplied. Normal gameplay uses user://employee_profile.json. Never combine test switches. Use a disposable OS user/data directory as an additional safeguard, especially outside Linux.

Individual commands (run import first; use isolated data):
```sh
godot --headless --path . --editor --import -- --test-memory
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test seed
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test check
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test suite
godot --headless --path . --script res://tests/story/test_story_runtime.gd -- --test-memory
godot --headless --path . --script res://gameplay/visual_novel/tests/test_vn_runtime.gd -- --test-memory
godot --headless --path . res://gameplay/top_down/tests/smoke.tscn -- --test-memory
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --test-memory
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test seed
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test check
```

Integration seed resets only the dedicated integration profile, boots the actual terminal, walks the controller through the storage door to the key, returns, clicks through the cabinet VN route, and verifies items, rules and career events. Check starts a second process, verifies the saved terminal state, replays both Stories and checks unique rewards, discovery events and outcome counts. Seed and check must run in order. The tests use real scene transitions, controller methods and button signals, not simulated OS input.

## Manual acceptance (still required)

Use a disposable profile. Launch the normal project, navigate Assignments, deploy GS-TEST-001; WASD/arrows/touch, E/Enter/Space/Interact. Speak to the clerk, inspect the memo, go to Bay 03 and collect the key. Return using the exit or header. Inventory: Unregistered Brass Key; Archive: GS-TEST-001 RULE-01. Deploy GS-TEST-002 — The Unanswered Call; Continue, Investigate the line, Open the cabinet with the unregistered brass key, Continue, File Report, Return. Verify RULE-02 and Unanswered Call Register Page. Close and relaunch; replay both. Verify only one of each unique item and distinct per-run deployment/completion events.

On desktop and mobile, verify visual readability, touch input, keyboard focus, resize and rotation, gameplay and terminal scale restoration. No headless test establishes device ergonomics or rendered appearance. No exported build or JSON export filter is validated yet.
