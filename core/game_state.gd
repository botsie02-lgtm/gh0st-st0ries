extends Node

signal state_changed

const SaveStore = preload("res://core/save_store.gd")
const DEFAULT_EMPLOYEE := {
	"id": "TEST-0001",
	"name": "Test Employee",
	"status": "ACTIVE",
	"employer": "Unassigned",
	"clearance": 0,
	"money": 0
}

var employee: Dictionary = DEFAULT_EMPLOYEE.duplicate(true)
var inventory: Array[Dictionary] = []
var discoveries: Dictionary = {}
var history: Array[Dictionary] = []
var last_save_error: Error = OK
var _save_path := "" # Detached GameState instances are memory-only by default.
var _writes_blocked := false

func _ready() -> void:
	# Only the actual autoload may open a disk profile.
	if get_parent() == get_tree().root and name == &"GameState":
		var args := OS.get_cmdline_user_args()
		if args.has("--persistence-test"):
			_save_path = SaveStore.TEST_PATH
		elif args.has("--integration-test"):
			_save_path = "user://integration_wave01_profile.json"
		elif not args.has("--test-memory") and not _is_test_entrypoint():
			_save_path = SaveStore.DEFAULT_PATH
	load_game()

func _is_test_entrypoint() -> bool:
	# Protect manual invocations of repository test scenes/scripts too.
	for arg in OS.get_cmdline_args():
		if arg.contains("/tests/") or arg.begins_with("tests/"):
			return true
	return false

func set_employer(employer_name: String) -> void:
	employee.employer = employer_name
	record_event("employment_changed", {"employer": employer_name})

## Use this for other career changes, rather than mutating the public dictionary.
func update_employee(fields: Dictionary) -> void:
	var merged := employee.duplicate(true)
	merged.merge(fields, true)
	employee = _normalize_employee(merged)
	record_event("employee_updated")

func add_item(item_id: String, display_name: String, metadata: Dictionary = {}) -> void:
	if item_id.is_empty() or _is_duplicate_item(item_id, metadata):
		return
	inventory.append({
		"id": item_id,
		"name": display_name,
		"metadata": metadata.duplicate(true)
	})
	record_event("item_acquired", {"item_id": item_id, "name": display_name})

func discover_rule(story_id: String, rule_id: String, text: String) -> void:
	if story_id.is_empty() or rule_id.is_empty():
		return
	if not discoveries.has(story_id):
		discoveries[story_id] = {}
	var rule := {"text": text, "verified": true}
	if discoveries[story_id].get(rule_id) == rule:
		return
	discoveries[story_id][rule_id] = rule
	record_event("rule_discovered", {"story_id": story_id, "rule_id": rule_id})

func record_event(event_type: String, payload: Dictionary = {}) -> void:
	_append_event(event_type, payload)
	save_game()
	state_changed.emit()

func has_item(item_id: String) -> bool:
	for item in inventory:
		if item.get("id") == item_id:
			return true
	return false

func has_rule(story_id: String, rule_id: String) -> bool:
	return discoveries.has(story_id) and discoveries[story_id].has(rule_id)

## Returns an Error code; failed writes leave in-memory progress intact.
func save_game() -> Error:
	if _save_path.is_empty():
		last_save_error = OK
		return OK
	if _writes_blocked:
		last_save_error = ERR_UNAVAILABLE
	else:
		last_save_error = SaveStore.write(_save_path, {
			"schema_version": SaveStore.VERSION,
			"employee": employee,
			"inventory": inventory,
			"discoveries": discoveries,
			"history": history
		})
	if last_save_error != OK:
		push_warning("GameState: local save failed (%s)." % error_string(last_save_error))
	return last_save_error

## Returns true for a loaded snapshot, false for a newly initialized profile.
func load_game() -> bool:
	_writes_blocked = false
	last_save_error = OK
	if _save_path.is_empty():
		_initialize_defaults()
		state_changed.emit()
		return false
	var result := SaveStore.read(_save_path)
	if result.status in ["missing", "invalid"]:
		var backup := SaveStore.read(_save_path + ".bak")
		if backup.status == "ok":
			push_warning("GameState: recovering previous local save.")
			result = backup
		elif backup.status in ["unsupported", "io_error"]:
			result = backup
	if result.status == "ok":
		_restore(result.data)
		state_changed.emit()
		return true
	# Future-version or unreadable files must not be overwritten by autosave.
	_writes_blocked = result.status in ["unsupported", "io_error"]
	if result.status != "missing":
		push_warning("GameState: save unavailable (%s); using defaults." % result.status)
	_initialize_defaults()
	if not _writes_blocked:
		save_game()
	else:
		last_save_error = ERR_UNAVAILABLE
	state_changed.emit()
	return false

## Destructive developer action for the current local profile only.
func reset_local_profile() -> Error:
	var error := OK if _save_path.is_empty() else SaveStore.clear(_save_path)
	if error != OK:
		last_save_error = error
		return error
	_writes_blocked = false
	_initialize_defaults()
	error = save_game()
	state_changed.emit()
	return error

func _initialize_defaults() -> void:
	employee = DEFAULT_EMPLOYEE.duplicate(true)
	inventory.clear()
	discoveries.clear()
	history.clear()
	_append_event("account_initialized", {"note": "Foundation save state created."})

func _append_event(event_type: String, payload: Dictionary) -> void:
	history.append({
		"type": event_type,
		"payload": payload.duplicate(true),
		"unix_time": Time.get_unix_time_from_system()
	})

# Schema 0 (unversioned or explicit zero) uses the same flat sections.
# Missing/invalid sections and entries are normalized independently.
func _restore(data: Dictionary) -> void:
	employee = _normalize_employee(data.get("employee"))
	inventory.clear()
	discoveries.clear()
	history.clear()

	var saved_items: Variant = data.get("inventory")
	if saved_items is Array:
		for entry in saved_items:
			if not entry is Dictionary:
				continue
			var item_id: Variant = entry.get("id")
			if not item_id is String or item_id.is_empty():
				continue
			var metadata := _dictionary_or_empty(entry.get("metadata"))
			if _is_duplicate_item(item_id, metadata):
				continue
			inventory.append({
				"id": item_id,
				"name": _string_or(entry.get("name"), item_id),
				"metadata": metadata
			})

	var saved_rules: Variant = data.get("discoveries")
	if saved_rules is Dictionary:
		for story_id in saved_rules:
			if not story_id is String or story_id.is_empty() or not saved_rules[story_id] is Dictionary:
				continue
			var rules: Dictionary = {}
			for rule_id in saved_rules[story_id]:
				var rule: Variant = saved_rules[story_id][rule_id]
				if not rule_id is String or rule_id.is_empty() or not rule is Dictionary:
					continue
				if not rule.get("text") is String:
					continue
				var verified: Variant = rule.get("verified", true)
				rules[rule_id] = {"text": rule.text, "verified": verified if verified is bool else false}
			if not rules.is_empty():
				discoveries[story_id] = rules

	var saved_history: Variant = data.get("history")
	if saved_history is Array:
		for event in saved_history:
			if not event is Dictionary or not event.get("type") is String:
				continue
			var timestamp: Variant = event.get("unix_time", 0)
			if not (timestamp is int or timestamp is float) or not is_finite(float(timestamp)):
				timestamp = 0
			history.append({
				"type": event.type,
				"payload": _dictionary_or_empty(event.get("payload")),
				"unix_time": float(timestamp)
			})

func _normalize_employee(raw: Variant) -> Dictionary:
	var normalized := DEFAULT_EMPLOYEE.duplicate(true)
	if not raw is Dictionary:
		return normalized
	# Preserve additional JSON fields for future employee attributes.
	normalized.merge(raw, true)
	for key in DEFAULT_EMPLOYEE:
		var value: Variant = normalized[key]
		var fallback: Variant = DEFAULT_EMPLOYEE[key]
		if fallback is String:
			normalized[key] = _string_or(value, fallback)
		else:
			# Godot's JSON parser represents numbers as floats.
			if (value is int or value is float) and is_finite(float(value)) and absf(float(value)) <= 9007199254740991.0 and float(value) == floor(float(value)):
				normalized[key] = int(value)
			else:
				normalized[key] = fallback
	return normalized

func _is_duplicate_item(item_id: String, metadata: Dictionary) -> bool:
	for item in inventory:
		if item.get("id") != item_id:
			continue
		# Existing prototype IDs are unique by default. Both records must
		# explicitly opt into repeatability to share an ID.
		if metadata.get("unique", true) != false or item.metadata.get("unique", true) != false:
			return true
	return false

func _dictionary_or_empty(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value.duplicate(true)
	return {}

func _string_or(value: Variant, fallback: String) -> String:
	return value if value is String else fallback
