extends RefCounted
## Presentation graph adapter; shared progression is owned by StoryRunner.
const Definition = preload("res://systems/story/story_definition.gd")
const Instance = preload("res://systems/story/story_instance.gd")
const Runner = preload("res://systems/story/story_runner.gd")

var _definition: Dictionary = {}
var _runner: Runner
var _node_id: String = ""
var _finished: bool = false
var _abandoned: bool = false


func start(definition: Dictionary, state: Object) -> bool:
	if not _valid_definition(definition) or not is_instance_valid(state):
		return false
	for method in ["has_item", "has_rule", "add_item", "discover_rule", "record_event"]:
		if not state.has_method(method):
			return false
	_definition = definition.duplicate(true)
	var authored := Definition.new()
	authored.story_id = str(definition["story_id"])
	authored.title = str(definition["title"])
	authored.gameplay_mode = "visual_novel"
	_runner = Runner.new(Instance.new(authored), state)
	_node_id = str(_definition["start"])
	_finished = false
	_abandoned = false
	return true


func current_node() -> Dictionary:
	if _node_id.is_empty():
		return {}
	return _definition["nodes"][_node_id].duplicate(true)


func story_id() -> String:
	return str(_definition.get("story_id", ""))


func story_title() -> String:
	return str(_definition.get("title", ""))


func flags() -> Dictionary:
	return _runner.instance.flags.duplicate(true) if _runner != null else {}


func is_finished() -> bool:
	return _finished


func available_choices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _finished or _abandoned:
		return result
	for choice in current_node().get("choices", []):
		var item := str(choice.get("requires_item", ""))
		var flag := str(choice.get("requires_flag", ""))
		if not item.is_empty() and not _has({"type": "has_item", "item_id": item}):
			continue
		if not flag.is_empty() and not _has({"type": "flag_equals", "flag": flag, "value": true}):
			continue
		result.append(choice)
	return result


func advance() -> bool:
	if _finished or _abandoned:
		return false
	var node := current_node()
	if node.has("outcome"):
		return _finish(node["outcome"])
	if not node.has("next"):
		return false
	_node_id = str(node["next"])
	return true


func choose(index: int) -> bool:
	var choices := available_choices()
	if index < 0 or index >= choices.size():
		return false
	var choice := choices[index]
	var actions: Array = []
	for flag in choice.get("set_flags", {}):
		actions.append({"type": "set_flag", "flag": flag, "value": choice["set_flags"][flag]})
	if not _runner.execute_actions(actions).ok or not _runner.record_choice(str(choice["next"])).ok:
		return false
	_node_id = str(choice["next"])
	return true


func abandon() -> void:
	if _finished or _abandoned or _node_id.is_empty():
		return
	_abandoned = true
	_runner.execute_action({"type": "record_event", "event_type": "story_abandoned", "payload": {
		"story_id": story_id(), "flags": flags()
	}})


func _finish(outcome: Dictionary) -> bool:
	# Guard against reentrant state_changed callbacks while committing the report.
	_finished = true
	var actions: Array = []
	for rule in outcome.get("discoveries", []):
		var id := str(rule["id"])
		if not _has({"type": "has_discovered_rule", "rule_id": id}):
			actions.append({"type": "discover_rule", "rule_id": id, "text": str(rule["text"])})
	for item in outcome.get("items", []):
		var id := str(item["id"])
		if not _has({"type": "has_item", "item_id": id}):
			actions.append({"type": "give_item", "item_id": id, "display_name": str(item["name"]), "metadata": {"source_story": story_id(), "prototype": true}})
	actions.append({"type": "end_story", "outcome": str(outcome["id"])})
	var result := _runner.execute_actions(actions)
	if not result.ok:
		_finished = false
		push_error(result.error)
		return false
	return true


func _has(condition: Dictionary) -> bool:
	var result := _runner.evaluate_condition(condition)
	if not result.ok:
		push_error(result.error)
	return result.ok and result.value


func _valid_definition(data: Dictionary) -> bool:
	if str(data.get("story_id", "")).is_empty() or str(data.get("title", "")).is_empty():
		return false
	var nodes: Variant = data.get("nodes")
	if not nodes is Dictionary or not nodes.has(data.get("start", "")):
		return false
	for id in nodes:
		var node: Variant = nodes[id]
		if not node is Dictionary or not node.get("text") is String:
			return false
		var modes: int = int(node.has("next")) + int(node.has("choices")) + int(node.has("outcome"))
		if modes != 1:
			return false
		if node.has("next") and not nodes.has(node["next"]):
			return false
		if node.has("choices"):
			var choices: Variant = node["choices"]
			if not choices is Array or choices.is_empty():
				return false
			var fallback := false
			for choice in choices:
				if not choice is Dictionary or not choice.get("label") is String:
					return false
				if not nodes.has(choice.get("next", "")) or not choice.get("set_flags", {}) is Dictionary:
					return false
				if not choice.has("requires_item") and not choice.has("requires_flag"):
					fallback = true
			if not fallback:
				return false
		if node.has("outcome"):
			var outcome: Variant = node["outcome"]
			if not outcome is Dictionary or str(outcome.get("id", "")).is_empty():
				return false
			for group in ["discoveries", "items"]:
				var entries: Variant = outcome.get(group, [])
				if not entries is Array:
					return false
				for entry in entries:
					var field := "text" if group == "discoveries" else "name"
					if not entry is Dictionary or str(entry.get("id", "")).is_empty() or not entry.get(field) is String:
						return false
	return true
