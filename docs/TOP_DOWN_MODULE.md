# Top-down exploration module

Worker 05 / milestone 0.0.1. The existing terminal deployment path remains `res://gameplay/top_down/test_story.tscn`. No project input actions or autoload changes are required.

## Responsibilities

| File | Responsibility |
| --- | --- |
| `grid_movement.gd` | Pure cardinal grid movement, bounds, obstacle/target collision and proximity selection. |
| `exploration_controller.gd` | Keyboard/touch input, step repeat, room routing, interaction signals, feedback UI. |
| `exploration_board.gd` | Original geometric 16-pixel tiles and actors; scales the room to available space. |
| `storage_layout.gd` | Authored GS-TEST-001 rooms and interactable positions. |
| `test_story.gd` | Story-specific text, shared GameState calls, outcome and terminal return. |
| `tests/smoke.tscn` | Headless smoke scene for grid and Story integration. |

## Authoring another Story

Create a Control scene with a script that preloads the controller. Instantiate it, call `configure(rooms, starting_room, starting_cell, title)`, connect `target_interacted(id)` and `return_requested`, then add it to the tree and anchor it to the available viewport. Set initial status/feedback after adding it. The optional `room_changed(room_id)` signal supports ambient or local logic. Keep rewards, dialogue and terminal routing in the Story adapter or future shared Story runtime; do not copy the controller.

Rooms are a Dictionary keyed by stable room IDs. Each room contains a display `name`, rectangular `rows` (array of strings; `.` walkable, `#` wall, `C` crate; all other symbols blocked), and `targets` (array of dictionaries). A target needs a globally unique Story-local string `id`, grid `cell` (Vector2i, zero-based x/y), and `label`. Optional `kind` controls its icon (npc/document/item/door/exit); `solid` defaults true. Targets with a `destination` room ID and `spawn` Vector2i route internally instead of emitting target_interacted. Place all targets on floor tiles and ensure each has a reachable adjacent tile. Door spawns must be walkable and unoccupied. The controller rejects invalid spawn cells; authors are responsible for rectangular, well-formed room data.

```gdscript
var rooms := {
    "office": {
        "name": "Office",
        "rows": ["#####", "#...#", "#...#", "#####"],
        "targets": [
            {"id": "note", "kind": "document", "cell": Vector2i(3, 1),
                "label": "Read the note"}
        ]
    }
}
var controller = preload("res://gameplay/top_down/exploration_controller.gd").new()
controller.configure(rooms, "office", Vector2i(1, 2), "FIELD DEPLOYMENT")
controller.target_interacted.connect(_on_target)
controller.return_requested.connect(_on_return)
add_child(controller)
controller.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
```

Use `set_target_enabled(id, false)` to remove collected items from rendering, collision and interaction. It may be called before adding the controller to the tree. `try_step(direction)`, `enter_room(id, spawn)` and `interact_nearby()` return success booleans and can be used by tests or scripted sequences. `set_status(message)` and `show_feedback(message)` are presentation only. Room position and disabled targets are local to the scene and are not saved by the controller.

## GS-TEST-001

Receiving starts at (2,8), contains a night clerk, lighting memo, storage door and terminal exit. Bay 03 contains crates, a return door and the brass key. Approach orthogonally adjacent to an object; the highlighted target takes priority if in front, otherwise the first authored nearby target is used. Diagonal steps are rejected. Move with WASD or arrows, interact using E, Enter, Space, or the on-screen button. The visible directional buttons accept taps and holds via normal Godot touch-to-mouse emulation; the module does not require project input-map changes.

Reading the memo discovers the existing RULE-01; recovering the existing ITEM-TEST-KEY also discovers it if needed, preserving the original shortcut. Both writes use existing GameState APIs and are guarded by has_item/has_rule. No new progression schema. Item pickup is unique per current employee inventory; revisiting an already recovered key does not create another copy. The objective is complete when both are present. Completion/abandonment is recorded on successful return to the existing boot scene; the header button remains available as a fallback.

## Testing

Run from the repository root with Godot 4.7.x:

```sh
godot --headless --path . --editor --import
godot --headless --path . res://gameplay/top_down/tests/smoke.tscn
```

Run the smoke scene on a fresh isolated employee profile, especially after save persistence is integrated (e.g. separate XDG_DATA_HOME on Linux). It deliberately changes shared test state and exits with a nonzero code on failure. The smoke scene covers grid rules, invalid room/spawn rejection, proximity, NPC/memo/item interaction, room routing and duplicate prevention. It uses direct controller calls rather than OS input simulation.

Manual acceptance: launch the project, deploy from Assignments, walk into walls/crates, speak to the clerk, read the memo, enter storage, collect the key, return through receiving and interact with the exit. Confirm Inventory shows Unregistered Brass Key and Archive contains GS-TEST-001/RULE-01. Redeploy to check the key stays absent. Also try the abort button on a fresh profile, verify history, and verify touch tap/hold/release on a device. Test keyboard interaction separately.

## Scope and limitations

Placeholder geometric art and text are not canon. Grid steps are instant (no animation/interpolation). Single-touch direction buttons rely on the default touch-to-mouse emulation; no multitouch gesture support or camera scrolling. Room layouts are small, in-memory authored dictionaries rather than TileMapLayer assets. No combat, dynamic NPC movement, multiplayer, independent disk saves, or integration with the concurrently developed Story runtime. The return scene and GameState remain owned by their respective workers.

Runtime verification: Godot was unavailable in the implementation environment. Smoke tests are supplied but have not been executed there; desktop/mobile playtest and engine parse/import are pending.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.
