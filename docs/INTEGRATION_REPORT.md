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

## Verification status at authoring

GitHub branch/commit writes succeeded. Original ancestry and disjoint changes checked via Git trees. The official Godot 4.7-stable Linux x86_64 release and published asset digest were retrieved from GitHub. Local execution is blocked: no godot/godot4 executable on PATH and git ls-remote reports Could not resolve host: github.com. No runtime tests have been executed locally. CI must run and logs must be reviewed before marking this integration ready. Do not infer passing tests from the Git tree.

## Remaining limitations

No transactions across Story actions, no mid-Story resume, no online services or export validation. Physical touch/keyboard and visual device scaling require manual tests. The integration fixture drives controller methods/button signals, not native input events. The CI engine is pinned to 4.7-stable rather than floating to a later version. Draft only pending execution evidence.
