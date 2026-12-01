extends SceneTree
## Run with Godot --headless --path . --script res://tests/story/test_story_runtime.gd

const Definition = preload("res://systems/story/story_definition.gd")
const Instance = preload("res://systems/story/story_instance.gd")
const Runner = preload("res://systems/story/story_runner.gd")
const State = preload("res://core/game_state.gd")

var failures: int = 0


func _initialize() -> void:
	# Use the actual foundation API on an isolated Node, not the live autoload.
	var state := State.new()
	var definition := Definition.new()
	definition.story_id = "GS-FIXTURE"
	definition.title = "The Silent Key"
	definition.classification = "TEST"
	definition.objective_ids.append("inspect")
	var active := Instance.new(definition, "run-1")
	var runner := Runner.new(active, state)
	var other := Runner.new(Instance.new(definition, "run-2"), state)

	_expect_false(runner.evaluate_condition({"type": "has_item", "item_id": "key"}), "missing item")
	_expect_false(runner.evaluate_condition({"type": "has_discovered_rule", "rule_id": "light"}), "missing rule")
	_expect_false(runner.evaluate_condition({"type": "flag_equals", "flag": "seen", "value": false}), "missing flag is not false")
	_expect_false(runner.evaluate_condition({"type": "objective_completed", "objective_id": "inspect"}), "initial objective")
	_check(runner.record_choice("inspect_key").ok, "choice accepted")
	_check(active.choices == ["inspect_key"], "choice history")

	var result := runner.execute_actions([
		{"type": "set_flag", "flag": "seen", "value": true},
		{"type": "give_item", "item_id": "key", "display_name": "Silent Key", "metadata": {"source_story": definition.story_id}},
		{"type": "discover_rule", "rule_id": "light", "text": "Keep the lights on."},
		{"type": "record_event", "event_type": "fixture_inspected", "payload": {"room": "lab"}},
		{"type": "complete_objective", "objective_id": "inspect"}
	])
	_check(result.ok and result.applied == 5, "all actions applied")
	_check(state.has_item("key") and state.has_rule("GS-FIXTURE", "light"), "actual shared GameState mutated")
	_check(state.inventory.size() == 1 and state.inventory[0].metadata.source_story == definition.story_id, "item metadata")
	_check(state.discoveries.get("GS-FIXTURE", {}).get("light", {}).get("text") == "Keep the lights on.", "rule text")
	_check(state.history.size() == 4, "item, rule, custom and objective events")
	_check(state.history.size() > 2 and state.history[2].type == "fixture_inspected" and state.history[2].payload.room == "lab", "custom event payload")

	_expect_true(runner.evaluate_condition({"type": "and", "conditions": [
		{"type": "has_item", "item_id": "key"},
		{"type": "has_discovered_rule", "rule_id": "light"},
		{"type": "or", "conditions": [
			{"type": "flag_equals", "flag": "seen", "value": false},
			{"type": "objective_completed", "objective_id": "inspect"}
		]}
	]}), "nested logical condition")
	_expect_true(runner.evaluate_condition({"type": "flag_equals", "flag": "seen", "value": true}), "flag true")
	_expect_false(runner.evaluate_condition({"type": "flag_equals", "flag": "seen", "value": 1}), "strict flag type")
	_expect_true(other.evaluate_condition({"type": "has_item", "item_id": "key"}), "shared inventory")
	_expect_true(other.evaluate_condition({"type": "has_discovered_rule", "story_id": "GS-FIXTURE", "rule_id": "light"}), "shared discoveries")
	_expect_false(other.evaluate_condition({"type": "flag_equals", "flag": "seen", "value": true}), "isolated flags")
	_expect_false(other.evaluate_condition({"type": "objective_completed", "objective_id": "inspect"}), "isolated objectives")
	_check(other.instance.choices.is_empty(), "isolated choices")

	_check(runner.execute_action({"type": "complete_objective", "objective_id": "inspect"}).ok and state.history.size() == 4, "objective completion idempotent")
	_expect_error(runner.evaluate_condition({"type": "and", "conditions": []}), "empty logical condition")
	_expect_error(runner.evaluate_condition({"type": "or", "conditions": [
		{"type": "has_item", "item_id": "key"}, {"type": "invalid"}
	]}), "invalid child not masked by OR")
	_expect_error(runner.evaluate_condition({"type": "flag_equals", "flag": "seen"}), "missing flag value")
	_expect_error(runner.evaluate_condition("not a dictionary"), "malformed condition")
	_expect_error(runner.execute_action({"type": "give_item", "item_id": "bad"}), "invalid item")
	_expect_error(runner.execute_action({"type": "discover_rule", "rule_id": "bad", "text": "x", "story_id": 5}), "invalid story ID")
	_expect_error(runner.execute_action({"type": "set_flag", "flag": "bad", "value": []}), "invalid flag value")
	_expect_error(runner.execute_action({"type": "eval", "code": "anything"}), "unknown action")
	_check(state.inventory.size() == 1 and state.history.size() == 4, "invalid actions do not mutate GameState")

	var partial := runner.execute_actions([
		{"type": "set_flag", "flag": "first", "value": 1},
		{"type": "invalid"},
		{"type": "set_flag", "flag": "last", "value": 1}
	])
	_check(not partial.ok and partial.applied == 1 and active.flags.has("first") and not active.flags.has("last"), "fail-fast batch")
	_check(runner.execute_action({"type": "end_story", "outcome": "ESCAPED"}).ok, "end Story")
	_check(active.completed and active.outcome == "ESCAPED" and not other.instance.completed, "completion isolated")
	_check(state.history.size() == 5 and state.history.back().type == "story_completed" and state.history.back().payload.outcome == "ESCAPED", "persistent outcome event")
	_expect_error(runner.execute_action({"type": "give_item", "item_id": "key", "display_name": "Key"}), "post-completion action")
	_expect_error(runner.record_choice("late"), "post-completion choice")
	_check(state.inventory.size() == 1 and state.history.size() == 5, "no post-completion mutations")
	_expect_true(runner.evaluate_condition({"type": "objective_completed", "objective_id": "inspect"}), "read after completion")

	state.free()
	_expect_error(other.evaluate_condition({"type": "has_item", "item_id": "key"}), "freed GameState")
	if failures == 0:
		print("Story runtime fixture: PASS")
	else:
		printerr("Story runtime fixture: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _check(passed: bool, label: String) -> void:
	if not passed:
		failures += 1
		printerr("FAIL: ", label)


func _expect_true(result: Dictionary, label: String) -> void:
	_check(result.ok and result.value, label)


func _expect_false(result: Dictionary, label: String) -> void:
	_check(result.ok and not result.value, label)


func _expect_error(result: Dictionary, label: String) -> void:
	_check(not result.ok and not result.error.is_empty(), label)
