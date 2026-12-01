# Wave 02 Stage C integration gate — Worker 06

**PASS — Stage D readiness approved; Worker 04 may implement terminal entry/navigation, followed by Worker 06 final integration.** Date 2026-12-01. Automated local prototype gate, not release approval or final canon.

## Ancestry and scope
- Approved Stage B base: 311838beec72a8260d4fad94717393897651bea7; its documentation-head CI 46579272973 completed successfully.
- [PR #12 Worker 10](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/12): b8bf92734aa272a963b47606050d0184ece8c0b0.
- [PR #13 Worker 07](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/13): original submission 84e90b4ee241cba8c9e1731bcee9937db73a6fa4; corrected latest branch head 9b2ac22987878a51c679bbdd53741fadf93e7a81 (both preserved).
- [Integration commit f8c142dfcea80137dabda7022613a60e88b542fb](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/f8c142dfcea80137dabda7022613a60e88b542fb): three parents retain approved base and both workers' complete ancestry; 16 disjoint changed paths, no overlapping changes or deletions.
- [Verified implementation 0eccf0e4e93d22812589ab966c8fe8792c2cd17b](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/0eccf0e4e93d22812589ab966c8fe8792c2cd17b): shared harness, scene compatibility, cross-module/restart/scene checks and maximum-balance disk regression. Report is a documentation-only descendant; branch from current approved integration/wave-02 head after report commit.
- No changes to main or integration/wave-01, no final terminal navigation implementation, no unrelated gameplay or lore selection.

## Actual CI evidence
| Run | Commit | Conclusion |
| --- | --- | --- |
| [46582140535](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46582140535) | 84e90b4 | Failed dedicated housing run: direct GameState identifier unavailable when preloading scene in script fixture; secondary invalid state assignment |
| [46582233426](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46582233426) | 9b2ac22 | Success, corrected housing memory/seed/check; inspected job 142419373605 |
| [46582240428](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46582240428) | 9b2ac22 | Success, prior shared harness |
| [46581099454](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46581099454) | b8bf927 | Success, prior shared harness, not independent browser runtime evidence |
| [46583050314](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46583050314) | f8c142d | Success, initial integrated tree, not full Stage C gate |
| [46583197462](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46583197462) | 0eccf0e4e93d22812589ab966c8fe8792c2cd17b | **Success, full Stage C gate** |

[Completed full-gate job 142422609222](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46583197462/job/142422609222): retrieved and inspected actual execution logs. Ubuntu 24.04, Godot 4.7 stable, checksum godot.zip: OK; 40 scripts parsed, zero failures; persistence (3), transactions (3), company (3), economy (3), Stage B (3), housing (3), browser (3), Stage C seed/check/scenes (3), balance limit seed/check (2) all zero failures; Story runtime PASS, VN and top-down zero failures, terminal smoke and integrated cross-Story seed/restart/replay zero failures; All headless checks completed. Expected warnings from deliberate staging failures, corrupt/future save and backup-recovery fixtures; no unexpected parser/runtime errors. Production filename audit completed. No local engine or device testing claimed.

## Integration changes and review
- Housing service uses company entitlement, owned instance IDs from authoritative inventory, grid collision/reachability checks and revision-checked residence namespace commits; no separate inventory or cash mutation. Housing worker's follow-up corrected direct autoload lookup in scene preload context; original failed test and fix preserved. Browser scene now likewise resolves /root/GameState using a typed State with optional detached test injection, avoiding the same compile-context dependency.
- Browser controller constructs trusted shared Services; company/hidden eligibility and prices come from economy, not the UI. Generic denial returns no hidden stock, product copy, links or evidence hints. Local .invalid resolver rejects external schemes, queries, ports, credentials, traversal and encodings; reviewed source uses no HTTPRequest, OS.shell_open or network navigation. Hidden discovery writes one browser event; purchase delegates to economy; replay retains original receipt. Hidden gate unchanged: ITEM-TEST-KEY and verified GS-TEST-002/RULE-02 only. Radio clue is knowledge, not entitlement.
- Shared tests/run_headless.sh now executes all dedicated housing/browser memory/seed/check, cross-module seed/check, actual scene-return phase, and maximum-balance seed/check (11 added runtime phases). All use fresh disposable XDG data, with paired disk phases sharing only isolated test data and explicit --test-memory to protect autoload; existing harness detects engine errors even if exit zero. Removed redundant branch-only .github/workflows/housing-headless.yml from integration tree, retaining history and standalone housing/browser runners. Existing pinned shared workflow remains authoritative; no changes to worker branches.
- Updated HOUSING_MODULE.md and IN_GAME_INTERNET.md with scene paths and shared harness handoff. No core numerical changes needed: Stage B normalization fix passes exact maximum integer across restart.

## Acceptance matrix
| Requirement | Executed evidence | Result |
| --- | --- | --- |
| Previous regressions | Full Wave 01, Stage A and Stage B suites | PASS |
| Accommodation entitlement | Housing memory/seed/check, denied and entitled scene entry | PASS |
| Legitimate ownership | Housing unowned denial; Stage C purchased radio exact instance | PASS |
| No duplicate inventory on placement/move/remove | Housing memory/seed; Stage C remove/re-place with inventory equality | PASS |
| Invalid placement and failure rollback | Bad cells, collision, stale revision, staging failure; browser failed purchase/discovery rollback | PASS |
| Deterministic forecast and fictional address | Housing same-day text and replay; actual scene exploration interaction; Stage C clue | PASS |
| Approved economy storefront/prices | Browser authorization and 25/45/20 catalogue purchases; scene confirmation | PASS |
| Approved hidden evidence, no added requirements | Browser missing/key-only/unverified/revoked denial, access without employment/radio; Stage B verified-only denial; Stage C clue-alone denial | PASS |
| No restricted stock on unauthorized page | Browser generic denied payload assertions, no public hidden links/history; Stage C denied stock/copy check | PASS |
| Reject external addresses/no real navigation | Resolver invalid-address runtime fixtures, external scheme navigation not_found, source review no network APIs | PASS |
| Idempotent purchase retry | Browser failed-save same-ID retry, duplicate receipt, request conflict, restart; Stage C replay | PASS |
| Persist placement, clue, browser discovery and receipts | Dedicated independent restart processes, Stage C shared profile restart | PASS |
| Both scenes return safely to employee terminal | Actual SceneTree changes with memory autoload: denied dorm, browser and entitled dorm to boot | PASS |
| Production-save isolation | Shared filename audit | PASS |
| Maximum supported integer balance disk round-trip | 9007199254740991 exact integer in independent process; balance_limit and no mutation/disk write | PASS |

## Integrated Stage C regression
tests/integration/stage_c_test.gd seed/check use detached GameState at user://stage_c_test_profile.json. Seed: fresh access denied; company join grants dorm; browser buys flashlight 25 and radio 45 (80 remaining); exact radio instance placed/moved/removed/replaced at (4,3); occupied and unowned placements rejected without mutation; same-day radio forecast reveals afterhours.invalid; clue alone denied; explicit test-only existing add_item ITEM-TEST-KEY (GS-TEST-001 metadata) and discover_rule GS-TEST-002/RULE-02 unlock page, key alone denied; purchase coin 20, balance 60; replay unchanged; external schemes rejected; both discoveries coexist, four owned records including key. Check in separate engine: exact receipt instance still placed and owned, clue and website discovery persisted, three receipts, balance 60, repeat join and all purchase replays leave snapshot/history/primary bytes unchanged.
The Stage C scenes phase uses actual SceneTree transitions and the isolated autoload. Denied dorm exposes no exploration and returns to boot; join via service; open browser, navigate to company shop, begin/submit radio purchase via scene handlers; return; open entitled dorm, place radio, invoke actual exploration interaction, check saved clue, return to boot. It calls scene handlers programmatically rather than simulating physical input. It does not implement terminal entry buttons. Existing Wave 01 integrated tests independently play the real Story scenes; Stage C disk fixture uses explicit Story evidence fixture, not scene-driven Story acquisition.
tests/persistence/balance_limit_test.gd uses user://balance_limit_test_profile.json. Seed saves MAX_SAFE_INT through legacy update; independent check loads exact int and asserts company overflow rejection with state/history/file unchanged. All phases passed.

## Worker 04 terminal integration handoff
Exact paths:
- Dorm: res://scenes/dorm/starter_dorm.tscn
- Browser: res://ui/browser/browser.tscn
- Existing terminal boot/return: res://scenes/boot/boot.tscn

Use shared construction:
```gdscript
const Services = preload("res://systems/services/employee_services.gd")
var services := Services.create(GameState)
var company = services.company
var economy = services.economy
```
- Add join action using company.can_join_company() / join_company(); inspect ok/error/already_joined/stipend_awarded, refresh committed state; no new grant logic or direct mutation. Show company.get_employment(), balance and authoritative inventory.
- Dorm navigation enabled only when company.has_accommodation_entitlement("RES-STARTER-DORM") and ResourceLoader.exists(dorm path). Change scene with get_tree().change_scene_to_file(path), handle Error without losing terminal. Dorm independently denies entry/actions on lost entitlement or invalid placement. Default day key prototype-day-01; do not introduce a calendar.
- Browser navigation can be public even when unemployed (directory is public). Check ResourceLoader.exists(browser path), change scene, handle error; browser guards company shop and hidden vendor independently. No public secret address links or duplicate authorization logic; radio clue is not permission.
- Both scenes resolve /root/GameState in production; do not inject test state from terminal. Return path already implemented and verified. Preserve existing terminal routes and Story actions, use existing scaling conventions, guard against duplicate navigation, refresh projections from state_changed.
- Worker 04 owns terminal integration. Add terminal navigation tests for join, unavailable/denied state, dorm/browser entry and return; Worker 06 runs final scene-driven employee-life flow and manual QA in Stage D.

## Remaining limitations
No production release approval. Manual keyboard, touch, safe areas, rotation, layout, export and real device QA remain outstanding; final furniture sprites and visual polish provisional. Browser browsing history is intentionally session-local; only historical discovery marker persisted, and access revalidated. Offline source inspectable; no network or tamper resistance. No simultaneous processes, power-loss durability or backup rollback reconciliation; prior core/Story limitations remain. Full terminal-driven employee-life navigation and real Story-to-hidden-vendor sequence are Stage D work. Local Contractor remains neutral; all lore provisional.

**PASS — Stage D readiness approved. Worker 04 may integrate terminal navigation from current approved integration/wave-02. Final release remains gated.**
