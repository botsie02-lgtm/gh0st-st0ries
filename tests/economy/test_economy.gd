extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Service = preload("res://systems/economy/purchase_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const Catalogue = preload("res://systems/items/item_catalogue.gd")
const PATH := "user://economy_test_profile.json"
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func _allowed(_snapshot: Dictionary) -> bool:
	return true

func _signal() -> void:
	signals += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := State.new()
	if not args.has("--test-memory"):
		_check(false, "explicit --test-memory required")
	elif args.has("seed"):
		state._save_path = PATH
		_seed(state)
	elif args.has("check"):
		state._save_path = PATH
		_disk_check(state)
	else:
		_memory(state)
	state.free()
	print("Economy (%s): %d failure(s)" % ["seed" if args.has("seed") else ("check" if args.has("check") else "memory"), failures])
	quit(0 if failures == 0 else 1)

func _memory(state: State) -> void:
	var service := Service.new(state, _allowed)
	var denied := Service.new(state)
	_check(Catalogue.get_definition("ITEM-FLASHLIGHT").price == 25 and Catalogue.get_definition("ITEM-YESTERDAY-RADIO").price == 45 and Catalogue.get_definition("ITEM-ODD-COIN").price == 20, "authored prices")
	_check(service.list_items().size() == 2 and denied.list_items().is_empty(), "normal listing and fail closed")
	state.update_employee({"money": 150})
	state.state_changed.connect(_signal)
	var before := state.get_transaction_snapshot()
	var old_history := state.history.duplicate(true)
	_check(denied.purchase("ITEM-FLASHLIGHT", "company", "denied").error == "access_denied", "company authorization required")
	_check(service.purchase("MISSING", "company", "invalid").error == "unknown_item", "invalid item")
	_check(service.purchase("ITEM-ODD-COIN", "company", "wrong-vendor").error == "access_denied", "wrong vendor")
	_check(service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "coin").error == "access_denied", "hidden denied")
	_check(service.list_items("afterhours.invalid").is_empty(), "hidden listing denied")
	_check(service.purchase("ITEM-FLASHLIGHT", "company", "").error == "invalid_request_id", "empty request")
	_check(service.purchase("ITEM-FLASHLIGHT", "company", "stale", before.revision - 1).error == "stale_revision", "stale request")
	_check(state.get_transaction_snapshot() == before and state.history == old_history and signals == 0, "rejections immutable")
	var first := service.purchase("ITEM-FLASHLIGHT", "company", "flash-1")
	_check(first.ok and state.employee.money == 125 and signals == 1 and state.history.size() == old_history.size() + 1, "atomic purchase")
	var replay := service.purchase("ITEM-FLASHLIGHT", "company", "flash-1")
	_check(replay.ok and replay.get("replayed", false) and replay.get("instance_id") == first.get("instance_id") and signals == 1, "idempotent replay")
	_check(service.purchase("ITEM-YESTERDAY-RADIO", "company", "flash-1").error == "request_conflict", "request conflict")
	var second := service.purchase("ITEM-FLASHLIGHT", "company", "flash-2")
	_check(second.ok and first.get("instance_id") != second.get("instance_id") and Inventory.list_owned(state, "ITEM-FLASHLIGHT").size() == 2, "repeatable instances")
	var radio := service.purchase("ITEM-YESTERDAY-RADIO", "company", "radio")
	_check(radio.ok and service.purchase("ITEM-YESTERDAY-RADIO", "company", "radio-2").error == "already_owned", "unique radio")
	_check(Inventory.owns_instance(state, str(radio.get("instance_id", ""))), "housing lookup")
	var owned := Inventory.list_owned(state)
	owned[0].metadata["changed"] = true
	_check(not state.inventory[0].metadata.has("changed"), "query copy")
	state.add_item("ITEM-TEST-KEY", "Story Key", {"story_id": "GS-TEST-002"})
	_check(service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "coin").error == "access_denied", "key alone insufficient")
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture")
	_check(service.can_access_vendor("afterhours.invalid"), "both requirements")
	var coin := service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "coin")
	_check(coin.ok and service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "coin-2").error == "already_owned", "unique coin")
	_check(state.has_item("ITEM-TEST-KEY") and Inventory.list_owned(state, "ITEM-TEST-KEY").size() == 1, "legacy reward retained")
	state.add_item("ITEM-TEST-KEY", "Story Key")
	_check(Inventory.list_owned(state, "ITEM-TEST-KEY").size() == 1, "legacy duplicate no-op")
	state.update_employee({"money": 0})
	before = state.get_transaction_snapshot()
	old_history = state.history.duplicate(true)
	var old_signals := signals
	_check(service.purchase("ITEM-FLASHLIGHT", "company", "poor").error == "insufficient_funds", "insufficient funds")
	_check(state.get_transaction_snapshot() == before and state.history == old_history and signals == old_signals, "insufficient funds immutable")

func _seed(state: State) -> void:
	_check(Store.clear(PATH) == OK, "clear fixture")
	state.update_employee({"money": 100})
	state.add_item("ITEM-TEST-KEY", "Story key")
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture")
	var service := Service.new(state, _allowed)
	var result := service.purchase("ITEM-YESTERDAY-RADIO", "company", "disk-radio")
	_check(result.ok and state.employee.money == 55, "seed radio")
	_check(service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "disk-coin").ok, "seed coin")

func _disk_check(state: State) -> void:
	if not state.load_game():
		_check(false, "load independent process")
		return
	var service := Service.new(state, _allowed)
	var before := state.get_transaction_snapshot()
	var old_history := state.history.duplicate(true)
	state.state_changed.connect(_signal)
	var result := service.purchase("ITEM-YESTERDAY-RADIO", "company", "disk-radio")
	_check(result.ok and result.get("replayed", false) and result.get("price") is int and result.get("price") == 45, "reload receipt")
	_check(Inventory.owns_instance(state, str(result.get("instance_id", ""))) and state.employee.money == 35, "stable instance and balance")
	_check(service.purchase("ITEM-ODD-COIN", "afterhours.invalid", "disk-coin").get("replayed", false), "hidden receipt survives")
	_check(service.purchase("ITEM-YESTERDAY-RADIO", "company", "new-radio").error == "already_owned", "restart unique")
	_check(state.get_transaction_snapshot() == before and signals == 0 and state.history == old_history, "replay immutable")
	var bytes := FileAccess.get_file_as_string(PATH)
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "block staging")
	var failed := service.purchase("ITEM-FLASHLIGHT", "company", "disk-retry")
	_check(not failed.ok and failed.error == "save_failed", "save failure")
	_check(state.get_transaction_snapshot() == before and state.history == old_history and signals == 0 and FileAccess.get_file_as_string(PATH) == bytes, "failure atomic")
	_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "unblock staging")
	var retry := service.purchase("ITEM-FLASHLIGHT", "company", "disk-retry")
	_check(retry.ok and state.employee.money == 10 and signals == 1 and state.history.size() == old_history.size() + 1, "retry succeeds once")
	_check(service.purchase("ITEM-FLASHLIGHT", "company", "disk-retry").get("replayed", false) and signals == 1, "retry dedupe")
	_check(Store.clear(PATH) == OK, "clean fixture")
