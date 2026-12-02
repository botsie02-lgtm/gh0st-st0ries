# Onboarding state — Wave 03 Stage A

Use the existing GameState autoload or detached State fixture. No schema change,
new autoload, scene load, company mutation, or narrative content.

```gdscript
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
var onboarding := Onboarding.new(GameState)
var status := onboarding.get_status()
var result := onboarding.save_identity("Fictional alias", "they/them", "PLAYER-02")
if result.ok:
    # Caller owns navigation.
    get_tree().change_scene_to_file(onboarding.next_scene_path())
```

## APIs (synchronous, main thread)

All mutations return {ok: bool, error: String, revision: int}. Successful
idempotent replay returns current revision without a save, history event or
signal. Core errors propagate unchanged (stale_revision, invalid_patch,
revision_exhausted, save_failed). Retry the service method, not a stale patch.
On failure do not change scene or local committed phase; show a retryable error.
get_status() is a read-only detached dictionary with ok, error, revision,
phase, deferred, legacy, identity, observations. No history/event on read.

- save_identity(name: String, pronoun_id: String = "unspecified",
  appearance_id: String = "PLAYER-01"): trim alias, require 1–40 Unicode
  code points, reject interior C0/C1 controls. Optional empty pronoun maps to
  unspecified. Allowed she/her, he/him, they/them, unspecified. Presets:
  PLAYER-01, PLAYER-02, PLAYER-03. Atomically set employee.name and
  onboarding identity, advance identity to route_zero. No changes to ID,
  money, employment, inventory, discoveries or other namespaces.
  Exact normalized replay succeeds; different identity after completion fails.
- complete_step(step: String, observations: Dictionary = {}): step must be
  route_zero, intake or orientation, and match active phase. On route_zero only,
  allow boolean values for reflection, ticket, seat, timetable; store only true
  observations. Omitted/false means unobserved, never fabricate evidence.
  For other steps observations must be empty. Replays of completed steps
  are no-ops; route_zero replay must match the original canonical observations.
  Future step, conflicting evidence, unknown keys/types are rejected.
- defer(): mark current incomplete phase deferred, returning terminal path.
  Can be used at identity, route_zero, intake or orientation, including
  declining the employment offer. No phase reset.
- resume(): clear deferred flag; same checkpoint, no replay of completed
  steps. Repeated defer/resume do not append events.
- opt_in(): explicit optional legacy entry from terminal; creates identity
  checkpoint without changing career data. Replaying while at identity is
  a no-op. Does not reopen completed onboarding.
- next_scene_path() -> String: pure route selection, never loads a scene.
  Does not check scene existence (Stage B/C implement those paths).

## Stored data and ownership

Only extensions.onboarding is written (employee.name also on identity).
Record: {employee_id: String, phase: String, deferred: bool,
identity: {name, pronoun_id, appearance_id} or {}, observations: Dictionary}.
Unknown fields within the namespace are retained during transitions. The
record is scoped to the current employee ID; mismatched/malformed records
fail closed to terminal with status.ok=false and no writes. Do not repair
them by overwriting the namespace from UI. Identity and observations in
get_status() are detached copies. Appearance IDs are art manifest keys,
not demographics or legal identity. No age, address or real identity data.

When onboarding namespace is absent, untouched means exact core default
employee, empty inventory/discoveries/extensions, and no history other than
account_initialized. This conservative predicate intentionally bypasses
even a custom legacy name or unknown existing namespace. Revision by itself
is not progression. A progressed profile projects phase=complete, legacy=true,
identity={}, observations={}, deferred=false without rewriting anything.
Only explicit opt_in allows character creation for that profile. Legacy
routing preserves previous names and all career records.

| Phase | Route if not deferred | Operation to advance |
| --- | --- | --- |
| identity | res://ui/character_creation/character_creation.tscn | save_identity |
| route_zero | res://scenes/route_zero/route_zero.tscn | complete_step("route_zero", observations) |
| intake | res://scenes/office/starter_office.tscn | complete_step("intake") |
| orientation | res://scenes/office/starter_office.tscn | complete_step("orientation") after company join |
| complete | res://scenes/boot/boot.tscn | none |

Deferred and invalid/legacy status return boot. Office should route to
res://scenes/onboarding/intake.tscn on interaction; use phase to select
intake vs offer/orientation. Boot remains a direct return path and should
not redirect to startup automatically. Startup calls next_scene_path once;
terminal resume calls resume then next_scene_path on success. Legacy opt-in
is separate, voluntary. No mid-scene position/dialogue persistence.

Orientation requires CompanyService.new(GameState).is_employed_by() for
COMPANY-LOCAL-001, not employer display text. Intake can finish before join.
Onboarding never joins, grants stipend, changes balance or awards evidence
items/Story rules. If company join succeeds but orientation checkpoint save
fails, phase remains orientation; after restart the existing company service
reports employment and replay grants zero. Retry orientation checkpoint only.
Company service and onboarding checkpoints are separate atomic transactions.

Events: onboarding_opted_in, onboarding_identity_saved,
onboarding_step_completed (payload.step), onboarding_deferred,
onboarding_resumed. Domain errors: invalid_identity, legacy_opt_in_required,
invalid_transition, invalid_step, invalid_observations, observation_conflict,
onboarding_deferred, employment_required, employee_mismatch,
invalid_onboarding_state. No new event on validation failure or retry.

## Tests / integration

Run from repository root with Godot 4.7.x:
```sh
GODOT_BIN=/path/to/godot bash tests/onboarding/run_onboarding_tests.sh
```
Standalone runner imports resources and runs memory, seed and check phases
in separate processes with disposable XDG paths. The script requires
--test-memory and uses detached state with explicit onboarding_test_profile.json
and onboarding_legacy_test_profile.json for disk fixtures. The check phase
injects a staging write failure, reloads a committed join, retries the
checkpoint without double stipend, and verifies legacy bypass and no writes.
The runner checks engine errors and production profile isolation.

Worker 06 owns shared harness/workflow registration. Add these phases with
fresh data for memory and a shared fresh directory for seed/check:
```sh
godot --headless --path . --script res://tests/onboarding/onboarding_test.gd -- --test-memory
godot --headless --path . --script res://tests/onboarding/onboarding_test.gd -- --test-memory seed
godot --headless --path . --script res://tests/onboarding/onboarding_test.gd -- --test-memory check
```

No UI/scene or actual audiovisual tests in this foundation; startup integration
and full Wave 02 regression are Worker 06 gates. Core local backup protocol is
best-effort, not power-loss or multiplayer concurrency protection. Direct
public state edits bypass transaction guarantees. No automatic recovery of
malformed onboarding records, no post-creation identity editing, no canonical
lore decisions. Keep Stage B gated until integration verification.
