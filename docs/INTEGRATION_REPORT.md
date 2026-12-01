# Wave 01 integration report

Base: feat/core-foundation at 9a9fc914a3369c49313236401139a9c8b927c382. Integration: integration/wave-01. All original PRs remain separate and main is untouched.

## Attribution

PR #1 foundation; PR #2 Worker 02 Story runtime; PR #3 Worker 01 persistence; PR #4 Worker 03 visual novel; PR #5 Worker 05 top-down; PR #6 Worker 04 terminal. Multi-parent commit 36e994924a054d19a531ef6879775e010b4ce30f combines the 35 non-overlapping changed paths and preserves all five original commits.

## Integration changes

- Detached GameState defaults to memory-only, including save/load/reset. Only the actual autoload selects a disk profile. Test entrypoints and explicit test switches isolate disk state. CI adds fresh temporary directories.
- Both gameplay adapters use StoryRunner for shared conditions, actions, and completion. VN presentation graph stays intact; completion events retain flags and choice history. Abandonment remains a separate event; unique items are enforced by GameState plus adapter guards. A replay may record a new completion, not another unique item.
- Assignment GS-TEST-002 uses canonical prototype ID/title in UI and deployment events; storage controls and description reflect the new module.
- Terminal test now walks the exploration controller instead of invoking the removed _collect_artifact method. Integrated seed/check adds actual VN button interaction, scale checks, second-process reload, replay and career/unique reward assertions.
- Headless harness runs import, per-script parsing and all requested suites. See TESTING_GUIDE.md.

## Verification evidence

GitHub branch/commit writes succeeded. Original ancestry and disjoint changes checked via Git trees. The official Godot 4.7-stable Linux x86_64 release and published asset digest were retrieved from GitHub. Local execution is blocked: no godot/godot4 executable on PATH and git ls-remote reports Could not resolve host: github.com. No runtime tests have been executed locally; GitHub Actions executed the engine instead.

First run [46563330866](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46563330866) failed at standalone --check-only: Godot did not register GameState in that mode. Replaced the per-process parser with tests/parse_all.gd, loading all scripts after autoload initialization (commit ee02618f25a2329b2ee2cf2f053b1091b894debf).

Successful [run 46563438436](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46563438436), [job 142356409971](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46563438436/job/142356409971), tested commit ee02618f25a2329b2ee2cf2f053b1091b894debf. The completed job logs were inspected. Engine 4.7.stable.official.5b4e0cb0f, Ubuntu 24.04; official ZIP checksum OK.

| Check | Actual log result |
| --- | --- |
| Headless import | Completed |
| Script compile | 21 checked, 0 failures |
| Persistence seed/check/recovery | 0 failures each |
| Story runtime | PASS |
| VN runtime | 0 failures |
| Top-down smoke | 0 failures |
| Employee terminal smoke | 0 failures |
| Integrated seed | 0 failures |
| Integrated restart/replay | 0 failures |
| Harness production-profile file audit | Completed without finding any production save |

Integrated seed and restart/replay logs confirm both rewards, both rules, the key-gated cabinet_opened outcome, restored gameplay and terminal scaling, two deployment/completion events per Story after replay, and exactly one unique item and discovery event per relevant ID. Recovery suite intentionally emits warnings for corrupt/future-version files and backup fallback; these are expected. The runner reported checkout v4 Node.js 20 deprecation as a non-failing warning.

## Remaining limitations

No transactions across Story actions, no mid-Story resume, no online services or export validation. Physical touch/keyboard and visual device scaling require manual tests. The integration fixture drives controller methods/button signals, not native input events. The CI engine is pinned to 4.7-stable rather than floating to a later version. Draft remains for lead review and manual input/device acceptance; do not merge automatically.
