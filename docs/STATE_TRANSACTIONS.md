# State transactions — Wave 02 Stage A

GameState is the sole local persistence boundary. Schema 2 adds revision, extensions
and inventory instance_id. No domain service or UI is implemented here.

## Public contract

- get_transaction_snapshot() -> Dictionary: deep copies of employee, inventory,
  extensions, discoveries, plus revision (int). No history in the snapshot.
- new_item_instance_id() -> String: opaque random 128-bit hex ID for a proposed item.
  Generate once per proposed acquisition; retain it when retrying a request.
- commit_transaction(expected_revision: int, patch: Dictionary, event_type: String,
  payload: Dictionary = {}) -> Dictionary: always {ok: bool, error: String,
  revision: int}. On success error is empty and revision is the committed revision.
  On failure error is stale_revision, invalid_patch, revision_exhausted or
  save_failed; revision is current. last_save_error holds the underlying Godot
  Error for a persistence attempt. Validation failures do not change it.

Call synchronously on the main thread. Read snapshot, check domain eligibility,
construct candidate, then commit using the captured revision. On stale_revision,
read again and revalidate; do not blindly retry a stale patch. Domain request IDs
and deduplication belong in the appropriate namespace and must be checked and
written in the same transaction. No automatic retry or network support.

Patch keys: employee (full dictionary replacement), inventory (full array
replacement), extensions (merge by top-level namespace; each supplied dictionary
replaces that namespace), discoveries (optional full replacement for atomic
discovery with other changes). Omitted keys are untouched. Empty patch records
one event; unknown keys, including history/revision, are rejected.
Employee must retain all foundation fields with correct types; money must be
an int in 0..9007199254740991 (whole prototype dollars, not cents). Clearance is
an int in the JSON exact integer range; strings retain their existing types.
JSON values must use finite numbers, string keys, arrays, dictionaries, booleans
or null, with maximum nesting depth 64. Namespaces are nonempty strings mapped
to dictionaries; known names economy, company, residence, browser are not
pre-seeded. Read absent sections with get("namespace", {}). Unknown valid
namespaces survive migration, commits, saves and reload. No implicit deep merge.

Inventory records require nonempty string id (definition), name, instance_id and
dictionary metadata. instance_id must be unique across all owned records.
Retain existing instance_id when editing/placing items. Definition IDs are unique
by default; repeatable records sharing a definition must all set metadata.unique
to false. No external uniqueness or entitlement enforcement: domain services own
price, ownership, placement, access, request IDs and eligibility.

Example generic service operation (not an implemented gameplay feature):

```gdscript
var snapshot := GameState.get_transaction_snapshot()
if snapshot.employee.money < 25:
    return {"ok": false, "error": "insufficient_funds"}
var instance_id := GameState.new_item_instance_id()
snapshot.employee.money -= 25
snapshot.inventory.append({
    "id": "ITEM-EXAMPLE", "name": "Example",
    "metadata": {"unique": false}, "instance_id": instance_id
})
var economy: Dictionary = snapshot.extensions.get("economy", {})
economy["last_example"] = instance_id
var result := GameState.commit_transaction(snapshot.revision, {
    "employee": snapshot.employee,
    "inventory": snapshot.inventory,
    "extensions": {"economy": economy}
}, "example_acquired", {"instance_id": instance_id})
return result
```

For housing retain inventory ownership and store placement by instance_id in
residence. For company update employer/money and company entitlement together.
Browser stores its own data and delegates purchases to economy. Core does not
interpret domain fields. Discoveries use the existing story -> rule -> {text,
verified} shape. Services must not mutate live public containers.

## Migration and compatibility

Schema 0/1 is read using existing tolerant normalization; missing instance IDs
are generated deterministically from employee ID, original record index and
definition ID, collision checked. Existing valid IDs are preserved. Duplicate
legacy unique definitions retain the first compatible record as in Wave 01.
Malformed records are repaired/skipped, negative legacy money becomes zero.
Migration writes schema 2 without appending a career event; if writing fails,
loaded data remains available and last_save_error reports failure.
JSON reload normalizes known integral employee fields and revision to int.
Other namespace numbers may parse as float: domain services must normalize and
validate their own integer fields before use. IDs are strings.
Future versions are protected from writes, as in Wave 01.

Existing signatures and definition-based has_item/has_rule remain. Legacy
set_employer, update_employee, add_item, discover_rule and record_event use
transactions internally; duplicate unique rewards and identical discoveries
remain no-ops. Legacy void methods cannot return transaction failures; check
last_save_error for disk failures, prefer the transaction API for new work.
The public containers remain for compatibility, not as mutation APIs. Explicit
save_game advances revision on success but does not append history or emit a
signal; direct edits bypass rollback and stale checking until explicitly saved.
Reset and reload invalidate snapshots within the same instance; revisions are
not globally unique across processes or independent profiles.

## Persistence and failure

Validate and deep-copy the candidate before writing. Append one event (type,
payload, unix_time) and increment revision exactly once. Persist the whole
candidate once using SaveStore's staging/backup protocol. Publish only after
successful write, then emit state_changed once. Detached State.new() is memory
only, even without entering the tree; no file is opened. A failed commit keeps
employee, inventory, extensions, discoveries, history and revision unchanged,
and emits no signal. Staging failure leaves primary intact; if final rename
fails after rotation, try restoring the old primary; otherwise previous
generation remains recoverable from .bak. Uncommitted .tmp is never loaded.
Power-loss durability and multi-process locking are not guaranteed. Backup
recovery can roll back to the previous revision; never persist a snapshot
revision for use across restarts. Domain-level idempotency is not automatic.

## Fixtures / CI

Use the existing Linux headless harness (bash tests/run_headless.sh) with
GODOT_BIN pointing to Godot 4.7.x. It runs all Wave 01 suites and these commands
in disposable XDG directories:

```sh
godot --headless --path . --script res://tests/persistence/transaction_test.gd -- --test-memory
godot --headless --path . --script res://tests/persistence/transaction_test.gd -- --transaction-test seed
godot --headless --path . --script res://tests/persistence/transaction_test.gd -- --transaction-test check
```

Disk seed/check use user://transaction_test_profile.json, never the normal
profile. Seed writes schema 1 fixture then commits a multi-section change;
check runs in another process, verifies migration and stable IDs, simulates
staging failure, verifies no publication, retries and cleans up. Memory fixture
checks stale/invalid patches, deep-copy isolation, one event/signal, unique
instance IDs and legacy revision behavior. The harness checks production
profile isolation and scans engine error output.

No economy/company/residence/browser logic, online authority or multi-action
Story rollback is included. Stage B must await Worker 06 integration and CI.
