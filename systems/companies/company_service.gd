extends RefCounted
## Main-thread service; GameState is the only persistence boundary.
const State = preload("res://core/game_state.gd")
const Definition = preload("res://systems/companies/company_definition.gd")
const STARTER_COMPANY_ID := "COMPANY-LOCAL-001"
const STARTER_RESIDENCE_ID := "RES-STARTER-DORM"
const SHOP_PRIVILEGE := "company_shop"
const DEFINITIONS = [preload("res://content/companies/local_contractor.tres")]
var _state: State

func _init(state: State) -> void:
	_state = state

func list_companies() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for resource in DEFINITIONS:
		var definition: Definition = resource
		result.append(definition.to_record())
	return result

func get_company_definition(company_id: String = STARTER_COMPANY_ID) -> Dictionary:
	for definition in list_companies():
		if definition.company_id == company_id:
			return definition
	return {}

func _company(snapshot: Dictionary) -> Dictionary:
	return snapshot.extensions.get("company", {})

func _current(snapshot: Dictionary) -> Dictionary:
	var record: Variant = _company(snapshot).get("current", {})
	return record if record is Dictionary else {}

func _active_relationship(snapshot: Dictionary) -> Dictionary:
	var record := _current(snapshot)
	if snapshot.employee.status != "ACTIVE" or record.get("employee_id") != snapshot.employee.id or record.get("status") != "active":
		return {}
	var company_id: Variant = record.get("company_id")
	if not company_id is String or get_company_definition(company_id).is_empty():
		return {}
	return record

func get_employment() -> Dictionary:
	var record := _active_relationship(_state.get_transaction_snapshot())
	if not record.is_empty():
		var value: Variant = record.get("clearance")
		if _valid_clearance(value):
			record.clearance = int(value)
	return record

func _valid_clearance(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0 and value <= State.MAX_SAFE_INT and float(value) == floor(float(value))

func is_employed_by(company_id: String = STARTER_COMPANY_ID) -> bool:
	return get_employment().get("company_id") == company_id

func has_clearance(minimum: int, company_id: String = STARTER_COMPANY_ID) -> bool:
	var record := get_employment()
	var value: Variant = record.get("clearance")
	return minimum >= 0 and record.get("company_id") == company_id and _valid_clearance(value) and int(value) >= minimum

func has_privilege(privilege_id: String, company_id: String = STARTER_COMPANY_ID) -> bool:
	return has_privilege_in_snapshot(_state.get_transaction_snapshot(), privilege_id, company_id)

## Authoritative pure predicate: use the caller's captured transaction snapshot.
func has_privilege_in_snapshot(snapshot: Dictionary, privilege_id: String, company_id: String = STARTER_COMPANY_ID) -> bool:
	var record := _active_relationship(snapshot)
	var grants: Variant = record.get("privileges", [])
	return record.get("company_id") == company_id and grants is Array and privilege_id in grants

func can_access_company_shop_in_snapshot(snapshot: Dictionary) -> bool:
	return has_privilege_in_snapshot(snapshot, SHOP_PRIVILEGE, STARTER_COMPANY_ID)

func can_access_company_shop(company_id: String = STARTER_COMPANY_ID) -> bool:
	return has_privilege(SHOP_PRIVILEGE, company_id)

func has_accommodation_entitlement(residence_id: String = STARTER_RESIDENCE_ID) -> bool:
	var record := get_employment()
	var grants: Variant = record.get("residence_entitlements", [])
	return grants is Array and residence_id in grants

func get_employment_history() -> Array:
	var snapshot := _state.get_transaction_snapshot()
	var records: Variant = _company(snapshot).get("employment_history", [])
	var result: Array = []
	if records is Array:
		for record in records:
			if record is Dictionary and record.get("employee_id") == snapshot.employee.id:
				result.append(record)
	return result

func _result(snapshot: Dictionary, error: String = "", already_joined: bool = false) -> Dictionary:
	return {"ok": error.is_empty(), "error": error, "revision": snapshot.revision,
		"already_joined": already_joined, "stipend_awarded": 0}

## Eligibility and replay are checked on the same snapshot used to commit.
func _eligibility(snapshot: Dictionary, definition: Dictionary) -> Dictionary:
	if definition.is_empty():
		return _result(snapshot, "unknown_company")
	var employee: Dictionary = snapshot.employee
	if employee.status != "ACTIVE" or employee.id.strip_edges().is_empty():
		return _result(snapshot, "employee_ineligible")
	var company := _company(snapshot)
	var current: Variant = company.get("current", {})
	var receipts: Variant = company.get("starter_stipends", {})
	var records: Variant = company.get("employment_history", [])
	if not current is Dictionary or not receipts is Dictionary or not records is Array:
		return _result(snapshot, "invalid_company_state")
	if not current.is_empty():
		if current.get("employee_id") != employee.id:
			return _result(snapshot, "employee_mismatch")
		if current.get("company_id") == definition.company_id and current.get("status") == "active":
			return _result(snapshot, "", true)
		return _result(snapshot, "already_employed")
	if not definition.recruitment_open:
		return _result(snapshot, "recruitment_closed")
	# The ledger is employee-scoped and permanently records the starter grant.
	# Existing legacy employer labels are not structured employment.
	if receipts.has(employee.id) and receipts[employee.id] != true:
		return _result(snapshot, "invalid_company_state")
	var stipend: int = 0 if receipts.has(employee.id) else definition.starter_stipend
	if employee.money > State.MAX_SAFE_INT - stipend:
		return _result(snapshot, "balance_limit")
	return _result(snapshot)

func can_join_company(company_id: String = STARTER_COMPANY_ID) -> Dictionary:
	return _eligibility(_state.get_transaction_snapshot(), get_company_definition(company_id))

func join_company(company_id: String = STARTER_COMPANY_ID) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	var definition := get_company_definition(company_id)
	var eligibility := _eligibility(snapshot, definition)
	if not eligibility.ok or eligibility.already_joined:
		return eligibility
	var employee: Dictionary = snapshot.employee
	var company := _company(snapshot)
	var receipts: Dictionary = company.get("starter_stipends", {})
	var records: Array = company.get("employment_history", [])
	var stipend: int = 0 if receipts.has(employee.id) else definition.starter_stipend
	var relationship := {
		"employee_id": employee.id,
		"company_id": company_id,
		"status": "active",
		"rank": definition.entry_rank,
		"clearance": definition.entry_clearance,
		"privileges": definition.privileges,
		"residence_entitlements": definition.residence_entitlements
	}
	var event := {
		"employee_id": employee.id,
		"company_id": company_id,
		"action": "joined",
		"rank": definition.entry_rank,
		"clearance": definition.entry_clearance,
		"previous_employer": employee.employer,
		"stipend_awarded": stipend,
		"unix_time": Time.get_unix_time_from_system()
	}
	records.append(event)
	receipts[employee.id] = true
	company["current"] = relationship
	company["starter_stipends"] = receipts
	company["employment_history"] = records
	employee.employer = definition.display_name
	# Preserve higher legacy clearance for existing Story access.
	employee.clearance = maxi(employee.clearance, definition.entry_clearance)
	employee.money += stipend
	var committed := _state.commit_transaction(snapshot.revision, {
		"employee": employee,
		"extensions": {"company": company}
	}, "company_joined", event)
	committed["already_joined"] = false
	committed["stipend_awarded"] = stipend if committed.ok else 0
	return committed
