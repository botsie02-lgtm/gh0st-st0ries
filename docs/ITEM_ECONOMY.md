# Item catalogue and local economy — Wave 02
Provisional content, no canon selection. GameState remains the only inventory and persistence boundary. No cash grants, trading, backend, real money or network access.

## API (preload scripts)
- `systems/items/item_catalogue.gd`: static `get_definition(id) -> Dictionary` (empty if absent), `list_definitions(vendor = "company") -> Array[Dictionary]`. Copies of authored data; not an authorization API.
- `systems/items/inventory_queries.gd`: static `list_owned(state, definition_id = "")`, `find_instance(state, instance_id)`, `owns_instance(state, instance_id)`, `ownership(state, instance_id)`. Detached copies, empty lookup if absent. Inventory membership is ownership by current employee; keep instance IDs when placing. Legacy and Story items stay visible even without authored catalogue definitions; provenance falls back to original metadata rather than inventing acquisition history.
- `systems/economy/purchase_service.gd`: `Service.new(state, company_access: Callable = Callable())`; `can_access_vendor(vendor)`, `list_items(vendor = "company")`, `purchase(item_id, vendor, request_id, expected_revision = -1) -> Dictionary`.

Vendor IDs: company (internal shop ID, not employer ID), afterhours.invalid (fictional hidden vendor). Flashlight 25 mundane repeatable; Yesterday's Radio 45 anomalous unique; Odd Coin 20 unidentified unique, hidden vendor only. Prices and vendor routing are authored in content/items/prototype_catalogue.gd. The radio's display name is provisional.

## Integration contract
Worker 09/10: construct the economy service at the trusted composition root with a pure company authorization Callable taking the captured snapshot Dictionary and returning bool based on the company's actual COMPANY-LOCAL-001 shop entitlement. Missing/invalid callback denies company access. Do not pass UI flags or mutate state from the callback. Worker 09 owns the company predicate; this adapter avoids inventing company namespace fields before integration. Confirm its snapshot contract at the Stage B gate. Hidden eligibility is not delegated: economy itself requires ownership of ITEM-TEST-KEY and verified GS-TEST-002/RULE-02, and matching vendor. Browser separately handles knowing/typing the address, discovery and navigation; do not show hidden listings in normal navigation. Use service.list_items, never raw catalogue for UI. No requirement for additional hidden employment condition in Wave 02 plan. Offline code is not a security boundary against modified clients.

Housing: use inventory queries and the returned instance_id. Placing furniture must not remove it from inventory.

## Atomic purchase and retry
Supply a fresh stable request ID (e.g. state.new_item_instance_id()) for each intentional purchase, reusing the same ID, item and vendor after uncertain outcomes. IDs are nonempty, trimmed, <=128 characters. A successful result has ok, error, revision, instance_id, price (int), request_id, replayed. A replay returns the original receipt, current revision and replayed=true without granting again, even if eligibility changes. Reusing the ID for a different item/vendor yields request_conflict. Failed requests have no receipt and may be retried after fixing the cause; a stale revision requires a new snapshot and revalidation. expected_revision is optional, local to current state instance, never a restart token.

The service checks eligibility, uniqueness (including legacy inventory and prior unique purchase receipts), balance, then commits full employee/inventory copies and only the economy namespace in one transaction, event item_purchased. Other namespaces and economy fields survive. The receipt is stored at extensions.economy.purchase_receipts[request_id]. Metadata includes unique, category, owner_id, provenance (purchase/vendor/request/price). A deterministic 128-bit domain-separated SHA-256 prefix derived from employee ID and request ID preserves the proposed ID on retries even after failed writes; core rejects instance collisions. This is an explicit domain ID policy rather than core's random ID generator. Loaded receipt prices are validated and normalized to int (JSON may decode as float).
Errors: invalid_request_id, invalid_receipts, request_conflict, stale_revision, unknown_item, access_denied, already_owned, insufficient_funds, plus core invalid_patch/revision_exhausted/save_failed. No success or item publication on failure. Ledger is append-only for this slice; no pruning, removal, reselling or request reconciliation after backup rollback. No multi-process guarantees beyond core. The catalogue is not a complete list of all Story rewards.

## Isolated tests / Worker 06
Run with Godot 4.7.x from repository root. Use disposable XDG directories, same directory for disk seed/check; --test-memory disables autoload persistence while detached test state explicitly uses only user://economy_test_profile.json for disk phases. Test-only private _save_path injection, no core changes.
```sh
scratch=$(mktemp -d)
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
godot --headless --path . --script res://tests/economy/test_economy.gd -- --test-memory
godot --headless --path . --script res://tests/economy/test_economy.gd -- --test-memory seed
godot --headless --path . --script res://tests/economy/test_economy.gd -- --test-memory check
rm -rf "$scratch"
```
Integrate all three phases into shared harness after Stage B review; parse scan covers systems and tests, and catalogue preload compiles authored content. New suite is not automatically executed by existing CI until Worker 06 adds it. Check process exit codes and engine errors. Test scope: pricing, eligibility, insufficient funds, unknown items, stale request, duplicate/conflicting requests, repeatable and unique IDs, Story rewards, copied queries, restart, staging failure and safe retry. Company callback is a fixture, not integrated company behavior.

## Integrated Stage B construction (Worker 06)
Use the shared trusted composition root, not a caller-supplied UI flag:
```gdscript
const Services = preload("res://systems/services/employee_services.gd")
var services := Services.create(GameState)
var companies = services.company
var economy = services.economy
var listings = economy.list_items("company")
# On intentional purchase generate a stable request ID once; reuse on retry.
# economy.purchase(item_id, vendor, request_id)
```
The factory captures the company service in a callable that evaluates
can_access_company_shop_in_snapshot(snapshot) against the exact purchase
snapshot (a defensive copy), without reading GameState again. Only boolean
true authorizes. The low-level constructor remains fail-closed without a valid
callback; use the factory in production. Hidden vendor requirements remain
only key ownership and verified rule, not employment. Browser uses
can_access_vendor and list_items before rendering, and purchase rechecks for
new requests. Receipt replay does not grant a new item or authorize browsing.
The shared headless harness now runs all economy phases plus integrated Stage B.
