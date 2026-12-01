# Story runtime — integration contract

The Story runtime is independent of scene trees, controls, dialogue, movement, and scene changes.
Every gameplay grammar calls the same runner with the existing GameState autoload.
No new autoload or changes to the existing prototype are required.

## Models

- `StoryDefinition` is an editor-inspectable Resource. Existing fields are preserved:
  `story_id`, `title`, `gameplay_mode`, `starting_scene`, `summary`, `risk_rating`, and
  `tags`. New fields are `classification` and optional `objective_ids`.
  Treat definitions as immutable during a run. Objective IDs seed incomplete
  objectives; additional objective IDs can be introduced at runtime.
- `StoryInstance` is a RefCounted object for one playthrough. It owns
  `flags`, `objectives` (ID to bool), `choices` (ordered choice IDs),
  `outcome`, and `completed`. It snapshots the story ID at construction.
  The optional instance ID is supplied by the caller; the runtime does not
  generate globally unique IDs. Do not share an instance between unrelated runs.
- `StoryRunner` is a RefCounted interpreter with an injected GameState
  dependency. Keep the same instance/runner across scene transitions if they
  represent the same playthrough. Starting a fresh run does not reset GameState.

## Integration (visual novel, top-down, terminal, etc.)

Use a saved StoryDefinition resource or construct one for prototyping:

```gdscript
const Definition = preload("res://systems/story/story_definition.gd")
const Instance = preload("res://systems/story/story_instance.gd")
const Runner = preload("res://systems/story/story_runner.gd")

var runner: Runner

func begin_story() -> void:
	var definition := Definition.new()
	definition.story_id = "GS-TEST-001"
	definition.title = "The Unregistered Key"
	definition.gameplay_mode = "top_down" # or visual_novel, etc.
	runner = Runner.new(Instance.new(definition), GameState)

func inspect_object() -> void:
	var result := runner.execute_actions([
		{"type": "discover_rule", "rule_id": "RULE-01", "text": "Keep the lights on."},
		{"type": "give_item", "item_id": "ITEM-TEST-KEY", "display_name": "Brass Key"},
		{"type": "complete_objective", "objective_id": "inspect"}
	])
	if not result.ok:
		push_warning(result.error)
		return
	# Update local visuals or dialogue here.
```

A visual novel could invoke the exact same inspect action list when a choice
is selected; call `runner.record_choice("inspect")` to record the choice ID.
A top-down scene invokes it on interact. Callers decide when to execute actions
(e.g. gate a one-off reward with an objective condition). Check `ok` before using
`value` from a condition:

```gdscript
var result := runner.evaluate_condition({
	"type": "and",
	"conditions": [
		{"type": "has_item", "item_id": "ITEM-TEST-KEY"},
		{"type": "objective_completed", "objective_id": "inspect"}
	]
})
if result.ok and result.value:
	var end_result := runner.execute_action({"type": "end_story", "outcome": "ESCAPED"})
	if end_result.ok:
		# Caller may now change scenes.
		pass
```

## Condition dictionary schema

All dictionaries use a string `type` discriminator. Required IDs/text are
non-empty strings. The optional story ID defaults to the current instance's ID.

| type | Fields | Meaning |
| --- | --- | --- |
| has_item | item_id | GameState.has_item |
| has_discovered_rule | rule_id, story_id? | GameState.has_rule |
| flag_equals | flag, value | Existing local flag matches by type and value |
| objective_completed | objective_id | Local objective is complete |
| and | conditions (non-empty array) | All nested conditions true |
| or | conditions (non-empty array) | Any nested condition true |

Flag values are null, bool, int, float, or String. Missing flags are false
even when compared to null; int and float are distinct. Unknown objectives
evaluate false. All logical children are evaluated, including those after a
decisive result, so malformed content fails closed. Nesting is capped at 32
levels, including the root.

## Action dictionary schema

| type | Fields | Effect |
| --- | --- | --- |
| set_flag | flag, value | Set local scalar flag |
| give_item | item_id, display_name, metadata? (Dictionary) | GameState.add_item |
| discover_rule | rule_id, text, story_id? | GameState.discover_rule |
| record_event | event_type, payload? (Dictionary) | GameState.record_event |
| complete_objective | objective_id | Mark local objective; record story_objective_completed once |
| end_story | outcome | Set local outcome and completed; record story_completed |

Objective and outcome history payloads include story_id and optional instance_id.
Completion means a terminal outcome (including failure or abandonment), not
necessarily success. Outcome strings are authored, not a fixed enum.
Custom event payloads and item metadata are passed to GameState as supplied;
include source IDs explicitly when useful. Use only save-compatible data in
metadata/payload; nested values are not schema-validated by this runtime.

## Results and lifecycle

- `evaluate_condition(condition)`: `{ok, value, error}`, no side effects.
- `execute_action(action)`: `{ok, value, error}`, value equals ok.
- `execute_actions(actions)`: same plus `applied`, the count of successful
  actions. Executes sequentially and stops on the first error. Prior actions
  stay applied; no rollback or transactional guarantees. An empty list is a no-op.
- `record_choice(choice_id)`: same result shape; appends an ID on success.

Invalid types, missing required fields, wrong field types, malformed nested
conditions, missing GameState, and unknown operation names return descriptive
errors. Extra dictionary keys are ignored. No expressions, arbitrary method
names, or scripts from content are executed. Callers should check results and
avoid continuing on errors. Conditions remain readable after completion;
actions and choices are rejected. Reentrant actions/choices on the same
runner during synchronous GameState callbacks are rejected.

GameState remains the authoritative shared state. GameState deduplicates unique item IDs by default and unchanged rules; repeatable items explicitly opt out. Only objective completion is explicitly idempotent. Do not assume
retries are safe. Do not write instance fields directly from gameplay; read
them for presentation and use the runner to change them.

Current scope is local/offline. The caller owns the active instance lifetime;
mid-Story save/resume, scene routing, authoritative online validation, and
transactional reward delivery are intentionally not implemented. World effects
use the foundation API and will benefit from the separate persistence worker.
GameState.record_event now autosaves and emits state_changed.

## Headless fixture

From the repository root, with Godot 4.7.x installed:

```sh
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/story/test_story_runtime.gd
```

Use your executable name (e.g. godot4) if different. The fixture instantiates
the actual GameState script separately from the live autoload, exercises every
action/condition, verifies shared state vs isolated playthroughs, and exits
nonzero on failure. It never loads or writes a save file on the foundation
branch. Future persistence changes should preserve the isolated test setup.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.
