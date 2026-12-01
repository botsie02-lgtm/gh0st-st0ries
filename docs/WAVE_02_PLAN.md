# Wave 02 — Employee life vertical slice

Status: proposed development specification, not canon or release approval.
Base: integration/wave-02, created from Wave 01 CI-green head a80055d33c6a4aa540e3a064b0243248cab43ac1. PR #7 stays draft pending manual QA. No main merge. Each task uses a new branch from the current approved integration/wave-02 head, opens a draft PR to integration/wave-02, and does not self-merge. Worker 06 integrates and verifies each dependency gate before the next dependent task starts.

## Playable goal

Join a provisional local employer, receive a one-time starter stipend and dorm access, browse a fictional company shop, purchase a mundane item and anomalous radio, place the radio at home, interact with it, discover a hidden fictional site using evidence from the existing Stories, and restart with the same employment, balance, items, furniture and discovery history. Preserve all Wave 01 acceptance tests. This is local single-player; no backend, real-money purchases, public UGC, or actual internet navigation.

## Dependency gates

A: Worker 01 persistent transaction contract; Worker 11 lore draft in parallel (documentation only).
B: after A is integrated and CI green, Workers 08 (economy) and 09 (company) may run in parallel. Their services use the same core contract and separate namespaces.
C: after B is integrated and CI green, Workers 07 (housing) and 10 (browser) may run in parallel. Worker 04 links terminal navigation after their scenes exist.
D: Worker 06 integrates and runs cross-module regression and manual QA checklist. No production release until owner approval.

## Core contract for Worker 01

Preserve the existing GameState API and Wave 01 compatibility. Use a versioned JSON migration preserving old employee, inventory, discoveries, and history. Keep detached/test state isolated. Extend persisted state with namespaced dictionary sections (economy, company, residence, browser); unknown sections must survive round trips. Existing inventory records retain id, name, metadata; add a stable unique instance_id to each record (including legacy migration and legacy add_item). Existing has_item(id) remains a definition-ID check. Keep employee.money as nonnegative whole prototype game dollars, not real money or cents; no floating-point money operations.

Publish and test a single mutation boundary: get_transaction_snapshot() -> Dictionary returning deep copies of employee, inventory, extensions, discoveries and a revision; commit_transaction(expected_revision: int, patch: Dictionary, event_type: String, payload: Dictionary = {}) -> Dictionary with ok/error and revision. Patch may replace employee, inventory and extensions (preserve unrelated sections, validate JSON, types, money, instance-ID uniqueness). Reject stale revisions and malformed patches without state or history changes. Save one coherent candidate with one event, publish state and emit state_changed once only after successful disk write (memory-only tests count as successful). On failure retain prior in-memory state and surface error; document recovery semantics. All existing mutations must advance revision when state changes. Expose exact API and fixtures in docs/STATE_TRANSACTIONS.md. No other worker edits core or save schema.

## Module boundaries / identifiers

Worker 08 owns systems/items/, systems/economy/, content/items/, tests/economy/, docs/ITEM_ECONOMY.md. Catalog and purchase service use core transactions, not direct mutation; price/eligibility come from authored definitions, not UI. Inventory stays a single source of truth, placed objects still owned; no selling/trading in this slice. Document callable API for catalog listing and purchase (including returned instance_id), duplicate handling and idempotency for a single purchase request. Provisional IDs ITEM-FLASHLIGHT (25), ITEM-YESTERDAY-RADIO (45), ITEM-ODD-COIN (20; hidden vendor); unique radio and coin, repeatable flashlight if desired. Seed no cash here.

Worker 09 owns systems/companies/, content/companies/, tests/companies/, docs/COMPANY_SYSTEM.md. One provisional starter employer COMPANY-LOCAL-001, one trainee role/clearance, one join action awarding 150 game dollars and residence entitlement RES-STARTER-DORM in one transaction, idempotent on replay. No real job contract, promotion or player-company management required. Preserve old test profiles and Story access. Document service API and entitlement representation; expose employer name through existing employee fields.

Worker 07 owns systems/housing/, scenes/dorm/, content/housing/, tests/housing/, docs/HOUSING_MODULE.md. Scene res://scenes/dorm/starter_dorm.tscn. Reuse top-down mechanics via composition; no edits to gameplay/top_down/. Basic grid room, bed/desk, placement/move/remove radio by existing item instance ID; validate collision/bounds/ownership and dorm entitlement, keep placement references in residence extension. Radio gives a cryptic fictional forecast and an inspectable clue to afterhours.invalid; deterministic per in-game test day (inject a day key, no real forecast or horoscope claim). Persist placement and optional discovery via transactions. Return to res://scenes/boot/boot.tscn. No multiple homes or visitor networking.

Worker 10 owns ui/browser/, systems/browser/, content/websites/, tests/browser/, docs/IN_GAME_INTERNET.md. Scene res://ui/browser/browser.tscn. Fictional internal URL resolver, address bar, history/back, company shop and hidden vendor at afterhours.invalid. Never open external URLs or network requests. Hidden access requires ITEM-TEST-KEY plus GS-TEST-002/RULE-02; know address via radio clue, no public listing. Use economy service for purchase; enforce hidden access in service/controller, not just UI. Persist appropriate discoveries in browser extension; avoid exposing secret details in UI before eligibility. Offline prototype cannot resist datamining; server authority is future work. Return to terminal. Normal shop available after joining employer; guard entitlement through company API.

Worker 11 owns docs/lore/ and original narrative drafts under content/narrative_drafts/ only; no runtime code or final canon declarations. Propose starter company identity, 4-5 coworkers, Route Zero recruitment, dorm flavor, shop/radio/hidden vendor copy, initial benign anomaly and first cases. Label unresolved decisions and maintain original IP; use prototype IDs where relevant. Since repository is public, avoid publishing actual future high-value secret solutions or private personal information.

Worker 04 owns terminal shell/navigation, not other modules. Once service contracts and scenes exist, add join, dorm and browser entries, status/balance/inventory projection and graceful unavailable states. Keep existing assignments and tests functional. Use service APIs, no direct save changes.

## Definition of done

Wave 01 CI stays green; new domain tests are isolated, included in the headless harness by Worker 06; save migration, insufficient funds, duplicate stipend, invalid placement, denied secret access and restart are tested. Integrated flow checks all modules together using real scene navigation and services; verify no duplicated purchases on retries and unique Story rewards still work. Report exact CI commit and run URLs. Actual keyboard, touchscreen, visual, safe-area and export testing remain separate manual gates. Placeholder content is explicitly non-canon.
