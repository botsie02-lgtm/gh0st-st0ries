# Wave 02 Stage B integration gate — Worker 06

**PASS — Stage C authorised for Workers 07 and 10 in parallel.** Worker 04 links the terminal after their scenes exist. Date 2026-12-01. Local prototype only; no release approval or final lore selection.

## Ancestry and scope
- Approved Stage A base: 3de610e368732e3b85f867faa3a3ec1df15eef49.
- [PR #10](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/10), Worker 08, original head 94790adebc06ad9773e7cbe03d816ed6111ebc1c.
- [PR #11](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/11), Worker 09, original head 0bf137c0fbdcbe940aaada6afe6ea93067c372cd.
- [Integration commit f21ed24a5ee71fa73759e0d65d7a12ed3221c4bc](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/f21ed24a5ee71fa73759e0d65d7a12ed3221c4bc): three parents preserve base and both worker commits, 12 disjoint paths, no removals.
- Worker 06 wiring and harness commit 62c6960443cbde6c4f102a56ae160268bc0d6485; diagnostic e7290191ea4a5a2f6d078696428806e5e74e8665; verified fix/test head [f0ee4b6d77bb251697f1626211b60fecea479346](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/f0ee4b6d77bb251697f1626211b60fecea479346). The report is a documentation-only descendant; use the current approved branch head after it is committed.
- No changes to main or integration/wave-01. No housing, browser UI, terminal navigation or unrelated gameplay implemented. Local Contractor remains neutral, all lore provisional.

## Actual CI evidence
The following integrated-branch runs completed; full domain execution logs were retrieved and inspected for the failed and successful gate runs. Ubuntu 24.04, Godot 4.7 stable, checksum verified.
| Run | Commit | Conclusion |
| --- | --- | --- |
| [46578663105](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46578663105) | f21ed24 | Success, original harness only; not a gate pass |
| [46578799254](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46578799254) | 62c6960 | Failure: company overflow and previous-employer assertions |
| [46578932224](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46578932224) | e729019 | Failure: diagnostic confirmed MAX_SAFE_INT normalized to zero; previous-employer assertion passed after non-mutating eligibility probe |
| [46579059128](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46579059128) | f0ee4b6d77bb251697f1626211b60fecea479346 | **Success, full gate** |

[Completed successful job 142408730487](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46579059128/job/142408730487). Log: godot.zip: OK; GDScript parsing: 31 checked, 0 failures; legacy persistence and transactions each 3 phases with 0 failures; Company tests (memory), (seed), (check): 0 failure(s); Economy (memory), (seed), (check): 0 failure(s); Stage B (access), (seed), (check): 0 failure(s); Story runtime fixture PASS; VN, top-down, terminal, integrated seed and restart/replay each zero failures; All headless checks completed. Expected warnings from deliberately injected staging failures and legacy corrupt/future-schema fixtures; no unexpected engine errors. Shared harness production-filename audit passed. No local Godot execution claimed.

## Integration fixes
1. Shared trusted composition root systems/services/employee_services.gd creates Company and Purchase bound to same GameState, retaining company service through closure. Company has_privilege_in_snapshot and can_access_company_shop_in_snapshot use supplied captured snapshot only, not a new live snapshot. Live privilege query delegates to same authoritative predicate. Existing purchase defensive snapshot copy retained. Missing callback denies company purchases; only literal boolean true permits, not truthy integers. Hidden eligibility unchanged: ITEM-TEST-KEY and verified GS-TEST-002/RULE-02, no additional employment requirement.
2. Registered dedicated company/economy memory, disk seed and check phases and integrated access, seed, check phases in tests/run_headless.sh; fresh XDG data per suite, shared only for paired disk processes, explicit --test-memory and detached state fixture paths. No production save filename created.
3. Domain test revealed genuine legacy normalization defect in core/game_state.gd: absf/float boundary handling reset the exact maximum JSON-safe integer balance (9007199254740991) to zero. Separate exact int range validation from finite integral float validation; avoid real_t helper rounding at boundary. Added assertions that exact maximum balance survives legacy update, join eligibility and join both return balance_limit and no mutation. The initial unexpected mutating overflow probe also caused a previous-employer fixture failure; the diagnostic eligibility-only probe isolated the defect. No change to schema, core transaction API or company grant values.
4. Updated ITEM_ECONOMY.md and COMPANY_SYSTEM.md with shared construction and snapshot predicate interface.

## Acceptance matrix
| Required behavior | Evidence | Result |
| --- | --- | --- |
| Wave 01 / Stage A unchanged behavior | Full original harness phases | PASS |
| First join exactly 150, repeated join no payment | Company memory, disk and integrated seed/check | PASS |
| Trainee, clearance 1, shop and RES-STARTER-DORM | Company and integrated checks | PASS |
| Unemployed and legacy display-only denial | Integrated access, checks state/history/signals unchanged | PASS |
| Inactive employee/relationship, mismatched employee/company, absent privilege denied | Integrated access and company memory | PASS |
| Same captured snapshot authorization, fail closed | Integrated access evaluates older snapshot against changed live state; missing and non-boolean callbacks denied | PASS |
| Prices, insufficient funds, no mutation | Economy memory, integrated seed | PASS |
| Durable receipt replay/conflict, repeatable IDs, unique acquisitions | Economy memory/check and integrated restart | PASS |
| Restricted vendor and missing/unverified evidence denial | Economy and integrated access/seed | PASS |
| Both hidden requirements sufficient with no employment | Integrated access fixture removes current relationship then purchases | PASS |
| Failed transaction no balance/inventory/history/receipt/signal or primary byte mutation | Company and economy staging fault fixtures and Stage A rollback | PASS |
| Employment/privileges/ownership/receipt IDs/history survive restart | Dedicated and integrated disk check phases | PASS |
| Production save isolation | Shared harness final filename audit | PASS |

## Integrated acceptance scenario
tests/integration/stage_b_test.gd uses detached GameState at user://stage_b_test_profile.json, disposable XDG directory, --test-memory protects autoload. Seed and check run in separate Godot processes.
1. Fresh employee 0 funds/no entitlement.
2. Company shop denied without mutation.
3. Join COMPANY-LOCAL-001.
4. TRAINEE clearance 1, balance 150, dorm and shop.
5. Repeat join no mutation or stipend.
6. Flashlight 25, balance 125.
7. Yesterday's Radio 45.
8. Balance 80.
9. Both purchase retries no mutation.
10. Coin without evidence and wrong-vendor purchase denied.
11. Explicit test-only evidence fixture: existing add_item ITEM-TEST-KEY (GS-TEST-001 metadata) and discover_rule GS-TEST-002/RULE-02. The separate Wave 01 integrated suite exercises actual Story scenes; this fixture is not scene-driven.
12. Odd Coin 20.
13. Balance 60, four owned records including key, exactly one company_joined and three item_purchased events.
14. New process loads profile.
15. Employee, privileges, clearance, dorm, hidden access, history, three receipts, stable distinct item IDs matching inventory verified.
16. Repeat join and all three purchases no change to balance, inventory, extension snapshot, revision, history, signal count or primary file bytes.

All 16 acceptance steps passed in successful job log. No purchases or grants are implemented in the test itself except via services; evidence fixture explicitly uses legacy APIs.

## Stage C handoff
Runtime construction (main thread):
```gdscript
const Services = preload("res://systems/services/employee_services.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
var services := Services.create(GameState)
var company = services.company
var economy = services.economy
```
- Worker 07: company.has_accommodation_entitlement("RES-STARTER-DORM") for entry and actions; Inventory.list_owned(GameState, definition_id), find_instance(GameState, instance_id), owns_instance(GameState, instance_id). Keep ownership in inventory and placement references in residence namespace, transactionally. No separate item copies. Use approved top-down composition.
- Worker 10: use economy.can_access_vendor(vendor), list_items(vendor), purchase(item_id, vendor, request_id, expected_revision=-1). Vendor IDs company and afterhours.invalid. Use authoritative listing for UI, never raw catalogue to expose hidden items. New requests generate a stable request ID; uncertain retries reuse same item/vendor/ID. Successful purchase includes instance_id, price, request_id, replayed. Identical receipt replay may succeed after loss of eligibility but grants nothing; it is not authorization to browse or purchase new stock. Company shop evaluated on captured purchase snapshot by factory. Hidden browsing must also check service eligibility; no new access requirements, no external URL, no public navigation link. Address discovery and history in browser namespace.
- Worker 04: company.can_join_company(), join_company(), get_employment(), can_access_company_shop(), has_accommodation_entitlement(), get_employment_history(); join result ok/error/revision/already_joined/stipend_awarded. Display GameState employee.money and Inventory.list_owned; refresh after successful transaction/state_changed. Guard unavailable scenes gracefully; link dorm/browser only after scenes exist. No UI-derived authorization or direct mutation.
- Services remain local and synchronous. Refer to STATE_TRANSACTIONS.md, ITEM_ECONOMY.md, COMPANY_SYSTEM.md and WAVE_02_PLAN.md.

## Outstanding limitations
No production release; no manual keyboard/touch/layout/export/device QA. Stage C and full scene-driven employee-life flow not yet implemented; Stage B uses service calls plus test fixture. No server authority, tamper resistance, network, multi-process locking, crash/power-loss durability or reconciliation after backup rollback. No promotions/transfers/termination, selling/trading, receipt pruning or new Story content. The overflow regression verifies exact maximum integer in memory; no dedicated maximum-balance disk round-trip claim. Existing core restrictions on public legacy containers and nontransactional multi-action Story sequences remain. Offline hidden content is inspectable; narrative proposals are not canon.

**PASS — Stage C may start from current approved integration/wave-02 head; Stage D and release remain gated.**
