extends Node

signal state_changed

var employee := {
	"id": "TEST-0001",
	"name": "Test Employee",
	"status": "ACTIVE",
	"employer": "Unassigned",
	"clearance": 0,
	"money": 0
}

var inventory: Array[Dictionary] = []
var discoveries: Dictionary = {}
var history: Array[Dictionary] = []

func _ready() -> void:
	if history.is_empty():
		record_event("account_initialized", {"note": "Foundation save state created."})

func set_employer(employer_name: String) -> void:
	employee.employer = employer_name
	record_event("employment_changed", {"employer": employer_name})
	state_changed.emit()

func add_item(item_id: String, display_name: String, metadata: Dictionary = {}) -> void:
	inventory.append({
		"id": item_id,
		"name": display_name,
		"metadata": metadata.duplicate(true)
	})
	record_event("item_acquired", {"item_id": item_id, "name": display_name})
	state_changed.emit()

func discover_rule(story_id: String, rule_id: String, text: String) -> void:
	if not discoveries.has(story_id):
		discoveries[story_id] = {}
	discoveries[story_id][rule_id] = {
		"text": text,
		"verified": true
	}
	record_event("rule_discovered", {"story_id": story_id, "rule_id": rule_id})
	state_changed.emit()

func record_event(event_type: String, payload: Dictionary = {}) -> void:
	history.append({
		"type": event_type,
		"payload": payload.duplicate(true),
		"unix_time": Time.get_unix_time_from_system()
	})

func has_item(item_id: String) -> bool:
	for item in inventory:
		if item.get("id") == item_id:
			return true
	return false

func has_rule(story_id: String, rule_id: String) -> bool:
	return discoveries.has(story_id) and discoveries[story_id].has(rule_id)
