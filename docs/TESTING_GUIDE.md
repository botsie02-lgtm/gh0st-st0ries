# Shared testing guide — Wave 01 and Wave 02

## Engine and execution

CI uses the official Godot 4.7-stable Linux x86_64 release, with the release asset SHA-256 checked before extraction. Use the same engine locally. Run from the repository root on Linux (Bash, timeout, find, sort, grep):

```sh
GODOT_BIN=/path/to/godot bash tests/run_headless.sh
```

The harness imports and compiles GDScript in an initialized project context (standalone --check-only cannot resolve autoload identifiers). It runs persistence and recovery, transactions, company, economy, Stage B, housing, browser, Stage C cross-module and scene checks, exact maximum-integer balance disk round-trip, Story runtime, VN, top-down, Worker 04 expanded employee-life terminal smoke, Wave 01 seed/check/replay, and full Wave 02 scene-driven seed/check/replay. It fails on nonzero exits, timeout, or engine errors in output. Each suite gets a fresh temporary XDG_DATA_HOME; the persistence and integration phases share only their own fixture directory across process restarts. The harness removes the temporary directories on exit.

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

## Wave 02 full acceptance

The shared harness uses a fresh separate XDG_DATA_HOME named wave02-final. The two processes use the existing integration-only profile filename user://integration_wave01_profile.json within that directory (not the Wave 01 fixture directory). Do not reuse a player's or another suite's XDG directory; seed resets that isolated profile. The --wave02-final selector supplements --integration-test, not a separate save switch. A fixture-only manifest records the five item instance IDs for cross-process comparison. No production save filename is permitted by the harness audit.

After import, in the same fresh disposable XDG directories for both commands:
```sh
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test seed --wave02-final
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --integration-test check --wave02-final
```

Seed boots actual terminal, verifies zero funds and denied dorm/shop, tests failed employment save rollback, accepts employment and retries, buys two items, places radio through dorm picker and button, walks to inspect it, denies hidden access until genuine key gameplay and cabinet VN ending, buys coin and verifies $60, five owned instances and provenance, one placement, receipts, discovery and career events. Check relaunches in a separate process, compares all item IDs with seed manifest, replays employment and original purchase requests and radio interaction without changes to snapshot/history/save bytes, then replays both actual Story scenes. Unique rewards and discovery events remain single; per-run deployment/completion events legitimately increase. Programmatic button signals, selection, scene handlers and exploration controller movement are used, not OS input.

The Worker 04 dedicated terminal regression is included in the existing memory terminal smoke phase. Prior Stage C detached fixture uses explicit test evidence; the final Wave 02 fixture never injects Story items or rules. See [final report](WAVE_02_FINAL_REPORT.md).

## Manual acceptance (still required)

Use a disposable profile. Launch the normal project, navigate Assignments, deploy GS-TEST-001; WASD/arrows/touch, E/Enter/Space/Interact. Speak to the clerk, inspect the memo, go to Bay 03 and collect the key. Return using the exit or header. Inventory: Unregistered Brass Key; Archive: GS-TEST-001 RULE-01. Deploy GS-TEST-002 — The Unanswered Call; Continue, Investigate the line, Open the cabinet with the unregistered brass key, Continue, File Report, Return. Verify RULE-02 and Unanswered Call Register Page. Close and relaunch; replay both. Verify only one of each unique item and distinct per-run deployment/completion events.

On desktop and mobile, verify visual readability, touch input, keyboard focus, resize and rotation, gameplay and terminal scale restoration. No headless test establishes device ergonomics or rendered appearance. No exported build or JSON export filter is validated yet.

Repeat the full employee-life flow described in README using physical keyboard and mouse on desktop and touch on target devices; verify disabled controls, denied and authorized pages, radio placement and inspection, save/restart, window scale restoration, scroll/focus, safe areas and orientation. Check 320x568, 360x640, 390x844, 640x360 and desktop. Install matching export templates, configure platform-specific presets, include JSON Story content and all scenes/resources, export and run on each target device using isolated data. No export preset/build or rendered screenshot is qualified by Linux headless CI. Record manual and export evidence separately before release.


## Wave 03 final continuous acceptance (automated PASS)

Worker 04 startup and identity UI is covered by the existing terminal memory smoke phase; full Stage B and Wave 02 suites passed on Worker 04 head. See [Wave 03 final report](WAVE_03_FINAL_REPORT.md). PR #23 integrated the five final phases on integration/wave-03; [CI run 46797132272](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46797132272) completed with zero failures in all five. Run on disposable profiles only. Use Godot 4.7 and fresh disposable XDG_DATA_HOME, XDG_CONFIG_HOME, XDG_CACHE_HOME. The shared runner imports, parses, checks exit and engine logs (including ObjectDB leaks), and checks no production filename is touched. Execute `GODOT_BIN=/path/to/godot bash tests/run_headless.sh` from repository root.

The new script `tests/integration/wave03_final_test.gd` accepts `--test-memory seed`, `resume`, `check`, `alternative` or `legacy` after the -- separator. Seed, resume and check use the same disposable directory across independent processes. Alternative and legacy use their own fresh directories. The final CI job completed successfully; any future code changes require fresh evidence. Programmatic control signals and handlers are not physical input. For manual and export evidence use [WAVE_03_MANUAL_QUALIFICATION.md](WAVE_03_MANUAL_QUALIFICATION.md).
