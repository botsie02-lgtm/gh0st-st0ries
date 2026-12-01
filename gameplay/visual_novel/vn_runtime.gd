extends RefCounted
## Local presentation runtime; replace this adapter with shared StoryRunner later.

var _definition: Dictionary = {}
var _state: Object
var _node_id: String = ""
var _flags: Dictionary = {}
var _finished: bool = false
var _abandoned: bool = false


func start(definition: Dictionary, state: Object) -> bool:
	if not _valid_definition(definition) or not is_instance_valid(state):
		return false
	for method in ["has_item", "has_rule", "add_item", "discover_rule", "record_event"]:
		if not state.has_method(method):
			return false
	_definition = definition.duplicate(true)
	_state = state
	_node_id = str(_definition["start"])
	_flags.clear()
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
	return _flags.duplicate(true)


func is_finished() -> bool:
	return _finished


func available_choices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _finished or _abandoned:
		return result
	for choice in current_node().get("choices", []):
		var item := str(choice.get("requires_item", ""))
		var flag := str(choice.get("requires_flag", ""))
		if not item.is_empty() and not _state.call("has_item", item):
			continue
		if not flag.is_empty() and not _flags.get(flag, false):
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
	_flags.merge(choice.get("set_flags", {}), true)
	_node_id = str(choice["next"])
	return true


func abandon() -> void:
	if _finished or _abandoned or _node_id.is_empty():
		return
	_abandoned = true
	_state.call("record_event", "story_abandoned", {
		"story_id": story_id(), "flags": flags()
	})


func _finish(outcome: Dictionary) -> bool:
	# Set the guard before shared-state signals can fire. No reward on abort.
	_finished = true
	for rule in outcome.get("discoveries", []):
		var id := str(rule["id"])
		if not _state.call("has_rule", story_id(), id):
			_state.call("discover_rule", story_id(), id, str(rule["text"]))
	for item in outcome.get("items", []):
		var id := str(item["id"])
		if not _state.call("has_item", id):
			_state.call("add_item", id, str(item["name"]), {
				"source_story": story_id(), "prototype": true
			})
	_state.call("record_event", "story_completed", {
		"story_id": story_id(), "outcome": str(outcome["id"]), "flags": flags()
	})
	return true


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
