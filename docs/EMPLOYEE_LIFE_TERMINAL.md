# Employee life terminal — Wave 02 Stage D (Worker 04)

Approved base: f2c41f72f9436de93d84bff4fc15d0475985dc89. All content provisional.

## Integration
Dashboard displays employee identity, employer, active employment, rank, scoped clearance (and legacy field clearance when different), balance, dorm status and three recent career events. Employment displays the company definition's offer and delegates acceptance to company.join_company() (no direct writes). Eligibility is rechecked by the service; repeated acceptance is idempotent, failures show a readable explanation. Existing employment disables the action. The company and economy composition root is Services.create(state), where state resolves /root/GameState. Housing uses Housing.new(state); inventory uses Inventory.list_owned/ownership/owns_instance. No parallel state or new grants.

Dorm entry requires company entitlement, scene availability and housing placement_status(). It rechecks on click; the dorm independently validates access. The public browser requires only a loadable scene; it handles vendor access and purchases itself. No secret links or eligibility clues in terminal navigation. All transitions share a guard and report load/change failures. Only Story deployments append the existing story_deployed event. Existing boot scene and scaling restoration are unchanged.

Inventory displays stable instance ID, definition ID, category if recorded, owner, placement availability and inline provenance/metadata. Placed items remain owned. Unknown definitions are never filtered; selection persists by instance identity. Committed signals refresh the visible page. Dashboard and personnel use committed balances. No new lore or gameplay.

## Tests
From repository root on Linux with Godot 4.7:
```sh
GODOT_BIN=/path/to/godot bash tests/run_headless.sh
```
The existing CI already invokes the expanded terminal_smoke scene in an isolated memory-only phase; no shared workflow changes required. To run just that phase:
```sh
scratch=$(mktemp -d)
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
godot --headless --path . --editor --import -- --test-memory
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --test-memory
rm -rf "$scratch"
```
Check both exit status and engine output (shared harness detects errors). Stage D tests fresh unemployed UI, denied/uninstalled destinations, public browser before employment, offer display, live balance-limit rejection, acceptance/replay, balance refresh, revoked entitlement, browser purchase and return, dorm entry/placement/return, stable instance/ownership/provenance and live placement refresh. Existing Wave 01 smoke and cross-Story disk seed/check/replay remain. Test uses real scene transitions and service calls, not physical input. No production profile is used.

## Remaining QA
No local Godot executable or screenshots available during authoring. CI is authoritative for headless execution; inspect PR checks at the final head. Manual keyboard/touch, viewport wrapping (320x568, 360x640, 390x844, 640x360, desktop), rotation, safe areas and export resource inclusion remain separate gates. Worker 06 owns final integration and full acceptance. No main merge.

## Wave 03 Stage C

Boot remains the direct terminal scene. Dashboard and Personnel project the saved identity, optional pronouns and appearance ID, plus onboarding status separately from employment. Dashboard resumes incomplete checkpoints using Onboarding.resume() and next_scene_path(), offers voluntary opt_in() for progressed legacy employees, and allows completed profiles (including employed legacy profiles) to visit the office. A deferred intake or orientation is resumed through the checkpoint, not the office visit shortcut. Invalid state is read-only for opening actions; all Wave 02 features remain available. No additional grants or authorization predicates replace the domain services. See CHARACTER_CREATION.md for startup and opening UI tests.
