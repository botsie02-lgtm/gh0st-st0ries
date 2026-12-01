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
var extensions: Dictionary = {}
var revision: int = 0
const MAX_SAFE_INT := 9007199254740991
var last_save_error: Error = OK
var _save_path := "" # Detached GameState instances are memory-only by default.
var _writes_blocked := false

func _ready() -> void:
	# Only the actual autoload may open a disk profile.
	if get_parent() == get_tree().root and name == &"GameState":
		var args := OS.get_cmdline_user_args()
		if args.has("--persistence-test"):
			_save_path = SaveStore.TEST_PATH
		elif args.has("--transaction-test"):
			_save_path = SaveStore.TRANSACTION_TEST_PATH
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

func get_transaction_snapshot() -> Dictionary:
	return {
		"employee": employee.duplicate(true),
		"inventory": inventory.duplicate(true),
		"extensions": extensions.duplicate(true),
		"discoveries": discoveries.duplicate(true),
		"revision": revision
	}

## Generate an opaque ID for a proposed new inventory record.
func new_item_instance_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

## A patch replaces employee/inventory/discoveries and merges extension
## namespaces (each supplied namespace is replaced, not recursively merged).
func commit_transaction(expected_revision: int, patch: Dictionary, event_type: String, payload: Dictionary = {}) -> Dictionary:
	if expected_revision != revision:
		return _transaction_error("stale_revision")
	if revision >= MAX_SAFE_INT:
		return _transaction_error("revision_exhausted")
	if event_type.strip_edges().is_empty() or not SaveStore.is_json_value(patch) or not SaveStore.is_json_value(payload):
		return _transaction_error("invalid_patch")
	for key in patch:
		if key not in ["employee", "inventory", "extensions", "discoveries"]:
			return _transaction_error("invalid_patch")
	var candidate := get_transaction_snapshot()
	for key in ["employee", "inventory", "discoveries"]:
		if patch.has(key):
			candidate[key] = patch[key]
	if patch.has("extensions"):
		if not patch.extensions is Dictionary:
			return _transaction_error("invalid_patch")
		candidate.extensions.merge(patch.extensions, true)
	if not _valid_candidate(candidate):
		return _transaction_error("invalid_patch")
	candidate = candidate.duplicate(true)
	candidate["schema_version"] = SaveStore.VERSION
	candidate["revision"] = revision + 1
	candidate["history"] = history.duplicate(true)
	candidate.history.append(_event(event_type, payload))
	last_save_error = _write_candidate(candidate)
	if last_save_error != OK:
		push_warning("GameState: transaction save failed (%s)." % error_string(last_save_error))
		return _transaction_error("save_failed")
	# No live container or signal is touched before successful persistence.
	var committed_revision: int = candidate.revision
	employee = candidate.employee
	inventory.assign(candidate.inventory)
	extensions = candidate.extensions
	discoveries = candidate.discoveries
	history.assign(candidate.history)
	revision = committed_revision
	state_changed.emit()
	return {"ok": true, "error": "", "revision": committed_revision}

func _transaction_error(code: String) -> Dictionary:
	return {"ok": false, "error": code, "revision": revision}

func _valid_candidate(candidate: Dictionary) -> bool:
	if not SaveStore.is_json_value(candidate):
		return false
	if not candidate.employee is Dictionary or not candidate.inventory is Array or not candidate.extensions is Dictionary or not candidate.discoveries is Dictionary:
		return false
	for key in DEFAULT_EMPLOYEE:
		var value: Variant = candidate.employee.get(key)
		if DEFAULT_EMPLOYEE[key] is String:
			if not value is String:
				return false
		elif not value is int or value < -MAX_SAFE_INT or value > MAX_SAFE_INT:
			return false
	if candidate.employee.money < 0:
		return false
	var instances: Dictionary = {}
	var definitions: Dictionary = {}
	for item in candidate.inventory:
		if not item is Dictionary:
			return false
		for key in ["id", "name", "instance_id"]:
			if not item.get(key) is String or item[key].strip_edges().is_empty():
				return false
		if not item.get("metadata") is Dictionary:
			return false
		var unique: Variant = item.metadata.get("unique", true)
		if not unique is bool or instances.has(item.instance_id):
			return false
		if definitions.has(item.id) and (unique or definitions[item.id]):
			return false
		instances[item.instance_id] = true
		definitions[item.id] = unique
	for key in candidate.extensions:
		if key.strip_edges().is_empty() or not candidate.extensions[key] is Dictionary:
			return false
	for story_id in candidate.discoveries:
		if story_id.strip_edges().is_empty() or not candidate.discoveries[story_id] is Dictionary:
			return false
		for rule_id in candidate.discoveries[story_id]:
			var rule: Variant = candidate.discoveries[story_id][rule_id]
			if rule_id.strip_edges().is_empty() or not rule is Dictionary or not rule.get("text") is String or not rule.get("verified") is bool:
				return false
	return true

func set_employer(employer_name: String) -> void:
	var next := employee.duplicate(true)
	next.employer = employer_name
	commit_transaction(revision, {"employee": next}, "employment_changed", {"employer": employer_name})

func update_employee(fields: Dictionary) -> void:
	if not SaveStore.is_json_value(fields):
		return
	var merged := employee.duplicate(true)
	merged.merge(fields, true)
	commit_transaction(revision, {"employee": _normalize_employee(merged)}, "employee_updated")

func add_item(item_id: String, display_name: String, metadata: Dictionary = {}) -> void:
	if item_id.is_empty() or _is_duplicate_item(item_id, metadata):
		return
	var next := inventory.duplicate(true)
	next.append({"id": item_id, "name": display_name, "metadata": metadata, "instance_id": new_item_instance_id()})
	commit_transaction(revision, {"inventory": next}, "item_acquired", {"item_id": item_id, "name": display_name})

func discover_rule(story_id: String, rule_id: String, text: String) -> void:
	if story_id.is_empty() or rule_id.is_empty():
		return
	var next := discoveries.duplicate(true)
	if not next.has(story_id):
		next[story_id] = {}
	var rule := {"text": text, "verified": true}
	if next[story_id].get(rule_id) == rule:
		return
	next[story_id][rule_id] = rule
	commit_transaction(revision, {"discoveries": next}, "rule_discovered", {"story_id": story_id, "rule_id": rule_id})

func record_event(event_type: String, payload: Dictionary = {}) -> void:
	commit_transaction(revision, {}, event_type, payload)

func has_item(item_id: String) -> bool:
	for item in inventory:
		if item.get("id") == item_id:
			return true
	return false

func has_rule(story_id: String, rule_id: String) -> bool:
	return discoveries.has(story_id) and discoveries[story_id].has(rule_id)

## Legacy explicit save; direct edits bypass transaction isolation.
func save_game() -> Error:
	var candidate := get_transaction_snapshot()
	if revision >= MAX_SAFE_INT or not _valid_candidate(candidate):
		last_save_error = ERR_INVALID_DATA
		return last_save_error
	candidate["schema_version"] = SaveStore.VERSION
	candidate["history"] = history
	candidate["revision"] = revision + 1
	last_save_error = _write_candidate(candidate)
	if last_save_error == OK:
		revision += 1
	else:
		push_warning("GameState: local save failed (%s)." % error_string(last_save_error))
	return last_save_error

func _write_candidate(candidate: Dictionary) -> Error:
	if _writes_blocked:
		return ERR_UNAVAILABLE
	if not SaveStore.is_json_value(candidate):
		return ERR_INVALID_DATA
	if _save_path.is_empty():
		return OK
	return SaveStore.write(_save_path, candidate)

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
		# Invalidate snapshots on an in-process reload, but retain the saved
		# revision on a fresh instance. Legacy IDs are deterministic.
		if result.data.get("schema_version", 0) < SaveStore.VERSION:
			save_game()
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
	revision = mini(revision + 1, MAX_SAFE_INT)
	extensions.clear()
	employee = DEFAULT_EMPLOYEE.duplicate(true)
	inventory.clear()
	discoveries.clear()
	history.clear()
	_append_event("account_initialized", {"note": "Foundation save state created."})

func _append_event(event_type: String, payload: Dictionary) -> void:
	history.append(_event(event_type, payload))

func _event(event_type: String, payload: Dictionary) -> Dictionary:
	return {"type": event_type, "payload": payload.duplicate(true), "unix_time": Time.get_unix_time_from_system()}

# Schema 0 (unversioned or explicit zero) uses the same flat sections.
# Missing/invalid sections and entries are normalized independently.
func _restore(data: Dictionary) -> void:
	var stored_revision: Variant = data.get("revision", 0)
	var loaded_revision := 0
	if (stored_revision is int or stored_revision is float) and is_finite(float(stored_revision)) and stored_revision >= 0 and stored_revision <= MAX_SAFE_INT and float(stored_revision) == floor(float(stored_revision)):
		loaded_revision = int(stored_revision)
	revision = loaded_revision if revision == 0 else maxi(mini(revision + 1, MAX_SAFE_INT), loaded_revision)
	extensions = {}
	var saved_extensions: Variant = data.get("extensions")
	if saved_extensions is Dictionary:
		for key in saved_extensions:
			if key is String and not key.strip_edges().is_empty() and saved_extensions[key] is Dictionary and SaveStore.is_json_value(saved_extensions[key]):
				extensions[key] = saved_extensions[key].duplicate(true)
	employee = _normalize_employee(data.get("employee"))
	inventory.clear()
	discoveries.clear()
	history.clear()

	var saved_items: Variant = data.get("inventory")
	if saved_items is Array:
		var reserved: Dictionary = {}
		for entry in saved_items:
			if entry is Dictionary and entry.get("instance_id") is String and not entry.instance_id.strip_edges().is_empty():
				reserved[entry.instance_id] = true
		var used: Dictionary = {}
		for index in range(saved_items.size()):
			var entry: Variant = saved_items[index]
			if not entry is Dictionary:
				continue
			var item_id: Variant = entry.get("id")
			if not item_id is String or item_id.strip_edges().is_empty():
				continue
			var metadata := _dictionary_or_empty(entry.get("metadata"))
			if not metadata.get("unique", true) is bool:
				metadata["unique"] = true
			if _is_duplicate_item(item_id, metadata):
				continue
			var instance_id: Variant = entry.get("instance_id")
			if not instance_id is String or instance_id.strip_edges().is_empty() or used.has(instance_id):
				instance_id = "legacy-" + ("%s:%s:%s" % [employee.id, index, item_id]).sha256_text()
				while reserved.has(instance_id) or used.has(instance_id):
					instance_id += "-1"
			used[instance_id] = true
			var normalized_item: Dictionary = entry.duplicate(true)
			normalized_item["instance_id"] = instance_id
			normalized_item["name"] = _string_or(entry.get("name"), item_id)
			if normalized_item.name.strip_edges().is_empty():
				normalized_item.name = item_id
			normalized_item["metadata"] = metadata
			inventory.append(normalized_item)

	var saved_rules: Variant = data.get("discoveries")
	if saved_rules is Dictionary:
		for story_id in saved_rules:
			if not story_id is String or story_id.strip_edges().is_empty() or not saved_rules[story_id] is Dictionary:
				continue
			var rules: Dictionary = {}
			for rule_id in saved_rules[story_id]:
				var rule: Variant = saved_rules[story_id][rule_id]
				if not rule_id is String or rule_id.strip_edges().is_empty() or not rule is Dictionary:
					continue
				if not rule.get("text") is String:
					continue
				var verified: Variant = rule.get("verified", true)
				rules[rule_id] = rule.duplicate(true)
				rules[rule_id]["verified"] = verified if verified is bool else false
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
			# Preserve exact ints without a real_t helper (absf can round
			# the JSON-safe integer boundary in single-precision builds).
			var valid := false
			if value is int:
				valid = value >= -MAX_SAFE_INT and value <= MAX_SAFE_INT
			elif value is float and is_finite(value) and value > -9007199254740992.0 and value < 9007199254740992.0:
				valid = value == float(int(value))
			if valid:
				normalized[key] = maxi(0, int(value)) if key == "money" else int(value)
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
