# Local employee persistence (Wave 01 reference)

> On Wave 02 and later, [STATE_TRANSACTIONS.md](STATE_TRANSACTIONS.md) supersedes this schema 1 reference. Current schema is 2; legacy mutators use revision-checked commits and failed commits do not publish candidate state. Use the current transaction contract for all new services. The recovery/test history below describes Wave 01, not the current mutation guarantees.

## Contract

GameState remains the existing autoload; there is no additional autoload, project
setting, UI dependency, network service or account authentication. It loads in
_ready() before the normal main scene. Existing callers of set_employer,
add_item, discover_rule, record_event, has_item and has_rule keep their signatures.

Every successful mutation through these methods writes synchronously before
emitting state_changed. Standalone history events now emit this signal too.
Repeated unique rewards and identical verified rules are no-ops (including
history); changed rule text replaces the current rule and records a new event.
The employee terminal and gameplay modules need no code changes to use this.

Use update_employee({"money": 100, "clearance": 1}) for other employee
updates; it records an employee_updated event and saves. The public employee,
inventory, discoveries and history containers remain readable for compatibility.
Do not mutate them directly: GDScript cannot intercept nested dictionary/array
changes. Legacy callers that must mutate them directly must call save_game()
explicitly afterward. Prefer new GameState mutation methods as the model grows.
There is no save-on-exit dependency.

save_game() returns an Error (OK on success); last_save_error exposes the most
recent save/reset failure. A failed disk write logs a warning and retains live
progress in memory, so callers may retry. Multiple simultaneous game processes
writing the same profile are not supported. There is no transaction spanning
multiple Story actions yet: each mutation is its own save.

## Disk format

Normal profile: `user://employee_profile.json`. Use Project > Open User Data
Folder in Godot to find the physical directory. This is one local employee,
not a real online account. The root is a versioned profile envelope; employee
and its career collections can later be moved into a distinct employee record
under an account without conflating account lifetime and employee lifetime.
Do not use the placeholder employee ID as a server/account identity.

Example (abbreviated):

```json
{
  "schema_version": 1,
  "employee": {
    "id": "TEST-0001",
    "name": "Test Employee",
    "status": "ACTIVE",
    "employer": "Unassigned",
    "clearance": 0,
    "money": 0
  },
  "inventory": [
    {"id": "ITEM-TEST-KEY", "name": "Unregistered Brass Key", "metadata": {"source_story": "GS-TEST-001"}}
  ],
  "discoveries": {
    "GS-TEST-001": {
      "RULE-01": {"text": "Keep the lights on.", "verified": true}
    }
  },
  "history": [
    {"type": "item_acquired", "payload": {"item_id": "ITEM-TEST-KEY"}, "unix_time": 1760000000.0}
  ]
}
```

Data must be JSON-compatible: string keys, strings, booleans, finite numbers,
null, arrays and dictionaries (not Nodes, Resources, Vector2, StringName, etc.).
JSON parsing produces numeric floats; known integral employee fields are
normalized back to integers. Use string IDs for exact large identifiers.
Additional employee fields and nested item metadata/history payloads survive
round trips if JSON-compatible. Unknown root fields and additional fields on
inventory/rule/event records are not part of this schema.

Items are unique by ID by default, matching the existing recovered artifact.
For repeatable items, explicitly pass {"unique": false} on every acquisition of
that ID. A unique record cannot share its ID with another record, even if the
new call requests repeatability. On migration the first compatible records win.
This is prototype uniqueness, not the eventual definition/instance model.
History is append-only through GameState's public mutation methods.

## Loading, recovery and migration

- A missing profile creates the foundation employee, empty inventory/archive,
  and one account_initialized history event (legacy event name), then saves.
- A malformed JSON file or invalid root/version tries the previous generation
  (.bak). If neither is valid, initializes and saves defaults. Corrupt primary
  bytes may be replaced; manually copy the file first if investigating damage.
- A valid backup is loaded if the primary is missing or invalid. The next
  successful mutation restores the primary without replacing the good backup
  with corrupt bytes.
- Writes stage a validated JSON document in .tmp, rotate a readable primary to
  .bak, then rename the temporary file to the primary in the same directory.
  If interrupted during rotation the backup is recoverable. Temporary files
  are not loaded. This is best-effort recovery, not a power-loss guarantee.
- Legacy flat snapshots without a schema_version (or explicit version 0) are
  accepted. Missing/incorrect employee fields default, malformed collection
  entries are skipped independently, unique items are deduplicated, and the
  next mutation saves schema 1. A valid empty history is not treated as a new
  employee. Future schema versions and unreadable files block autosaves to
  avoid downgrading or destroying them. Back up those files before resetting.
- load_game() returns true when a snapshot is restored, false when it falls
  back to defaults; it replaces in-memory state. Do not call it casually
  during gameplay.

## Reset and testing

Destructive developer reset: call `GameState.reset_local_profile()`.
It removes the active profile and recovery files, restores defaults and writes
a new save. It returns an Error. Do not bind it to production UI without
confirmation. No other user data is removed.

### Manual acceptance test (Godot 4.7.x)

1. Run the project, deploy from Assignments, walk to Bay 03 and interact with the key using E/Enter/Space or Interact. Return to the terminal.
2. Inventory must show Unregistered Brass Key; Archive must show RULE-01.
3. Stop the application completely and run it again. Open Inventory and
   Archive: both must still be present. Personnel should retain history.
4. Repeat the deployment and acquisition: inventory should still contain only
   one key and the archive only one rule.
5. Close the game, back up the primary and .bak files outside the user data
   folder, remove the backup and replace the primary with invalid JSON. Relaunch:
   the game must boot to defaults without a crash. Remove both files and repeat
   to test first launch. Restore your backups with the game closed if needed.

### Automated headless tests

From the repository root (replace godot with your Godot 4.7 executable):

```sh
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test seed
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test check
godot --headless --path . --script res://tests/persistence/persistence_test.gd -- --persistence-test suite
```

Run all three in order, stopping if any returns nonzero. The seed and check
commands intentionally use separate processes. The suite checks missing and
corrupt files, legacy/incomplete data, duplicate entries, backup recovery,
future-version write protection and reset. The mandatory --persistence-test
switch selects a separate user://persistence_test_profile.json (plus its
temporary/backup files), never the normal profile. Do not omit it. The suite
deletes only its test files on completion; seed resets them before a new run.

Runtime verification requires Godot. No cloud sync, encryption, anti-cheat,
authoritative economy, account management or multiplayer locking is included.
Local saves are editable and must never be treated as authoritative online.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.
