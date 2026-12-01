extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Purchase = preload("res://systems/economy/purchase_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const PATH := "user://stage_b_test_profile.json"
const FLASH := "ITEM-FLASHLIGHT"
const RADIO := "ITEM-YESTERDAY-RADIO"
const COIN := "ITEM-ODD-COIN"
const SHOP := "company"
const HIDDEN := "afterhours.invalid"
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _signal() -> void:
	signals += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := State.new()
	if not args.has("--test-memory"):
		_check(false, "explicit isolation required")
	elif args.has("seed"):
		state._save_path = PATH
		_seed(state)
	elif args.has("check"):
		state._save_path = PATH
		_restart(state)
	else:
		_access(state)
	state.free()
	print("Stage B (%s): %d failure(s)" % ["seed" if args.has("seed") else ("check" if args.has("check") else "access"), failures])
	quit(0 if failures == 0 else 1)

func _denied(state: State, economy: Purchase, label: String) -> void:
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var count := signals
	_check(not economy.can_access_vendor(SHOP) and economy.list_items(SHOP).is_empty() and economy.purchase(FLASH, SHOP, "denied-" + label).get("error") == "access_denied", label)
	_check(state.get_transaction_snapshot() == before and state.history == history and signals == count, label + " no mutation")

func _access(state: State) -> void:
	var services := Services.create(state)
	var company: Company = services.company
	var economy: Purchase = services.economy
	state.state_changed.connect(_signal)
	_denied(state, economy, "unemployed")
	state.update_employee({"employer": "Local Contractor", "money": 150})
	_denied(state, economy, "legacy display label alone")
	var unjoined := state.get_transaction_snapshot()
	_check(company.join_company().ok, "join legacy employee")
	var joined := state.get_transaction_snapshot()
	_check(not company.can_access_company_shop_in_snapshot(unjoined) and company.can_access_company_shop_in_snapshot(joined), "predicate uses supplied snapshot, not current live state")
	_check(economy.can_access_vendor(SHOP), "factory grants actual employment")
	var wrong := Purchase.new(state)
	_denied(state, wrong, "missing callback fails closed")
	var wrong_type := Purchase.new(state, func(_snapshot: Dictionary) -> int: return 1)
	_denied(state, wrong_type, "non-boolean callback fails closed")
	state.update_employee({"status": "INACTIVE"})
	_denied(state, economy, "inactive employee")
	_check(company.can_access_company_shop_in_snapshot(joined), "captured eligible snapshot remains independently evaluated")
	state.update_employee({"status": "ACTIVE", "id": "OTHER"})
	_denied(state, economy, "mismatched employee")
	state.update_employee({"id": joined.employee.id})
	var snapshot := state.get_transaction_snapshot()
	snapshot.extensions.company.current.status = "inactive"
	_check(state.commit_transaction(snapshot.revision, {"extensions": {"company": snapshot.extensions.company}}, "fixture_inactive").ok, "fixture inactive relationship")
	_denied(state, economy, "inactive relationship")
	snapshot = state.get_transaction_snapshot()
	snapshot.extensions.company.current.status = "active"
	snapshot.extensions.company.current.company_id = "OTHER"
	_check(state.commit_transaction(snapshot.revision, {"extensions": {"company": snapshot.extensions.company}}, "fixture_wrong_company").ok, "fixture wrong company")
	_denied(state, economy, "mismatched company")
	snapshot = state.get_transaction_snapshot()
	snapshot.extensions.company.current.company_id = Company.STARTER_COMPANY_ID
	snapshot.extensions.company.current.privileges = []
	_check(state.commit_transaction(snapshot.revision, {"extensions": {"company": snapshot.extensions.company}}, "fixture_no_privilege").ok, "fixture revoked shop privilege")
	_denied(state, economy, "missing shop privilege")
	# Remove the structured relationship entirely in this isolated fixture:
	# hidden access must not require employment or shop privilege.
	snapshot = state.get_transaction_snapshot()
	snapshot.extensions.company.erase("current")
	_check(state.commit_transaction(snapshot.revision, {"extensions": {"company": snapshot.extensions.company}}, "fixture_unemployed").ok and not company.is_employed_by(), "fixture no employment")
	# Hidden eligibility is independent of employment, and requires both pieces.
	state.add_item("ITEM-TEST-KEY", "Fixture key")
	_check(not economy.can_access_vendor(HIDDEN), "key alone denied")
	snapshot = state.get_transaction_snapshot()
	snapshot.discoveries = {"GS-TEST-002": {"RULE-02": {"text": "Fixture", "verified": false}}}
	_check(state.commit_transaction(snapshot.revision, {"discoveries": snapshot.discoveries}, "fixture_unverified").ok, "fixture unverified rule")
	_check(not economy.can_access_vendor(HIDDEN) and economy.purchase(COIN, HIDDEN, "unverified").get("error") == "access_denied", "unverified rule denied")
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture verified")
	_check(not economy.can_access_vendor(SHOP) and economy.can_access_vendor(HIDDEN) and economy.purchase(COIN, HIDDEN, "hidden-no-shop").ok, "hidden vendor has no extra employment gate")
	snapshot = state.get_transaction_snapshot()
	snapshot.inventory = []
	_check(state.commit_transaction(snapshot.revision, {"inventory": snapshot.inventory}, "fixture_remove_key").ok, "fixture removes key")
	_check(not economy.can_access_vendor(HIDDEN), "verified rule alone denied")

func _seed(state: State) -> void:
	_check(Store.clear(PATH) == OK, "clear isolated Stage B profile")
	state.load_game()
	var services := Services.create(state)
	var company: Company = services.company
	var economy: Purchase = services.economy
	state.state_changed.connect(_signal)
	_check(state.employee.money == 0 and not company.is_employed_by() and not company.has_accommodation_entitlement(), "01 fresh zero funds no entitlement")
	_denied(state, economy, "02 shop denied")
	var joined := company.join_company(Company.STARTER_COMPANY_ID)
	_check(joined.ok and joined.stipend_awarded == 150, "03 join")
	_check(company.get_employment().get("rank") == "TRAINEE" and company.has_clearance(1) and state.employee.money == 150 and company.has_accommodation_entitlement("RES-STARTER-DORM") and economy.can_access_vendor(SHOP), "04 trainee 150 dorm and shop")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var replay := company.join_company()
	_check(replay.ok and replay.already_joined and replay.stipend_awarded == 0 and state.get_transaction_snapshot() == before and state.history == history and signals == 1, "05 repeat join no mutation")
	var flash := economy.purchase(FLASH, SHOP, "stage-b-flash")
	_check(flash.ok and flash.get("price") == 25 and state.employee.money == 125, "06 flashlight 25")
	var radio := economy.purchase(RADIO, SHOP, "stage-b-radio")
	_check(radio.ok and radio.get("price") == 45, "07 radio 45")
	_check(state.employee.money == 80, "08 balance 80")
	before = state.get_transaction_snapshot()
	history = state.history.duplicate(true)
	_check(economy.purchase(FLASH, SHOP, "stage-b-flash").get("instance_id") == flash.get("instance_id") and economy.purchase(RADIO, SHOP, "stage-b-radio").get("instance_id") == radio.get("instance_id") and state.get_transaction_snapshot() == before and state.history == history and signals == 3, "09 purchase retries no mutation")
	_check(economy.list_items(HIDDEN).is_empty() and economy.purchase(COIN, HIDDEN, "stage-b-coin").get("error") == "access_denied" and economy.purchase(COIN, SHOP, "wrong-vendor").get("error") == "access_denied" and state.get_transaction_snapshot() == before and state.history == history, "10 hidden evidence and vendor denied")
	# Explicit test-only fixture uses existing legacy reward APIs. Wave 01
	# integrated suite separately exercises the real Story scenes.
	state.add_item("ITEM-TEST-KEY", "Fixture brass key", {"story_id": "GS-TEST-001"})
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture verified cabinet rule")
	_check(state.has_item("ITEM-TEST-KEY") and state.has_rule("GS-TEST-002", "RULE-02") and economy.can_access_vendor(HIDDEN), "11 Story evidence fixture")
	var coin := economy.purchase(COIN, HIDDEN, "stage-b-coin")
	_check(coin.ok and coin.get("price") == 20, "12 coin 20")
	_check(state.employee.money == 60 and state.inventory.size() == 4 and signals == 6, "13 final 60 and four distinct owned records")
	_check(_history_ok(state), "13 exactly one join and three purchase history events")

func _history_ok(state: State) -> bool:
	var joins := 0
	var purchases := 0
	for event in state.history:
		if event.type == "company_joined":
			joins += 1
		elif event.type == "item_purchased":
			purchases += 1
	return joins == 1 and purchases == 3

func _restart(state: State) -> void:
	_check(state.load_game(), "14 separate process loads saved profile")
	var services := Services.create(state)
	var company: Company = services.company
	var economy: Purchase = services.economy
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	state.state_changed.connect(_signal)
	_check(state.employee.money == 60 and state.employee.employer == "Local Contractor" and company.get_employment().get("rank") == "TRAINEE" and company.has_clearance(1) and company.has_accommodation_entitlement() and economy.can_access_vendor(SHOP) and economy.can_access_vendor(HIDDEN), "15 persisted employee and privileges")
	_check(company.get_employment_history().size() == 1 and _history_ok(state) and state.inventory.size() == 4, "15 persisted employment and purchase history")
	var receipts: Dictionary = before.extensions.get("economy", {}).get("purchase_receipts", {})
	_check(receipts.size() == 3, "15 three receipts")
	var join := company.join_company()
	_check(join.ok and join.already_joined and join.stipend_awarded == 0, "16 restart join replay")
	var ids: Dictionary = {}
	for pair in [[FLASH, SHOP, "stage-b-flash", 25], [RADIO, SHOP, "stage-b-radio", 45], [COIN, HIDDEN, "stage-b-coin", 20]]:
		var result := economy.purchase(pair[0], pair[1], pair[2])
		var id: String = result.get("instance_id", "")
		var owned := Inventory.find_instance(state, id)
		_check(result.ok and result.get("replayed", false) and result.get("price") == pair[3] and result.get("price") is int and receipts.get(pair[2], {}).get("instance_id") == id and owned.get("id") == pair[0] and not ids.has(id), "15/16 receipt and stable owned instance " + str(pair[0]))
		ids[id] = true
	_check(state.get_transaction_snapshot() == before and state.history == history and signals == 0 and FileAccess.get_file_as_string(PATH) == bytes, "16 all replays no mutation or disk write")
	_check(Store.clear(PATH) == OK, "clean Stage B fixture")
