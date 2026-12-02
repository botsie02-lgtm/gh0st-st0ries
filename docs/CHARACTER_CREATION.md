# Character creation and startup — Wave 03 Stage C

Approved base fbcb8bdaf33b4bbd1fdb021668024b9aae6198a6. Provisional opening copy; no canonical company identity chosen.

Startup is the only project main scene. It calls Onboarding.next_scene_path() read-only; fresh identity, active checkpoint, deferred, complete, legacy and invalid routing remain service-owned. Missing destinations show retry and direct terminal actions. Ordinary Story, dorm, browser and office returns continue to use boot.tscn.

Character creation uses fictional aliases, optional approved pronoun IDs, three stable appearance IDs, original front-facing idle atlas regions (16,0,16,24), nearest filtering and a larger preview. The scrollable interface has native keyboard focus, touch-height actions and a readable review before acceptance. Save and defer call the onboarding service; failure remains on the form with feedback, successful identity routes to the saved checkpoint, failed navigation offers retry without resaving. Opening theme is original scene-local CuePlayer audio, off by default, with music volume slider and explicit off; audio is optional, not persisted, and no gameplay information depends on it. The theme is a one-shot; toggle off/on to replay. Scaling follows terminal conventions and restores on exit.

The terminal shows identity and opening status; Resume calls resume() then next_scene_path(); legacy opt-in is explicit, retains prior career and opens identity. Completed profiles can visit the office; employed legacy profiles may also visit. Office owns intake and orientation access. Direct terminal employment remains available to preserve Wave 02. No new state/grants or changes to other workers' modules.

## Verification

From repository root with Godot 4.7:
```sh
GODOT_BIN=/path/to/godot bash tests/run_headless.sh
```
The existing terminal memory phase now invokes the isolated opening UI regression before resetting its memory-only fixture and executing the existing Wave 02 tests. Disk seed/replay phases unchanged. For just the terminal phase:
```sh
scratch=$(mktemp -d)
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
godot --headless --path . --editor --import -- --test-memory
godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn -- --test-memory
rm -rf "$scratch"
```
Tests exercise actual startup/terminal/creation/Route Zero/office transitions, preview regions and all three service preset saves, invalid name, write-blocked save rollback, defer and resume, complete, legacy opt-in and malformed record bypass. Stage B suites independently exercise actual narrative choices and disk failures. Worker 06 owns full end-to-end scene-driven final acceptance. No local Godot or screenshots available; inspect CI for actual result. Manual 320x568, 360x640, 640x360 and desktop layout, physical input, virtual keyboard, safe areas, audio listening, export inclusion and opening pacing remain required.
