extends SceneTree

const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Company = preload("res://systems/companies/company_service.gd")
const PATH := "user://company_test_profile.json"
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := State.new()
	if not args.has("--test-memory"):
		_check(false, "explicit isolation flag required")
	elif args.has("seed") and args.has("--company-test"):
		_seed(state)
	elif args.has("check") and args.has("--company-test"):
		_check_disk(state)
	elif not args.has("--company-test"):
		_memory(state)
	else:
		_check(false, "unknown phase")
	state.free()
	print("Company tests (%s): %d failure(s)" % ["seed" if args.has("seed") else ("check" if args.has("check") else "memory"), failures])
	quit(0 if failures == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func _signal() -> void:
	signals += 1

func _memory(state: State) -> void:
	var service := Company.new(state)
	var definition := service.get_company_definition()
	_check(definition.get("company_id") == Company.STARTER_COMPANY_ID and definition.get("provisional") == true, "neutral data definition")
	definition["display_name"] = "Mutated copy"
	_check(service.get_company_definition().get("display_name") == "Local Contractor", "definition detached")
	_check(not service.is_employed_by() and not service.can_access_company_shop() and not service.has_accommodation_entitlement(), "unemployed access denied")
	var initial := state.get_transaction_snapshot()
	_check(not service.join_company("NO-SUCH-COMPANY").ok, "unknown employer rejected")
	_check(state.get_transaction_snapshot() == initial, "unknown employer has no side effects")
	state.update_employee({"status": "INACTIVE"})
	var inactive := state.get_transaction_snapshot()
	_check(service.join_company().error == "employee_ineligible" and state.get_transaction_snapshot() == inactive, "inactive employee denied")
	state.update_employee({"status": "ACTIVE", "id": ""})
	_check(service.join_company().error == "employee_ineligible", "blank employee ID denied")
	state.update_employee({"id": "LEGACY-09", "money": State.MAX_SAFE_INT, "clearance": 4, "employer": "Legacy employer", "name": "Legacy name", "custom": {"preserve": true}})
	_check(state.employee.money == State.MAX_SAFE_INT, "legacy normalization preserves exact maximum safe integer")
	var overflow_before := state.get_transaction_snapshot()
	var overflow_history := state.history.duplicate(true)
	_check(service.can_join_company().error == "balance_limit" and service.join_company().error == "balance_limit", "balance overflow rejected")
	_check(state.get_transaction_snapshot() == overflow_before and state.history == overflow_history, "overflow denial immutable")
	state.update_employee({"money": 40})
	state.add_item("ITEM-TEST-KEY", "Test Key")
	state.discover_rule("GS-TEST-002", "RULE-02", "Old rule")
	var snapshot := state.get_transaction_snapshot()
	_check(state.commit_transaction(snapshot.revision, {"extensions": {"economy": {"keep": true}, "future_module": {"marker": "retained"}, "company": {"future_field": "retained"}}}, "fixture").ok, "fixture namespaces")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	state.state_changed.connect(_signal)
	_check(service.can_join_company().ok, "legacy active employee eligible")
	var joined := service.join_company()
	_check(joined.ok and not joined.already_joined and joined.stipend_awarded == 150, "first join pays exactly 150")
	_check(state.employee.money == 190 and state.employee.clearance == 4 and state.employee.employer == "Local Contractor", "balance and legacy clearance projection")
	_check(state.employee.id == "LEGACY-09" and state.employee.name == "Legacy name" and state.employee.custom == {"preserve": true}, "legacy fields preserved")
	_check(state.inventory == before.inventory and state.discoveries == before.discoveries and state.has_item("ITEM-TEST-KEY") and state.has_rule("GS-TEST-002", "RULE-02"), "Story rewards and discovery retained")
	_check(state.extensions.economy == before.extensions.economy and state.extensions.future_module == before.extensions.future_module and state.extensions.company.future_field == "retained", "unrelated state preserved")
	_check(state.history.size() == history.size() + 1 and state.history.slice(0, history.size()) == history and state.history.back().type == "company_joined" and signals == 1 and joined.revision == before.revision + 1, "one event, revision and signal")
	var employment := service.get_employment()
	_check(employment.get("rank") == "TRAINEE" and employment.get("clearance") == 1 and service.has_clearance(1) and not service.has_clearance(2), "company trainee rank and scoped clearance")
	_check(service.is_employed_by() and service.can_access_company_shop() and service.has_privilege("company_shop") and service.has_accommodation_entitlement(), "employment grants access")
	_check(not service.is_employed_by("OTHER") and not service.can_access_company_shop("OTHER") and not service.has_privilege("unknown") and not service.has_accommodation_entitlement("OTHER"), "unknown grants denied")
	var records := service.get_employment_history()
	_check(records.size() == 1 and records[0].previous_employer == "Legacy employer", "persistent employment history")
	employment["privileges"].clear()
	records.clear()
	_check(service.can_access_company_shop() and service.get_employment_history().size() == 1, "query results detached")
	var after := state.get_transaction_snapshot()
	var duplicate := service.join_company()
	_check(duplicate.ok and duplicate.already_joined and duplicate.stipend_awarded == 0 and state.get_transaction_snapshot() == after and signals == 1, "duplicate join no-op")
	state.update_employee({"status": "INACTIVE"})
	_check(not service.can_access_company_shop() and not service.has_accommodation_entitlement(), "inactive access revoked")
	state.update_employee({"status": "ACTIVE", "id": "OTHER-EMPLOYEE"})
	_check(not service.is_employed_by() and service.join_company().error == "employee_mismatch", "relationship cannot be inherited by another employee")

func _seed(state: State) -> void:
	# Detached node with explicit fixture path; never use the production autoload.
	state._save_path = PATH
	_check(Store.clear(PATH) == OK, "clear company fixture")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		_check(false, "open legacy save")
		return
	file.store_string(JSON.stringify({"schema_version": 1, "employee": {"id": "DISK-09", "name": "Migrated employee", "employer": "Old test employer", "money": 25}, "inventory": [{"id": "ITEM-TEST-KEY", "name": "Key", "metadata": {}}], "discoveries": {"GS-TEST-002": {"RULE-02": {"text": "Rule", "verified": true}}}, "history": [{"type": "old_event", "payload": {}, "unix_time": 1}]}))
	file.close()
	_check(state.load_game(), "schema 1 fixture migrated")
	var service := Company.new(state)
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	state.state_changed.connect(_signal)
	var staging := ProjectSettings.globalize_path(PATH + ".tmp")
	_check(DirAccess.make_dir_absolute(staging) == OK, "inject staging directory failure")
	var failed := service.join_company()
	_check(not failed.ok and failed.error == "save_failed" and failed.stipend_awarded == 0, "save failure returned")
	_check(state.get_transaction_snapshot() == before and state.history == history and signals == 0, "join rollback leaves all state unchanged")
	_check(not service.can_access_company_shop() and not service.has_accommodation_entitlement() and FileAccess.get_file_as_string(PATH) == bytes, "no access or disk publication on failure")
	_check(DirAccess.remove_absolute(staging) == OK, "remove staging failure")
	var joined := service.join_company()
	_check(joined.ok and joined.stipend_awarded == 150 and state.employee.money == 175 and state.employee.clearance == 1 and signals == 1, "successful retry")
	_check(state.history.size() == history.size() + 1 and service.get_employment_history().size() == 1, "single employment event")
	# Spending before shutdown ensures replay cannot simply restore a fixed balance.
	state.update_employee({"money": 100})
	_check(state.employee.money == 100 and state.has_item("ITEM-TEST-KEY"), "post-join spending fixture")

func _check_disk(state: State) -> void:
	state._save_path = PATH
	_check(state.load_game(), "independent process loads fixture")
	var service := Company.new(state)
	_check(state.employee.id == "DISK-09" and state.employee.name == "Migrated employee" and state.employee.money == 100 and state.employee.clearance == 1, "persisted employee data and balance")
	_check(state.has_item("ITEM-TEST-KEY") and state.has_rule("GS-TEST-002", "RULE-02") and state.history[0].type == "old_event", "legacy Story data persisted")
	_check(service.is_employed_by() and service.can_access_company_shop() and service.has_accommodation_entitlement() and service.has_clearance(1), "persisted access and JSON clearance normalization")
	_check(service.get_employment_history().size() == 1, "employment history survives restart")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	state.state_changed.connect(_signal)
	var replay := service.join_company()
	_check(replay.ok and replay.already_joined and replay.stipend_awarded == 0 and state.employee.money == 100, "restart replay cannot pay twice")
	_check(state.get_transaction_snapshot() == before and state.history == history and signals == 0 and FileAccess.get_file_as_string(PATH) == bytes, "replay no disk write or event")
	_check(Store.clear(PATH) == OK, "cleanup isolated fixture")
