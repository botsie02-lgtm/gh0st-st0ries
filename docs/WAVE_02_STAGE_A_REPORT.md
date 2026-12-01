# Wave 02 Stage A integration gate — Worker 06

**Decision: PASS — Workers 08 and 09 authorised to begin Stage B in parallel.**  
Date: 2026-12-01. Scope: local transaction foundation only; no release approval or final lore selection.

## Integrated ancestry and scope

- Starting branch head: 0b8b78e63142ae70abb7dd5e2a3f71af8ba8794b (from Wave 01 a80055d33c6a4aa540e3a064b0243248cab43ac1).
- PR #8 Worker 01 head af6868e8bcefb3cab76c235c8fc238317429a802; both original implementation commits retained.
- PR #9 Worker 11 head e0c4754ca2a5104f615cc1b946e8fde7c652f006; six Markdown proposals retained as non-canon, no runtime content. Creative Director approval is still required. No employer identity selected.
- Integration commit [468d03376196bb838b06251ca7335e306f5d9650](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/468d03376196bb838b06251ca7335e306f5d9650), three parents, 12 disjoint paths.
- Verified Stage A code/test head [bfa0ce0881eccfc90afd96f68786a8c52bf216c2](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/bfa0ce0881eccfc90afd96f68786a8c52bf216c2). The report itself is a documentation-only descendant; its own commit cannot be embedded in itself. Branch from the current approved integration/wave-02 head after this report is committed.
- No writes to main or integration/wave-01; no Stage B implementations.

## CI evidence

Both push runs were completed with success on integration/wave-02, and job logs were retrieved and inspected. Godot 4.7.stable.official.5b4e0cb0f, Ubuntu 24.04; published release asset SHA-256 verified (godot.zip: OK).

| Tested commit | Run | Job | Conclusion |
| --- | --- | --- | --- |
| 468d03376196bb838b06251ca7335e306f5d9650 | [46566333118](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46566333118) | [142366108551](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46566333118/job/142366108551) | Success |
| bfa0ce0881eccfc90afd96f68786a8c52bf216c2 | [46566412558](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46566412558) | [142366382794](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46566412558/job/142366382794) | Success |

Latest inspected log: import completed; GDScript parsing: 22 checked, 0 failures; three persistence phases each 0 failures; Transactions (memory), (seed), (check) each 0 failures; Story runtime fixture PASS; VN runtime, top-down and terminal smoke 0 failures; integrated seed and check/replay 0 failures; All headless checks completed. The final production-filename audit did not find a production save in disposable XDG directories. Expected warnings were observed for corrupt/future schema, backup fallback, unsupported writes and deliberately blocked staging; no unexpected engine errors. No local engine or manual device execution claimed.

## Gate matrix

| Requirement | Evidence | Result |
| --- | --- | --- |
| Wave 01 stays green | All original harness phases completed | PASS |
| Schema 1 migration | Disk fixture preserves employee, three legacy records, discoveries, history and writes schema 2 | PASS |
| Stable instance IDs | Migrated and new acquisition IDs match stored IDs in independent process; repeatable IDs distinct | PASS |
| Stale revisions | Memory fixture rejects old revision; disk fixture rejects prior revision after reload | PASS |
| Failure atomicity | Invalid/stale patches and simulated .tmp directory staging failure; snapshot, history, revision, signal count and primary bytes unchanged | PASS |
| One event/signal | Memory and disk successful multi-section commits; retry exactly one new event/signal | PASS |
| Namespace preservation | Unknown future_module retained after migration/restart and retry; company/economy independent | PASS |
| Isolated saves | Detached instances memory-only; named disk-test profiles and fresh XDG directories, audit completed | PASS |
| Legacy Story rewards | Existing two-Story integrated restart/replay shows both unique items exactly once and both rules; matching completion history | PASS |

## Validation and recovery review

commit_transaction rejects stale revision before processing, checks event type and JSON-compatible patch/payload, allowlists keys, validates required employee fields and integer nonnegative money, unique instance IDs and repeatability, dictionary namespaces and rule records. It builds a deep-copied candidate and one history event, saves before publishing, then emits once. The old public containers are compatibility reads, not mutation APIs. Tests cover alias isolation and malformed money/namespace/JSON/instance IDs, including a deliberate disk failure and retry.

SaveStore validates the staged JSON, rotates only a readable primary to backup, attempts to restore primary on failed final rename, and never loads .tmp. Future-schema and unreadable files block writes. Existing persistence suite exercises corrupt/missing primary, backup fallback and future-version protection. The new disk fixture exercises a staging failure, not a simulated power loss or every final-rename fault. Recovery is best effort and may roll back one generation.

Worker 06 changes at bfa0ce0: strengthen transaction fixture to include a new inventory instance across restart; fail and retry a combined employee/inventory/extensions/discoveries mutation; assert one signal/event and revision increment on disk success, preserved unrelated namespace, reload invalidation; label phases in logs; mark Wave 01 SAVE_SYSTEM.md as superseded by STATE_TRANSACTIONS.md. No runtime changes required for the tested Stage A contract.

## Stage B contract handoff

Read WAVE_02_PLAN.md and STATE_TRANSACTIONS.md. Both services can be built independently using get_transaction_snapshot(), new_item_instance_id(), and commit_transaction(expected_revision, patch, event_type, payload). Use snapshot copies; employee and inventory are full replacements when present; extensions merge by namespace, replacing supplied namespace contents only. Preserve unrelated fields and existing definition/instance IDs. Re-read and revalidate on stale_revision, never blindly replay an old patch. Return errors without showing a success or granting rewards. Domain idempotency must be checked and written in the same transaction.

- Worker 08 owns economy namespace and item/economy paths. Use provisional prices/IDs; integer game dollars; author purchase eligibility and durable request receipt in economy namespace, create one instance ID per logical acquisition, keep inventory authoritative. No company implementation or core schema changes.
- Worker 09 owns company namespace and companies paths. Use COMPANY-LOCAL-001; join eligibility, one-time 150 stipend, trainee role/clearance, employment history and RES-STARTER-DORM entitlement in one commit. Preserve existing employees and Story access. Do not depend on Worker 08's implementation or select canon name.
- For eventual cross-service shop eligibility, use documented service contracts and coordinate at Stage B integration. Do not duplicate either service's business rules or transaction implementation. Gate C remains closed until Stage B integration and CI.

## Outstanding limitations

Local single-process only; no online authority, concurrent-process locks or power-loss durability. Revisions not global or restart tokens; backup recovery can restore previous revision. Direct edits to public legacy containers bypass rollback; legacy void calls cannot surface all transaction errors to callers, so new services must use explicit result API. Multi-action StoryRunner sequences remain nontransactional; no mid-Story resume. Domain request idempotency, entitlement, money policy beyond core validation and reference integrity belong to their respective services. Namespace numbers parsed from JSON may be float; normalize domain integer fields before operations. Physical input, mobile layout, export, and visual QA remain separate. Narrative documents do not constitute canon approval.

**PASS — Stage B may begin. Stage C remains blocked.**
