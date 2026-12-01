class_name StoryRunner
extends RefCounted
## Gameplay-agnostic interpreter for a closed set of data-only operations.
## Return dictionaries distinguish invalid content from a valid false condition.

const Instance = preload("res://systems/story/story_instance.gd")
const MAX_CONDITION_DEPTH: int = 32

var instance: Instance
var _game_state: Object
var _executing: bool = false


func _init(active_instance: Instance, game_state: Object) -> void:
	instance = active_instance
	_game_state = game_state


## Result: {ok: bool, value: bool, error: String}. No mutations.
func evaluate_condition(condition: Variant) -> Dictionary:
	var error := _context_error()
	if not error.is_empty():
		return _failure(error)
	return _evaluate(condition, 0)


## Result: {ok: bool, error: String, value: bool}. Actions are synchronous.
func execute_action(action: Variant) -> Dictionary:
	var error := _context_error()
	if not error.is_empty():
		return _failure(error)
	if instance.completed:
		return _failure("Story is already completed.")
	if _executing:
		return _failure("Reentrant Story action is not allowed.")
	_executing = true
	var result := _execute(action)
	_executing = false
	return result


## Sequential, fail-fast execution. Earlier successes are not rolled back.
## Result also includes applied (number of successful actions).
func execute_actions(actions: Array) -> Dictionary:
	var applied := 0
	for action in actions:
		var result := execute_action(action)
		if not result.ok:
			result.error = "Action %d: %s" % [applied, result.error]
			result["applied"] = applied
			return result
		applied += 1
	var success := _success()
	success["applied"] = applied
	return success


## Record a choice ID in order; rendering and branching remain in the module.
func record_choice(choice_id: String) -> Dictionary:
	var error := _context_error()
	if not error.is_empty():
		return _failure(error)
	if instance.completed or _executing:
		return _failure("Cannot record a choice during an action or after completion.")
	if choice_id.strip_edges().is_empty():
		return _failure("Choice ID must be a non-empty string.")
	instance.choices.append(choice_id)
	return _success()


func _evaluate(raw: Variant, depth: int) -> Dictionary:
	if depth >= MAX_CONDITION_DEPTH:
		return _failure("Condition nesting limit exceeded.")
	if not raw is Dictionary:
		return _failure("Condition must be a dictionary.")
	var data: Dictionary = raw
	if not _has_text(data, "type"):
		return _failure("Condition requires a non-empty type.")
	match data["type"]:
		"has_item":
			if not _has_text(data, "item_id"):
				return _failure("has_item requires item_id.")
			return _success(_game_state.call("has_item", data["item_id"]))
		"has_discovered_rule":
			if not _has_text(data, "rule_id") or not _valid_story_id(data):
				return _failure("has_discovered_rule requires rule_id and a valid optional story_id.")
			return _success(_game_state.call("has_rule", data.get("story_id", instance.story_id), data["rule_id"]))
		"flag_equals":
			if not _has_text(data, "flag") or not data.has("value") or not _is_flag_value(data["value"]):
				return _failure("flag_equals requires flag and a scalar value.")
			var key: String = data["flag"]
			if not instance.flags.has(key):
				return _success(false)
			var stored: Variant = instance.flags[key]
			var expected: Variant = data["value"]
			return _success(typeof(stored) == typeof(expected) and stored == expected)
		"objective_completed":
			if not _has_text(data, "objective_id"):
				return _failure("objective_completed requires objective_id.")
			return _success(instance.is_objective_completed(data["objective_id"]))
		"and", "or":
			var children: Variant = data.get("conditions")
			if not children is Array or children.is_empty():
				return _failure("Logical conditions require a non-empty conditions array.")
			var is_and: bool = data["type"] == "and"
			var value: bool = is_and
			# Evaluate every child so malformed content cannot hide behind a true OR/false AND.
			for index in range(children.size()):
				var child := _evaluate(children[index], depth + 1)
				if not child.ok:
					return _failure("Condition %d: %s" % [index, child.error])
				if is_and:
					value = value and child.value
				else:
					value = value or child.value
			return _success(value)
		_:
			return _failure("Unknown condition type: %s" % data["type"])


func _execute(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return _failure("Action must be a dictionary.")
	var data: Dictionary = raw
	if not _has_text(data, "type"):
		return _failure("Action requires a non-empty type.")
	match data["type"]:
		"set_flag":
			if not _has_text(data, "flag") or not data.has("value") or not _is_flag_value(data["value"]):
				return _failure("set_flag requires flag and a scalar value.")
			instance.flags[data["flag"]] = data["value"]
		"give_item":
			if not _has_text(data, "item_id") or not _has_text(data, "display_name") or not data.get("metadata", {}) is Dictionary:
				return _failure("give_item requires item_id, display_name and optional dictionary metadata.")
			_game_state.call("add_item", data["item_id"], data["display_name"], data.get("metadata", {}))
		"discover_rule":
			if not _has_text(data, "rule_id") or not _has_text(data, "text") or not _valid_story_id(data):
				return _failure("discover_rule requires rule_id, text and a valid optional story_id.")
			_game_state.call("discover_rule", data.get("story_id", instance.story_id), data["rule_id"], data["text"])
		"record_event":
			if not _has_text(data, "event_type") or not data.get("payload", {}) is Dictionary:
				return _failure("record_event requires event_type and optional dictionary payload.")
			_game_state.call("record_event", data["event_type"], data.get("payload", {}))
		"complete_objective":
			if not _has_text(data, "objective_id"):
				return _failure("complete_objective requires objective_id.")
			var objective_id: String = data["objective_id"]
			if not instance.is_objective_completed(objective_id):
				instance.objectives[objective_id] = true
				var payload := _story_payload()
				payload["objective_id"] = objective_id
				_game_state.call("record_event", "story_objective_completed", payload)
		"end_story":
			if not _has_text(data, "outcome"):
				return _failure("end_story requires outcome.")
			instance.outcome = data["outcome"]
			instance.completed = true
			var payload := _story_payload()
			payload["outcome"] = instance.outcome
			payload["flags"] = instance.flags.duplicate(true)
			payload["choices"] = instance.choices.duplicate()
			_game_state.call("record_event", "story_completed", payload)
		_:
			return _failure("Unknown action type: %s" % data["type"])
	return _success()


func _story_payload() -> Dictionary:
	var payload := {"story_id": instance.story_id}
	if not instance.instance_id.is_empty():
		payload["instance_id"] = instance.instance_id
	return payload


func _context_error() -> String:
	if instance == null or instance.definition == null or instance.story_id.strip_edges().is_empty():
		return "Story instance requires a definition with a non-empty story_id."
	if not is_instance_valid(_game_state):
		return "GameState dependency is missing."
	for method in ["has_item", "has_rule", "add_item", "discover_rule", "record_event"]:
		if not _game_state.has_method(method):
			return "GameState dependency is missing method: %s" % method
	return ""


func _valid_story_id(data: Dictionary) -> bool:
	return not data.has("story_id") or _has_text(data, "story_id")


static func _has_text(data: Dictionary, key: String) -> bool:
	var value: Variant = data.get(key)
	return value is String and not value.strip_edges().is_empty()


static func _is_flag_value(value: Variant) -> bool:
	return typeof(value) in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]


static func _success(value: bool = true) -> Dictionary:
	return {"ok": true, "value": value, "error": ""}


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "value": false, "error": message}
