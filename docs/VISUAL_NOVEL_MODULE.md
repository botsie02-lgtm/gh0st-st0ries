# Visual Novel Module — Worker 03

## Entry and integration

Scene: `res://gameplay/visual_novel/vn_story.tscn`

Employee terminal (Worker 04) should add GS-TEST-002 as a deployable assignment, record its normal `story_deployed` event, then call:

```gdscript
get_tree().change_scene_to_file("res://gameplay/visual_novel/vn_story.tscn")
```

The module returns to the existing foundation terminal at `res://scenes/boot/boot.tscn`. The exported `return_scene` can be overridden by future scene templates. No edits to the terminal, GameState, project settings, or top-down module are required for this PR. Run the VN scene directly with F6 until the terminal assignment is wired.

## Architecture

- `vn_story.tscn` / `vn_story.gd`: presentation and input only; scrollable layout, named speakers, narration, background and portrait textures, bordered dialogue, large click/touch buttons, choice buttons and report/return controls.
- `vn_runtime.gd`: RefCounted local data adapter. Loads a definition through `start(definition, state)`, exposes `current_node()`, `available_choices()`, `advance()`, `choose(index)`, `flags()`, `is_finished()`, `abandon()`. It has no scene or global dependencies. The UI injects the existing GameState autoload.
- `stories/unanswered_call.json`: authored prototype narrative, no bespoke story-specific GDScript.
- `art/`: original low-resolution SVG pixel placeholders, rendered nearest-neighbor. Not final art or canon.
- `tests/test_vn_runtime.gd`: headless regression script using an isolated instance of the existing GameState script; does not change the live employee.

To add another story, duplicate the scene and change its exported `story_file`; add art keys to the controller if necessary. Definitions are dictionaries with story_id, title, start node ID, and nodes keyed by ID. Each node has text, optional speaker, background and portrait keys, and exactly one of:

- next: next node ID;
- choices: array of label/next dictionaries; optional requires_item (GameState item ID), requires_flag (truthy local flag), and set_flags (dictionary). A choice node needs an unconditional fallback. Available choices are re-evaluated on selection. Index refers to the filtered array.
- outcome: id, optional discoveries (id/text), optional items (id/name).

Runtime validates basic shape and targets before starting. It does not yet enforce global reachability or termination for arbitrary author-created graphs. Conditions and flags are local for this run; flags are captured in history on completion or abandonment, not stored as a new global flag system. The local adapter is temporary, not a parallel persistent state store.

## Test Story: GS-TEST-002 — The Unanswered Call

An impossible call from coworker Mori's number has been ringing for eleven years. The employee can answer, investigate or ignore.

| Outcome ID | Route | Shared-state result |
| --- | --- | --- |
| answered | Answer, then file report | RULE-01 |
| line_traced | Investigate, trace wire | RULE-03 |
| cabinet_opened | Investigate, use ITEM-TEST-KEY | RULE-02 and ITEM-TEST-CALL-REGISTER |
| unanswered | Ignore | History only |

The key originates from GS-TEST-001, is read through GameState.has_item and is not consumed. A report commits discoveries and items using existing methods, with has_rule/has_item guards against duplicate rewards. Completion records story_completed with story_id, outcome and flags. An early return records story_abandoned once, without granting rewards; a completed run does not record abandonment. Foundation state survives scene changes in memory; save-to-disk is Worker 01's responsibility.

## Future StoryRunner integration (Worker 02)

Replace the local runtime behind the controller with an adapter to the shared StoryRunner. Translate next/choices/outcome into its definition schema and conditions/actions; move reward execution and outcome history to the shared runner at that point. Preserve the presentation-facing methods or adapt the controller; ensure there is only one owner for reward and completion events. No dependency on unmerged worker branches is introduced here.

## Verification

From the project root, with Godot 4.7.x on PATH:

```sh
godot --headless --path . --editor --import
godot --headless --path . --script res://gameplay/visual_novel/tests/test_vn_runtime.gd
```

The test script exits nonzero on failure. It covers all endings, key gating, local flags, real GameState reward methods, replay deduplication, invalid choices, abort and malformed targets. The authored JSON graph was separately traversed during implementation: 11 nodes, three reachable endings without key and four with key. Godot was unavailable in the implementation environment, so the GDScript suite and actual scene playback have not been executed.

Manual acceptance after Worker 04 wires the assignment:

1. Launch the terminal; deploy the VN without the key. Click/tap Continue and Investigate; verify the key choice is absent. Trace and file the report; return and inspect Archive for GS-TEST-002 RULE-03.
2. Deploy GS-TEST-001, recover ITEM-TEST-KEY and return. Deploy GS-TEST-002, investigate and use the key; file the report. Verify RULE-02 in Archive and the register page in Inventory; confirm the key remains.
3. Repeat the key route; verify no duplicate page or rule. Answer and ignore on separate runs; check career history outcomes (foundation Personnel shows count only).
4. Abort before filing; verify no new reward. Check mouse, touch, keyboard focus/activation and narrow viewport scrolling on a device. Confirm return to terminal and state survival across the scene change.

Export note: Godot exports may require a non-resource include filter for *.json; configure this in the eventual export preset (not in this worker's ownership). The scene is designed around foundation's 1280x720 canvas; actual device ergonomics and portrait layout need device testing. No audio, typewriter effects, or mid-story save/resume in this slice.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.
