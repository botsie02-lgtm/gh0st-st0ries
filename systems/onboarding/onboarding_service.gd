extends RefCounted
## Persistent opening checkpoints. No scene loading, rewards or employment writes.
const State = preload("res://core/game_state.gd")
const Company = preload("res://systems/companies/company_service.gd")
const NAMESPACE := "onboarding"
const PHASES := ["identity", "route_zero", "intake", "orientation", "complete"]
const PRONOUN_IDS := ["she/her", "he/him", "they/them", "unspecified"]
const APPEARANCE_IDS := ["PLAYER-01", "PLAYER-02", "PLAYER-03"]
const OBSERVATION_IDS := ["reflection", "ticket", "seat", "timetable"]
const TERMINAL_PATH := "res://scenes/boot/boot.tscn"
const IDENTITY_PATH := "res://ui/character_creation/character_creation.tscn"
const ROUTE_ZERO_PATH := "res://scenes/route_zero/route_zero.tscn"
const OFFICE_PATH := "res://scenes/office/starter_office.tscn"
var _state: State

func _init(state: State) -> void:
	_state = state

## Pure projection: missing namespace does not cause a write or event.
func get_status() -> Dictionary:
	return _status(_state.get_transaction_snapshot())

func next_scene_path() -> String:
	var status := get_status()
	if not status.ok or status.deferred:
		return TERMINAL_PATH
	match status.phase:
		"identity":
			return IDENTITY_PATH
		"route_zero":
			return ROUTE_ZERO_PATH
		"intake", "orientation":
			return OFFICE_PATH
		_:
			return TERMINAL_PATH

## Explicit legacy opt-in; never resets career or changes employee name.
func opt_in() -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var status := _status(snapshot)
	if not status.ok:
		return _result(snapshot, status.error)
	if not status.legacy:
		return _result(snapshot) if status.phase == "identity" else _result(snapshot, "invalid_transition")
	var record := _new_record(snapshot)
	return _commit(snapshot, record, "onboarding_opted_in")

func save_identity(employee_name: String, pronoun_id: String = "unspecified", appearance_id: String = "PLAYER-01") -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var status := _status(snapshot)
	if not status.ok:
		return _result(snapshot, status.error)
	var clean_name := employee_name.strip_edges()
	var pronouns := "unspecified" if pronoun_id.is_empty() else pronoun_id
	if not _valid_name(clean_name) or pronouns not in PRONOUN_IDS or appearance_id not in APPEARANCE_IDS:
		return _result(snapshot, "invalid_identity")
	var identity := {"name": clean_name, "pronoun_id": pronouns, "appearance_id": appearance_id}
	if status.legacy:
		return _result(snapshot, "legacy_opt_in_required")
	if status.phase != "identity":
		return _result(snapshot) if status.identity == identity else _result(snapshot, "invalid_transition")
	if status.deferred:
		return _result(snapshot, "onboarding_deferred")
	var record := _record(snapshot)
	record.identity = identity
	record.phase = "route_zero"
	var employee: Dictionary = snapshot.employee
	employee.name = clean_name
	return _commit(snapshot, record, "onboarding_identity_saved", {"employee": employee})

## Only the owner of the current checkpoint may advance it.
## A replay of a completed step with the same observations is a no-op.
func complete_step(step: String, observations: Dictionary = {}) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var status := _status(snapshot)
	if not status.ok:
		return _result(snapshot, status.error)
	if status.legacy:
		return _result(snapshot, "legacy_opt_in_required")
	if step not in ["route_zero", "intake", "orientation"]:
		return _result(snapshot, "invalid_step")
	if not _valid_observations(observations) or (step != "route_zero" and not observations.is_empty()):
		return _result(snapshot, "invalid_observations")
	var observed := _observed_only(observations)
	var step_index := PHASES.find(step)
	var current_index := PHASES.find(status.phase)
	if current_index > step_index:
		if step == "route_zero" and observed != status.observations:
			return _result(snapshot, "observation_conflict")
		return _result(snapshot)
	if current_index != step_index:
		return _result(snapshot, "invalid_transition")
	if status.deferred:
		return _result(snapshot, "onboarding_deferred")
	if step == "orientation" and not Company.new(_state).is_employed_by():
		return _result(snapshot, "employment_required")
	var record := _record(snapshot)
	if step == "route_zero":
		record.observations = observed
	record.phase = PHASES[step_index + 1]
	return _commit(snapshot, record, "onboarding_step_completed", {}, {"step": step})

func defer() -> Dictionary:
	return _set_deferred(true)

func resume() -> Dictionary:
	return _set_deferred(false)

func _set_deferred(value: bool) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var status := _status(snapshot)
	if not status.ok:
		return _result(snapshot, status.error)
	if status.legacy:
		return _result(snapshot, "legacy_opt_in_required")
	if status.phase == "complete":
		return _result(snapshot, "invalid_transition") if value else _result(snapshot)
	if status.deferred == value:
		return _result(snapshot)
	var record := _record(snapshot)
	record.deferred = value
	return _commit(snapshot, record, "onboarding_deferred" if value else "onboarding_resumed")

func _new_record(snapshot: Dictionary) -> Dictionary:
	return {"employee_id": snapshot.employee.id, "phase": "identity", "deferred": false, "identity": {}, "observations": {}}

func _record(snapshot: Dictionary) -> Dictionary:
	return snapshot.extensions.get(NAMESPACE, _new_record(snapshot))

func _status(snapshot: Dictionary) -> Dictionary:
	var present: bool = snapshot.extensions.has(NAMESPACE)
	var record := _record(snapshot)
	var legacy := not present and not _untouched(snapshot)
	var error := ""
	if present:
		if record.get("employee_id") != snapshot.employee.id:
			error = "employee_mismatch"
		elif not _valid_record(record):
			error = "invalid_onboarding_state"
	if not error.is_empty():
		return {"ok": false, "error": error, "revision": snapshot.revision, "phase": "complete", "deferred": false, "legacy": false, "identity": {}, "observations": {}}
	return {"ok": true, "error": "", "revision": snapshot.revision,
		"phase": "complete" if legacy else record.phase, "deferred": record.deferred,
		"legacy": legacy, "identity": record.identity.duplicate(true),
		"observations": record.observations.duplicate(true)}

func _untouched(snapshot: Dictionary) -> bool:
	# Conservative: any non-default employee field or other domain data is
	# prior progression. Initialization alone is not career history.
	if snapshot.employee != State.DEFAULT_EMPLOYEE or not snapshot.inventory.is_empty() or not snapshot.discoveries.is_empty() or not snapshot.extensions.is_empty():
		return false
	for event in _state.history:
		if event.get("type") != "account_initialized":
			return false
	return true

func _valid_record(record: Dictionary) -> bool:
	var phase: Variant = record.get("phase")
	var identity: Variant = record.get("identity")
	var observed: Variant = record.get("observations")
	if phase not in PHASES or not record.get("deferred") is bool or not identity is Dictionary or not observed is Dictionary:
		return false
	if not _valid_observations(observed) or observed != _observed_only(observed):
		return false
	if phase == "complete" and record.deferred:
		return false
	if phase in ["identity", "route_zero"] and not observed.is_empty():
		return false
	if phase == "identity":
		return identity.is_empty()
	var employee_name: Variant = identity.get("name")
	return employee_name is String and _valid_name(employee_name) and employee_name == employee_name.strip_edges() and identity.get("pronoun_id") in PRONOUN_IDS and identity.get("appearance_id") in APPEARANCE_IDS

func _valid_name(value: String) -> bool:
	if value.length() < 1 or value.length() > 40:
		return false
	# Names are display aliases, not markup or multiline control data.
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code < 32 or (code >= 127 and code <= 159):
			return false
	return true

func _valid_observations(values: Dictionary) -> bool:
	for key in values:
		if not key is String or key not in OBSERVATION_IDS or not values[key] is bool:
			return false
	return true

func _observed_only(values: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in values:
		if values[key] == true:
			result[key] = true
	return result

func _result(snapshot: Dictionary, error: String = "") -> Dictionary:
	return {"ok": error.is_empty(), "error": error, "revision": snapshot.revision}

func _commit(snapshot: Dictionary, record: Dictionary, event_type: String, patch: Dictionary = {}, payload: Dictionary = {}) -> Dictionary:
	patch["extensions"] = {NAMESPACE: record}
	return _state.commit_transaction(snapshot.revision, patch, event_type, payload)
