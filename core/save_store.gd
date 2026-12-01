extends RefCounted
## Local JSON transport. GameState owns the gameplay schema and migration.

const VERSION := 2
const DEFAULT_PATH := "user://employee_profile.json"
const TRANSACTION_TEST_PATH := "user://transaction_test_profile.json"
const TEST_PATH := "user://persistence_test_profile.json"

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": "missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "io_error"}
	var raw := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or not parser.data is Dictionary:
		return {"status": "invalid"}
	var data: Dictionary = parser.data
	var version: Variant = data.get("schema_version", 0)
	if not (version is int or version is float):
		return {"status": "invalid"}
	if not is_finite(float(version)) or float(version) != floor(float(version)) or version < 0:
		return {"status": "invalid"}
	if version > VERSION:
		return {"status": "unsupported"}
	# An unversioned legacy snapshot must actually contain a known section.
	if not data.has("schema_version") and not (
		data.has("employee") or data.has("inventory") or data.has("discoveries") or data.has("history")
	):
		return {"status": "invalid"}
	return {"status": "ok", "data": data}

static func write(path: String, data: Dictionary) -> Error:
	# Never silently stringify engine objects or non-finite numbers.
	if not is_json_value(data):
		return ERR_INVALID_DATA
	var primary := read(path)
	var backup := read(path + ".bak")
	if primary.status in ["unsupported", "io_error"] or backup.status in ["unsupported", "io_error"]:
		return ERR_UNAVAILABLE

	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	if read(temp).status != "ok":
		return ERR_FILE_CORRUPT

	# Keep a known-readable previous generation. Do not rotate a corrupt
	# primary over a good backup. All renames stay within user://.
	if primary.status == "ok":
		error = remove_if_exists(path + ".bak")
		if error != OK:
			return error
		error = _rename(path, path + ".bak")
		if error != OK:
			return error
	elif primary.status == "invalid":
		error = remove_if_exists(path)
		if error != OK:
			return error

	# If interrupted after rotation, the loader can recover the backup.
	error = _rename(temp, path)
	if error != OK and primary.status == "ok" and not FileAccess.file_exists(path):
		# Best effort: the prior generation remains loadable from .bak if this fails.
		_rename(path + ".bak", path)
	return error

static func clear(path: String) -> Error:
	# Remove recovery files first so a reset cannot resurrect an old career.
	for candidate in [path + ".tmp", path + ".bak", path]:
		var error := remove_if_exists(candidate)
		if error != OK:
			return error
	return OK

static func remove_if_exists(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)
	)

static func is_json_value(value: Variant, depth: int = 0) -> bool:
	# Depth guard also rejects accidentally cyclic containers.
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT, TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			for entry in value:
				if not is_json_value(entry, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if not key is String or not is_json_value(value[key], depth + 1):
					return false
			return true
	return false
