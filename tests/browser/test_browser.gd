extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Browser = preload("res://systems/browser/browser_controller.gd")
const Resolver = preload("res://systems/browser/url_resolver.gd")
const PATH := "user://browser_test_profile.json"
const SHOP := "company.invalid/shop"
const HIDDEN := "afterhours.invalid"
const FLASH := "ITEM-FLASHLIGHT"
const RADIO := "ITEM-YESTERDAY-RADIO"
const COIN := "ITEM-ODD-COIN"
const SITE := "SITE-UNLISTED-COUNTER"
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
		_memory(state)
	state.free()
	print("Browser: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)

func _denied(view: Dictionary, label: String) -> void:
	var serialized := JSON.stringify(view)
	_check(view.status == "denied" and view.items.is_empty() and view.links.is_empty()
		and not serialized.contains(COIN) and not serialized.contains("Odd Coin")
		and not serialized.contains("ITEM-TEST-KEY") and not serialized.contains("RULE-02")
		and not serialized.contains("UNLISTED COUNTER"), label)

func _discovered(state: State) -> bool:
	return state.get_transaction_snapshot().extensions.get("browser", {}).get("discovered_sites", {}).get(SITE, false) == true

func _evidence(state: State) -> void:
	state.add_item("ITEM-TEST-KEY", "Story key")
	state.discover_rule("GS-TEST-002", "RULE-02", "Fixture evidence")

func _memory(state: State) -> void:
	_check(Resolver.normalize("  INTERNAL://COMPANY.INVALID/SHOP/  ") == SHOP, "canonical normalization")
	for invalid in ["", "https://example.com", "https://afterhours.invalid", "example.com", "file:///tmp/x",
		"company.invalid:80", "company.invalid/../shop", "company.invalid?x=1", "company.invalid#fragment",
		"company.invalid@other.invalid", "company.invalid//shop", "company.invalid/%2fshop"]:
		_check(Resolver.normalize(invalid).is_empty(), "reject: " + invalid)
	var browser := Browser.new(state)
	var home := browser.home()
	_check(home.status == "ok" and not browser.can_go_back() and home.links.size() == 1, "homepage")
	_check(not JSON.stringify(home).contains(HIDDEN) and not JSON.stringify(home).contains(COIN), "no public secret links")
	_check(browser.navigate("missing.invalid").status == "not_found", "unknown internal address")
	_check(browser.back().title == home.title, "back to home")
	_check(browser.navigate("https://example.com").status == "not_found", "external address denied")
	_check(browser.back().status == "ok", "back from invalid")
	var before := state.get_transaction_snapshot()
	_denied(browser.navigate(SHOP), "unemployed shop denied")
	_check(not browser.purchase(FLASH, "denied").ok and state.get_transaction_snapshot() == before, "unauthorized purchase immutable")
	_denied(browser.navigate(HIDDEN), "hidden denied without evidence")
	_check(not browser.history().has(HIDDEN) and not _discovered(state), "denied history and discovery excluded")
	state.add_item("ITEM-TEST-KEY", "Story key")
	_denied(browser.refresh(), "key alone insufficient")
	var snap := state.get_transaction_snapshot()
	snap.discoveries["GS-TEST-002"] = {"RULE-02": {"verified": false, "text": "Unverified fixture"}}
	_check(state.commit_transaction(snap.revision, {"discoveries": snap.discoveries}, "test_evidence").ok, "unverified fixture")
	_denied(browser.refresh(), "unverified rule insufficient")
	state.discover_rule("GS-TEST-002", "RULE-02", "Verified evidence")
	var hidden := browser.refresh()
	_check(hidden.status == "ok" and hidden.items.size() == 1 and _discovered(state), "eligible without employment or radio")
	_check(browser.history().has(HIDDEN), "eligible visit history")
	var after := state.get_transaction_snapshot()
	_check(browser.refresh().status == "ok" and state.get_transaction_snapshot() == after, "discovery idempotent")
	_check(browser.purchase(COIN, "no-money").get("error") == "insufficient_funds", "insufficient funds")
	var services := Services.create(state)
	_check(services.company.join_company().ok, "join through service")
	var shop := browser.navigate(SHOP)
	_check(shop.status == "ok" and shop.items.size() == 2, "authorized listing")
	var intent := browser.begin_purchase(FLASH)
	_check(intent.ok and browser.begin_purchase(FLASH).get("request_id") == intent.get("request_id"), "stable pending request")
	var request: String = intent.get("request_id", "missing")
	var receipt := browser.purchase(FLASH, request)
	_check(receipt.ok and receipt.get("price") == 25 and browser.balance() == 125, "catalogue purchase and balance")
	after = state.get_transaction_snapshot()
	_check(browser.purchase(FLASH, request).get("replayed", false) and state.get_transaction_snapshot() == after, "duplicate receipt no debit")
	_check(browser.purchase(RADIO, request).get("error") == "request_conflict", "request cannot change product")
	_check(browser.back().status == "ok" and browser.current_address() == HIDDEN, "back revalidates hidden")
	var coin := browser.purchase(COIN, "memory-coin")
	_check(coin.ok and coin.get("price") == 20 and browser.balance() == 105, "hidden purchase")
	snap = state.get_transaction_snapshot()
	var filtered: Array = []
	for item in snap.inventory:
		if item.id != "ITEM-TEST-KEY":
			filtered.append(item)
	_check(state.commit_transaction(snap.revision, {"inventory": filtered}, "test_revoke").ok, "revoke evidence fixture")
	_denied(browser.refresh(), "previous discovery does not authorize")
	_check(not browser.history().has(HIDDEN) and not browser.purchase(COIN, "new-coin").ok, "revoked history and purchase")
	_check(_discovered(state), "discovery retained after revocation")
	_check(ResourceLoader.exists("res://ui/browser/browser.tscn"), "browser scene exists")

func _seed(state: State) -> void:
	_check(Store.clear(PATH) == OK, "clear dedicated fixture")
	var services := Services.create(state)
	_check(services.company.join_company().ok, "disk join")
	var browser := Browser.new(state)
	browser.navigate(SHOP)
	var intent := browser.begin_purchase(FLASH)
	var request: String = intent.get("request_id", "missing")
	var before := state.get_transaction_snapshot()
	var old_history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	var staging := ProjectSettings.globalize_path(PATH + ".tmp")
	_check(DirAccess.make_dir_absolute(staging) == OK, "block purchase staging")
	_check(browser.purchase(FLASH, request).get("error") == "save_failed", "purchase save failure surfaced")
	_check(state.get_transaction_snapshot() == before and state.history == old_history
		and FileAccess.get_file_as_string(PATH) == bytes, "purchase rollback")
	_check(browser.begin_purchase(FLASH).get("request_id") == request, "retain failed request")
	_check(DirAccess.remove_absolute(staging) == OK, "unblock purchase staging")
	_check(browser.purchase(FLASH, request).ok and browser.balance() == 125, "retry same request")
	_check(browser.purchase(FLASH, request).get("replayed", false) and browser.balance() == 125, "retry receipt deduplication")
	_evidence(state)
	before = state.get_transaction_snapshot()
	bytes = FileAccess.get_file_as_string(PATH)
	_check(DirAccess.make_dir_absolute(staging) == OK, "block discovery staging")
	var denied := browser.navigate(HIDDEN)
	_check(denied.status == "save_failed" and denied.items.is_empty(), "discovery failure no stock")
	_check(not _discovered(state) and state.get_transaction_snapshot() == before and FileAccess.get_file_as_string(PATH) == bytes, "discovery rollback")
	_check(DirAccess.remove_absolute(staging) == OK, "unblock discovery staging")
	_check(browser.navigate(HIDDEN).status == "ok" and _discovered(state), "discovery retry")
	_check(browser.purchase(COIN, "disk-coin").ok and browser.balance() == 105, "disk coin")

func _restart(state: State) -> void:
	if not state.load_game():
		_check(false, "reload in separate process")
		return
	var browser := Browser.new(state)
	var before := state.get_transaction_snapshot()
	var old_history := state.history.duplicate(true)
	_check(_discovered(state) and browser.balance() == 105, "discovery and balance survive restart")
	_check(state.has_item(FLASH) and state.has_item(COIN), "purchased inventory survives")
	_check(browser.home().status == "ok" and not browser.history().has(HIDDEN), "session history not persisted")
	_check(browser.navigate(HIDDEN).status == "ok", "eligible hidden reopen")
	_check(browser.purchase(COIN, "disk-coin").get("replayed", false), "durable receipt replay")
	_check(state.get_transaction_snapshot() == before and state.history == old_history, "restart no duplicate discovery or purchase")
	_check(Store.clear(PATH) == OK, "cleanup isolated fixture")
