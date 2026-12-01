extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Browser = preload("res://systems/browser/browser_controller.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const Layout = preload("res://content/housing/starter_layout.gd")
const PATH := "user://stage_c_test_profile.json"
const DORM := "res://scenes/dorm/starter_dorm.tscn"
const WEB := "res://ui/browser/browser.tscn"
const TERMINAL := "res://scenes/boot/boot.tscn"
const SHOP := "company.invalid/shop"
const RADIO := "ITEM-YESTERDAY-RADIO"
const COIN := "ITEM-ODD-COIN"
const FLASH := "ITEM-FLASHLIGHT"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--test-memory"):
		_check(false, "explicit isolation required")
	elif args.has("scenes"):
		await _scenes()
	else:
		var state := State.new()
		state._save_path = PATH
		if args.has("seed"):
			_seed(state)
		elif args.has("check"):
			_restart(state)
		else:
			_check(false, "explicit phase required")
		state.free()
	print("Stage C (%s): %d failure(s)" % ["seed" if args.has("seed") else ("check" if args.has("check") else "scenes"), failures])
	quit(0 if failures == 0 else 1)

func _seed(state: State) -> void:
	_check(Store.clear(PATH) == OK, "clear Stage C profile")
	var services := Services.create(state)
	var browser := Browser.new(state)
	var housing := Housing.new(state)
	_check(not housing.can_enter() and browser.navigate(SHOP).status == "denied", "fresh employee housing and shop denied")
	_check(services.company.join_company().ok and housing.can_enter(), "employment grants dorm")
	_check(browser.navigate(SHOP).status == "ok", "authorized storefront")
	var flash := browser.purchase(FLASH, "stage-c-flash")
	var radio := browser.purchase(RADIO, "stage-c-radio")
	_check(flash.ok and flash.get("price") == 25 and radio.ok and radio.get("price") == 45 and browser.balance() == 80, "catalogue-backed purchases through browser")
	if not radio.ok or not flash.ok:
		return
	var id: String = radio.instance_id
	var owned := state.inventory.duplicate(true)
	_check(housing.place(id, Vector2i(3,3)).ok and housing.move(id, Vector2i(4,3)).ok, "place and move exact purchased radio")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	_check(not housing.place(flash.instance_id, Vector2i(4,3)).ok and not housing.place("fake", Vector2i(5,3)).ok and state.get_transaction_snapshot() == before and state.history == history, "occupied and unowned placement rejected atomically")
	_check(housing.remove(id).ok and housing.place(id, Vector2i(4,3)).ok and state.inventory == owned, "remove and replace without inventory duplication")
	var clue := housing.inspect(id, "integration-day")
	var text: String = clue.get("text", "")
	_check(clue.ok and clue.get("address") == "afterhours.invalid" and text.contains("afterhours.invalid") and housing.inspect(id, "integration-day").get("text") == text, "radio deterministic clue")
	var address: String = clue.get("address", "")
	before = state.get_transaction_snapshot()
	var denied := browser.navigate(address)
	_check(denied.status == "denied" and denied.items.is_empty() and denied.product_copy.is_empty() and not JSON.stringify(denied).contains(COIN) and state.get_transaction_snapshot() == before, "radio clue alone grants no hidden access")
	# Explicit test-only Story evidence; actual Story scenes run in Wave 01 suite.
	state.add_item("ITEM-TEST-KEY", "Fixture key", {"story_id": "GS-TEST-001"})
	_check(browser.refresh().status == "denied", "key alone denied after clue")
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture verified rule")
	var view := browser.refresh()
	_check(view.status == "ok" and view.items.size() == 1 and view.items[0].id == COIN, "verified evidence unlocks radio address")
	var coin := browser.purchase(COIN, "stage-c-coin")
	_check(coin.ok and coin.get("price") == 20 and browser.balance() == 60, "hidden purchase at catalogue price")
	before = state.get_transaction_snapshot()
	history = state.history.duplicate(true)
	_check(browser.purchase(COIN, "stage-c-coin").get("replayed", false) and state.get_transaction_snapshot() == before and state.history == history, "hidden retry unchanged")
	_check(browser.navigate("https://afterhours.invalid").status == "not_found" and browser.navigate("file:///tmp/x").status == "not_found", "external schemes rejected")
	_check(state.extensions.residence.radio_clue == address and state.extensions.browser.discovered_sites.get("SITE-UNLISTED-COUNTER") == true and Inventory.owns_instance(state, id), "residence and browser discoveries coexist")
	_check(state.inventory.size() == 4, "four owned instances including Story key")

func _restart(state: State) -> void:
	_check(state.load_game(), "separate process loads Stage C")
	var services := Services.create(state)
	var housing := Housing.new(state)
	var browser := Browser.new(state)
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	var receipts: Dictionary = before.extensions.get("economy", {}).get("purchase_receipts", {})
	var id: String = receipts.get("stage-c-radio", {}).get("instance_id", "")
	var placements := housing.list_placements()
	_check(housing.can_enter() and placements.size() == 1 and placements[0].instance_id == id and placements[0].cell == Vector2i(4,3) and Inventory.owns_instance(state, id), "placement references same owned instance after restart")
	var clue := housing.inspect(id, "integration-day")
	_check(clue.ok and clue.get("address") == "afterhours.invalid" and before.extensions.residence.radio_clue == clue.get("address"), "radio clue persisted")
	_check(browser.navigate(clue.get("address", "")).status == "ok" and before.extensions.browser.discovered_sites.get("SITE-UNLISTED-COUNTER") == true, "browser discovery persisted")
	_check(browser.purchase(COIN, "stage-c-coin").get("replayed", false), "hidden receipt replay")
	_check(browser.navigate(SHOP).status == "ok" and browser.purchase(RADIO, "stage-c-radio").get("instance_id") == id and browser.purchase(FLASH, "stage-c-flash").get("replayed", false), "company receipts replay")
	_check(services.company.join_company().get("already_joined", false) and state.employee.money == 60 and state.inventory.size() == 4 and receipts.size() == 3, "no duplicate rewards")
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "restart replay no mutation or disk write")
	_check(Store.clear(PATH) == OK, "cleanup Stage C profile")

func _scenes() -> void:
	# Actual SceneTree navigation with memory-only autoload, not a fake callback.
	var state := root.get_node("GameState") as State
	var services := Services.create(state)
	_check(change_scene_to_file(DORM) == OK, "open denied dorm scene")
	await scene_changed
	var dorm = current_scene
	_check(dorm.scene_file_path == DORM and dorm.exploration == null, "denied scene exposes no exploration")
	dorm._return_to_terminal()
	await scene_changed
	_check(current_scene.scene_file_path == TERMINAL, "denied dorm returns to terminal")
	_check(services.company.join_company().ok, "scene fixture join")
	_check(change_scene_to_file(WEB) == OK, "open real browser scene")
	await scene_changed
	var web = current_scene
	_check(web.scene_file_path == WEB and web.controller.current_address() == Browser.HOME, "browser opens home")
	web._navigate(SHOP)
	web._begin(RADIO)
	web._submit()
	_check(state.employee.money == 105 and state.has_item(RADIO), "browser scene confirmation buys radio")
	web._return()
	await scene_changed
	_check(current_scene.scene_file_path == TERMINAL, "browser returns to terminal")
	_check(change_scene_to_file(DORM) == OK, "open entitled dorm scene")
	await scene_changed
	dorm = current_scene
	var owned := Inventory.list_owned(state, RADIO)
	_check(dorm.exploration != null and owned.size() == 1, "dorm renders owned radio")
	if dorm.exploration != null and owned.size() == 1:
		_check(dorm.housing.place(owned[0].instance_id, Vector2i(4,3)).ok, "scene places browser purchase")
		_check(dorm.exploration.enter_room(Layout.ROOM, Vector2i(3,3)) and dorm.exploration.interact_nearby(), "scene interaction with radio")
		_check(state.extensions.residence.get("radio_clue") == "afterhours.invalid", "scene interaction writes clue")
	dorm._return_to_terminal()
	await scene_changed
	_check(current_scene.scene_file_path == TERMINAL, "entitled dorm returns to terminal")
