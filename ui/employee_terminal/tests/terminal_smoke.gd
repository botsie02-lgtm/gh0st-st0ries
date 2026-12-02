extends Node
## Run with --test-memory; --integration-test seed/check exercises disk relaunch.

const BOOT := "res://scenes/boot/boot.tscn"
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VN := "res://gameplay/visual_novel/vn_story.tscn"
const DORM := "res://scenes/dorm/starter_dorm.tscn"
const WEB := "res://ui/browser/browser.tscn"
const State = preload("res://core/game_state.gd")
const Opening = preload("res://systems/onboarding/onboarding_service.gd")
const STARTUP := "res://scenes/startup/startup.tscn"
const Services = preload("res://systems/services/employee_services.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const RADIO := "ITEM-YESTERDAY-RADIO"
const FLASH := "ITEM-FLASHLIGHT"
const COIN := "ITEM-ODD-COIN"
const PROFILE := "user://integration_wave01_profile.json"
const MANIFEST := "user://wave02_acceptance_manifest.json"
const MISSING := "res://ui/employee_terminal/tests/nonexistent_destination.tscn"

var _failures := 0
var _integration := false
var _terminal_mode: Window.ContentScaleMode

func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)


func _button(node: Node, caption: String) -> Button:
	if node is Button:
		var button := node as Button
		if button.text == caption:
			return button
	for child in node.get_children():
		var found := _button(child, caption)
		if found != null:
			return found
	return null


func _contains(node: Node, fragment: String) -> bool:
	if node is Label:
		var label := node as Label
		if label.text.contains(fragment):
			return true
	for child in node.get_children():
		if _contains(child, fragment):
			return true
	return false


func _press(node: Node, caption: String) -> bool:
	var button := _button(node, caption)
	var enabled := is_instance_valid(button) and not button.disabled
	_check(enabled, "Action available: " + caption)
	if enabled:
		button.pressed.emit()
	return enabled


func _finish() -> void:
	print("Terminal smoke failures: %d" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _run() -> void:
	var tree := get_tree()
	# The runner survives scene transitions; the current test scene does not.
	reparent(tree.root)
	var watchdog := tree.create_timer(90.0)
	watchdog.timeout.connect(func() -> void:
		_check(false, "Smoke test timed out")
		_finish()
	)
	var args := OS.get_cmdline_user_args()
	_integration = args.has("--integration-test")
	if _integration and not args.has("seed") and not args.has("check"):
		_check(false, "Specify integration seed or check")
		_finish()
		return
	if _integration and args.has("seed"):
		_check(GameState.reset_local_profile() == OK, "Reset integration-only profile")
	var initial_mode := tree.root.content_scale_mode
	var initial_aspect := tree.root.content_scale_aspect
	var initial_size := tree.root.content_scale_size
	var initial_factor := tree.root.content_scale_factor
	if not _integration:
		await _opening_ui(tree)
		_check(GameState.reset_local_profile() == OK, "Reset isolated memory profile for unchanged Wave 02 tests")
	var error := tree.change_scene_to_file(BOOT)
	_check(error == OK, "Boot scene loads")
	if error != OK:
		_finish()
		return
	await tree.scene_changed
	await tree.process_frame
	var terminal := tree.current_scene
	_terminal_mode = tree.root.content_scale_mode
	if args.has("--wave02-final"):
		if not _integration:
			_check(false, "Wave 02 requires isolated disk integration switch")
		elif args.has("seed"):
			await _final_seed(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		else:
			await _final_check(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		_finish()
		return
	if _integration and args.has("check"):
		_verify_progression(1)
		_press(terminal, "Inventory")
		_check(_contains(terminal, "Unregistered Brass Key") and _contains(terminal, "Unanswered Call Register Page"), "Restarted terminal shows both items")
		_press(terminal, "Archive")
		_check(_contains(terminal, "RULE-01") and _contains(terminal, "RULE-02"), "Restarted terminal shows both rules")
		await _replay(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		_verify_progression(2)
		_finish()
		return
	if not _integration:
		var life_ok: bool = await _employee_life(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		if not life_ok:
			_finish()
			return
		terminal = tree.current_scene
	_check(_contains(terminal, str(GameState.employee.name)), "Dashboard reflects employee name")
	_check(_contains(terminal, str(GameState.employee.id)), "Dashboard reflects employee ID")
	_press(terminal, "Messages")
	_check(_contains(terminal, "Hazard allowance pending"), "Messages contain corporate notices")
	_press(terminal, "Personnel")
	_check(_contains(terminal, "Employee file"), "Personnel profile opens")

	# History-only changes have no signal in foundation.
	GameState.record_event("ui_smoke_marker", {"note": "Live history refresh marker"})
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	_check(_contains(terminal, "Live history refresh marker"), "Open page refreshes history-only events")
	_press(terminal, "Archive")
	_check(_contains(terminal, "Story activity"), "Archive opens")
	_press(terminal, "Inventory")
	_check(_contains(terminal, "registered item(s)"), "Inventory opens")
	_press(terminal, "Assignments")
	if not ResourceLoader.exists(VN, "PackedScene"):
		var unavailable := _button(terminal, "Not installed")
		_check(is_instance_valid(unavailable) and unavailable.disabled, "Absent VN is visibly disabled")
	else:
		var vn_button := terminal.find_child("DeployVisualNovel", true, false) as Button
		_check(is_instance_valid(vn_button) and not vn_button.disabled, "Installed VN assignment enabled")

	var prior_items := GameState.inventory.size()
	if not _press(terminal, "Deploy to Story"):
		_finish()
		return
	# A successful change immediately clears current_scene; a failure leaves it intact.
	if tree.current_scene == terminal:
		_check(false, "Top-down deployment accepted")
		_finish()
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check(story.scene_file_path == TOP_DOWN, "Top-down assignment routes to existing scene")
	_check(tree.root.content_scale_mode == initial_mode and tree.root.content_scale_aspect == initial_aspect
		and tree.root.content_scale_size == initial_size and is_equal_approx(tree.root.content_scale_factor, initial_factor),
		"Gameplay receives original window scaling")
	if not _explore(story, true):
		_finish()
		return
	_check(GameState.inventory.size() == prior_items + 1, "Story adds persistent inventory entry")
	_check(GameState.has_rule("GS-TEST-001", "RULE-01"), "Story records field rule")
	if not _press(story, "RETURN / ABORT"):
		_finish()
		return
	if tree.current_scene == story:
		_check(false, "Return accepted")
		_finish()
		return
	await tree.scene_changed
	terminal = tree.current_scene
	_check(terminal.scene_file_path == BOOT, "Returns to original boot path")
	_press(terminal, "Inventory")
	_check(_contains(terminal, "Unregistered Brass Key"), "Recovered item is visible")
	_press(terminal, "Inspect record")
	_check(_contains(terminal, "REGISTERED METADATA"), "Item detail opens")
	if not _integration:
		GameState.add_item("UI-SMOKE", "Live refresh test item", {"prototype": true})
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		_check(_contains(terminal, "Live refresh test item"), "Open inventory refreshes on state_changed")
	_press(terminal, "Archive")
	_check(_contains(terminal, "RULE-01"), "Discovered rule is visible")
	_check(_contains(terminal, "Story Completed"), "Story completion is visible")
	_press(terminal, "Personnel")
	_check(_contains(terminal, "Item Acquired"), "Career history reflects acquisition")
	_check(tree.root.content_scale_mode == _terminal_mode, "Terminal scaling restored on return")
	if _integration:
		await _play_vn(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		_verify_progression(1)
	_finish()

## Stage D runs in the existing isolated memory phase; disk seed/replay stays intact.
func _named(node: Node, id: String) -> Button:
	return node.find_child(id, true, false) as Button


func _named_press(node: Node, id: String) -> bool:
	var button := _named(node, id)
	var enabled := is_instance_valid(button) and not button.disabled
	_check(enabled, "Action available: " + id)
	if enabled:
		button.pressed.emit()
	return enabled


func _disabled(node: Node, id: String) -> bool:
	var button := _named(node, id)
	return is_instance_valid(button) and button.disabled


func _employee_life(tree: SceneTree, mode: int, aspect: int, initial_size: Vector2i, factor: float) -> bool:
	print("Stage D employee-life terminal regression")
	var state := GameState as State
	var services := Services.create(state)
	var housing := Housing.new(state)
	var terminal := tree.current_scene
	var ui: Node = terminal.get_node("EmployeeTerminal")
	_check(services.company.get_employment().is_empty() and state.employee.money == 0 and state.inventory.is_empty(), "Fresh unemployed employee fixture")
	_check(_contains(terminal, "No active employment") and _contains(terminal, "$0 game dollars"), "Dashboard shows unemployed status and zero balance")
	_check(_disabled(terminal, "OpenDorm") and _contains(terminal, "no active dorm entitlement"), "Unemployed dorm disabled with explanation")
	var before := state.get_transaction_snapshot()
	ui.call("_open_dorm")
	_check(tree.current_scene == terminal and state.get_transaction_snapshot() == before, "Denied dorm keeps terminal and state")
	_check(not bool(ui.call("_open_scene", MISSING)) and tree.current_scene == terminal, "Missing destination fails without leaving terminal")
	_check(_contains(terminal, "module not installed"), "Missing scene feedback displayed")
	if not _named_press(terminal, "OpenInternet") or tree.current_scene == terminal:
		_check(false, "Unemployed browser transition accepted")
		return false
	await tree.scene_changed
	var web := tree.current_scene
	_check(web.scene_file_path == WEB and _contains(web, "Local Network / Directory"), "Public browser opens before employment")
	_check(state.get_transaction_snapshot() == before, "Directory entry does not mutate state")
	if not _press(web, "Terminal") or tree.current_scene == web:
		_check(false, "Public browser return accepted")
		return false
	await tree.scene_changed
	terminal = tree.current_scene
	_check(terminal.scene_file_path == BOOT and tree.root.content_scale_mode == _terminal_mode, "Browser returns to responsive terminal")
	ui = terminal.get_node("EmployeeTerminal")
	if not _named_press(terminal, "ReviewEmployment"):
		return false
	_check(_contains(terminal, "Local Contractor") and _contains(terminal, "Trainee") and _contains(terminal, "$150 game dollars") and _contains(terminal, "Starter dorm entitlement"), "Recruitment shows authored offer")
	# Change eligibility after the offer was rendered. Live service checks must win.
	state.update_employee({"money": State.MAX_SAFE_INT})
	var failed_before := state.get_transaction_snapshot()
	var failed_history := state.history.size()
	ui.call("_accept_employment")
	_check(state.get_transaction_snapshot() == failed_before and state.history.size() == failed_history, "Rejected employment leaves committed state unchanged")
	_check(_contains(terminal, "balance limit"), "Rejected employment explains failure")
	state.update_employee({"money": 0})
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	if not _named_press(terminal, "AcceptEmployment"):
		return false
	_check(services.company.is_employed_by() and state.employee.money == 150, "Employment commits one stipend")
	_check(_contains(terminal, "Stipend credited: $150") and _contains(terminal, "$150 game dollars"), "Employment success and balance shown")
	var joined := state.get_transaction_snapshot()
	var joined_events := state.history.size()
	ui.call("_accept_employment")
	_check(state.get_transaction_snapshot() == joined and state.history.size() == joined_events, "Repeated acceptance is idempotent")
	_check(_disabled(terminal, "AcceptEmployment") and _contains(terminal, "Balance unchanged"), "Existing employment disables further acceptance")
	_press(terminal, "Dashboard")
	_check(_contains(terminal, "Employed") and _contains(terminal, "Trainee") and _contains(terminal, "$150 game dollars") and _contains(terminal, "Company Joined"), "Dashboard shows committed employment and activity")
	var missing_status: Dictionary = ui.call("_accommodation_status", MISSING)
	_check(not missing_status.ok and str(missing_status.text).contains("not installed"), "Entitled dorm with missing scene is unavailable")
	state.update_employee({"status": "INACTIVE"})
	ui.call("_open_dorm")
	_check(tree.current_scene == terminal and _contains(terminal, "no active dorm entitlement"), "Stale dorm action cannot bypass revoked entitlement")
	state.update_employee({"status": "ACTIVE"})
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	if not _named_press(terminal, "OpenInternet") or tree.current_scene == terminal:
		_check(false, "Employed browser transition accepted")
		return false
	await tree.scene_changed
	web = tree.current_scene
	_check(web.scene_file_path == WEB, "Employed browser opens")
	web.call("_navigate", "company.invalid/shop")
	web.call("_begin", RADIO)
	web.call("_submit")
	_check(state.employee.money == 105 and state.has_item(RADIO), "Browser service purchase commits radio and balance")
	if not _press(web, "Terminal") or tree.current_scene == web:
		_check(false, "Employed browser return accepted")
		return false
	await tree.scene_changed
	terminal = tree.current_scene
	_check(terminal.scene_file_path == BOOT and _contains(terminal, "$105 game dollars"), "Dashboard reflects purchase on return")
	if not _named_press(terminal, "OpenDorm") or tree.current_scene == terminal:
		_check(false, "Entitled dorm transition accepted")
		return false
	await tree.scene_changed
	var dorm := tree.current_scene
	_check(dorm.scene_file_path == DORM and is_instance_valid(dorm.get("exploration")), "Authorized dorm opens exploration")
	_check_scale(tree, mode, aspect, initial_size, factor)
	var owned := Inventory.list_owned(state, RADIO)
	if owned.size() != 1:
		_check(false, "One radio instance owned")
		return false
	var instance_id: String = owned[0].instance_id
	_check(housing.place(instance_id, Vector2i(4, 3)).ok, "Housing service places exact owned instance")
	dorm.call("_return_to_terminal")
	if tree.current_scene == dorm:
		_check(false, "Dorm return accepted")
		return false
	await tree.scene_changed
	terminal = tree.current_scene
	_check(terminal.scene_file_path == BOOT and tree.root.content_scale_mode == _terminal_mode, "Dorm returns to responsive terminal")
	_press(terminal, "Inventory")
	_check(_contains(terminal, "Yesterday's Radio") and _contains(terminal, "Anomalous") and _contains(terminal, instance_id), "Inventory shows category and stable instance")
	_check(_contains(terminal, "Placed in dorm (4, 3) / still owned"), "Placed furniture remains visible and owned")
	_named_press(terminal, "Inspect_" + instance_id.sha256_text())
	_check(_contains(terminal, "PROVENANCE") and _contains(terminal, "purchase"), "Ownership provenance visible in detail")
	_check(housing.remove(instance_id).ok, "Remove placement without removing inventory")
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	_check(_contains(terminal, "Not placed") and _contains(terminal, instance_id) and _contains(terminal, "REGISTERED METADATA"), "Open inventory refresh preserves instance and inspection")
	_check(Inventory.owns_instance(state, instance_id), "Furniture remains owned after removal")
	_press(terminal, "Dashboard")
	print("Stage D employee-life checks completed")
	return true


## Wave 03 UI coverage is executed by the existing isolated terminal memory phase.
func _opening_arrived(tree: SceneTree, path: String) -> bool:
	# Startup itself makes a second, deferred transition. Allow scene/audio lifecycle
	# processing, then inspect the actual current scene (not the first signal).
	await tree.create_timer(0.20).timeout
	var ok := tree.current_scene != null and tree.current_scene.scene_file_path == path
	_check(ok, "Opening UI arrived at " + path)
	return ok


func _opening_enter(tree: SceneTree, destination: String, expected: String) -> bool:
	_check(tree.change_scene_to_file(destination) == OK, "Opening UI request " + destination)
	return await _opening_arrived(tree, expected)


func _opening_ui(tree: SceneTree) -> void:
	var state := GameState as State
	var service := Opening.new(state)
	var initial := state.get_transaction_snapshot()
	var initial_events := state.history.size()
	_check(ProjectSettings.get_setting("application/run/main_scene") == STARTUP, "Startup is configured as main scene")
	if not await _opening_enter(tree, STARTUP, Opening.IDENTITY_PATH):
		return
	_check(state.get_transaction_snapshot() == initial and state.history.size() == initial_events, "Fresh startup routing is read-only")
	var creation := tree.current_scene
	var alias := creation.find_child("FictionalName", true, false) as LineEdit
	var pronouns := creation.find_child("Pronouns", true, false) as OptionButton
	var preview := creation.find_child("PlayerPreview", true, false) as TextureRect
	if alias == null or pronouns == null or preview == null:
		_check(false, "Identity controls exist")
		return
	for index in range(3):
		_named_press(creation, "Preset%d" % (index + 1))
		var texture := preview.texture as AtlasTexture
		_check(texture != null and texture.region == Rect2(16, 0, 16, 24) and texture.atlas.resource_path.ends_with("player-0%d.svg" % (index + 1)), "Actual appearance preview %d" % (index + 1))
		var detached := State.new()
		var fixture := Opening.new(detached)
		_check(fixture.save_identity("Preset alias", "", Opening.APPEARANCE_IDS[index]).ok and fixture.get_status().identity.appearance_id == Opening.APPEARANCE_IDS[index], "Preset saves through service")
		detached.free()
	_named_press(creation, "SaveIdentity")
	_check(tree.current_scene == creation and state.get_transaction_snapshot() == initial and _contains(creation, "Enter a fictional name"), "Empty identity rejected without writing or navigation")
	alias.text = "  Fictional Rain  "
	pronouns.select(3)
	# Test the same write-blocked condition used by protected future saves.
	state._writes_blocked = true
	_named_press(creation, "SaveIdentity")
	state._writes_blocked = false
	_check(tree.current_scene == creation and state.get_transaction_snapshot() == initial and _contains(creation, "Identity not saved"), "Identity save failure stays on form and retains progress")
	_named_press(creation, "DeferIdentity")
	if not await _opening_arrived(tree, BOOT):
		return
	_check(service.get_status().deferred and service.get_status().phase == "identity", "Deferral persists identity checkpoint")
	if not await _opening_enter(tree, STARTUP, BOOT):
		return
	_named_press(tree.current_scene, "ResumeOnboarding")
	if not await _opening_arrived(tree, Opening.IDENTITY_PATH):
		return
	creation = tree.current_scene
	alias = creation.find_child("FictionalName", true, false) as LineEdit
	pronouns = creation.find_child("Pronouns", true, false) as OptionButton
	alias.text = "  Fictional Rain  "
	pronouns.select(3)
	_named_press(creation, "Preset3")
	_named_press(creation, "SaveIdentity")
	if not await _opening_arrived(tree, Opening.ROUTE_ZERO_PATH):
		return
	_check(service.get_status().phase == "route_zero" and state.employee.name == "Fictional Rain" and service.get_status().identity.appearance_id == "PLAYER-03" and service.get_status().identity.pronoun_id == "they/them", "Identity committed before actual Route Zero")
	if not await _opening_enter(tree, STARTUP, Opening.ROUTE_ZERO_PATH):
		return
	# Stage B exercises real encounter and intake choices. Advance via their
	# authoritative service APIs here solely to isolate the terminal routing test.
	_check(service.complete_step("route_zero").ok, "Fixture checkpoint route completed")
	if not await _opening_enter(tree, STARTUP, Opening.OFFICE_PATH):
		return
	_check(service.complete_step("intake").ok, "Fixture intake completed")
	_check(Services.create(state).company.join_company().ok, "Fixture company joins once")
	_check(service.complete_step("orientation").ok, "Fixture orientation completed")
	var completed := state.get_transaction_snapshot()
	if not await _opening_enter(tree, STARTUP, BOOT):
		return
	_check(_contains(tree.current_scene, "Fictional Rain") and _contains(tree.current_scene, "Onboarding complete") and _contains(tree.current_scene, "$150 game dollars"), "Completed dashboard projects identity and balance")
	_named_press(tree.current_scene, "OpenOffice")
	if not await _opening_arrived(tree, Opening.OFFICE_PATH):
		return
	_check(bool(tree.current_scene.call("request_departure")), "Completed office return accepted")
	if not await _opening_arrived(tree, BOOT):
		return
	_check(state.get_transaction_snapshot() == completed and state.employee.money == 150, "Completed office visit does not reopen or award employment")
	_check(state.reset_local_profile() == OK, "Isolate legacy UI fixture")
	state.update_employee({"name": "Legacy alias", "money": 81})
	var legacy := state.get_transaction_snapshot()
	if not await _opening_enter(tree, STARTUP, BOOT):
		return
	_check(state.get_transaction_snapshot() == legacy and _contains(tree.current_scene, "Legacy alias"), "Progressed legacy bypass read-only")
	_named_press(tree.current_scene, "OptInOnboarding")
	if not await _opening_arrived(tree, Opening.IDENTITY_PATH):
		return
	_check(state.employee.money == 81 and state.employee.name == "Legacy alias" and service.get_status().phase == "identity", "Voluntary opt-in retains career")
	_check(state.reset_local_profile() == OK, "Isolate invalid record fixture")
	var snap := state.get_transaction_snapshot()
	_check(state.commit_transaction(snap.revision, {"extensions": {"onboarding": {"employee_id": "wrong"}}}, "test_invalid_opening").ok, "Malformed checkpoint fixture")
	var invalid := state.get_transaction_snapshot()
	if not await _opening_enter(tree, STARTUP, BOOT):
		return
	_check(state.get_transaction_snapshot() == invalid and _disabled(tree.current_scene, "ResumeOnboarding"), "Invalid startup bypass retains malformed state and disables resume")
	print("Wave 03 startup/character creation UI checks completed")


func _walk(controller: Node, direction: Vector2i, steps: int) -> bool:
	for i in range(steps):
		if not controller.try_step(direction):
			_check(false, "Walk blocked at step %d" % i)
			return false
	return true


func _explore(story: Node, expect_key: bool) -> bool:
	var controller = story.get("exploration")
	if not is_instance_valid(controller):
		_check(false, "Exploration controller exists")
		return false
	# Follow a walkable path from receiving to bay 03; no reward method calls.
	var reached: bool = _walk(controller, Vector2i.RIGHT, 11) and _walk(controller, Vector2i.UP, 3) and controller.interact_nearby()
	_check(reached and controller.room_id == "storage", "Walk through storage door")
	if not reached:
		return false
	reached = _walk(controller, Vector2i.UP, 1) and _walk(controller, Vector2i.RIGHT, 10)
	_check(reached, "Walk to key")
	if not reached:
		return false
	_check(controller.interact_nearby() == expect_key, "Unique key pickup availability")
	_check(GameState.has_item("ITEM-TEST-KEY") and GameState.has_rule("GS-TEST-001", "RULE-01"), "Shared storage rewards")
	return true


func _deploy_named(terminal: Node, button_name: String) -> bool:
	_press(terminal, "Assignments")
	var button := terminal.find_child(button_name, true, false) as Button
	var enabled := is_instance_valid(button) and not button.disabled
	_check(enabled, "Deploy " + button_name)
	if enabled:
		button.pressed.emit()
	return enabled


func _check_scale(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	_check(tree.root.content_scale_mode == mode and tree.root.content_scale_aspect == aspect
		and tree.root.content_scale_size == size and is_equal_approx(tree.root.content_scale_factor, factor),
		"Story receives gameplay scaling")


func _play_vn(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	var terminal := tree.current_scene
	if not _deploy_named(terminal, "DeployVisualNovel") or tree.current_scene == terminal:
		_check(false, "VN transition accepted")
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check(story.scene_file_path == VN, "VN scene deployed")
	_check_scale(tree, mode, aspect, size, factor)
	if not _press(story, "CONTINUE  >") or not _press(story, "Investigate the line."):
		return
	if not _press(story, "Open the cabinet with the unregistered brass key."):
		return
	if not _press(story, "CONTINUE  >") or not _press(story, "FILE REPORT"):
		return
	_check(_contains(story, "CABINET_OPENED"), "Alternate ending report filed")
	if not _press(story, "RETURN TO EMPLOYEE TERMINAL") or tree.current_scene == story:
		_check(false, "VN return accepted")
		return
	await tree.scene_changed
	_check(tree.current_scene.scene_file_path == BOOT, "VN returns to terminal")
	_check(tree.root.content_scale_mode == _terminal_mode, "Terminal scale restored after VN")
	_press(tree.current_scene, "Inventory")
	_check(_contains(tree.current_scene, "Unanswered Call Register Page"), "VN reward visible in terminal")
	_press(tree.current_scene, "Archive")
	_check(_contains(tree.current_scene, "RULE-02"), "VN discovery visible in terminal")


func _replay(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	var terminal := tree.current_scene
	if not _deploy_named(terminal, "DeployTopDown") or tree.current_scene == terminal:
		_check(false, "Replay storage deployment accepted")
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check_scale(tree, mode, aspect, size, factor)
	if not _explore(story, false):
		return
	if not _press(story, "RETURN / ABORT") or tree.current_scene == story:
		_check(false, "Replay return accepted")
		return
	await tree.scene_changed
	await _play_vn(tree, mode, aspect, size, factor)


func _verify_progression(expected_runs: int) -> void:
	for item_id in ["ITEM-TEST-KEY", "ITEM-TEST-CALL-REGISTER"]:
		var count := 0
		for item in GameState.inventory:
			if item.id == item_id:
				count += 1
		_check(count == 1, "Exactly one " + item_id)
	_check(GameState.has_rule("GS-TEST-001", "RULE-01"), "Storage rule retained")
	_check(GameState.has_rule("GS-TEST-002", "RULE-02"), "VN rule retained")
	for story_id in ["GS-TEST-001", "GS-TEST-002"]:
		var deployed := 0
		var completed := 0
		var discoveries := 0
		for event in GameState.history:
			if event.payload.get("story_id") != story_id:
				continue
			match event.type:
				"story_deployed":
					deployed += 1
				"story_completed":
					if event.payload.get("outcome") == ("recovered" if story_id == "GS-TEST-001" else "cabinet_opened"):
						completed += 1
				"rule_discovered":
					discoveries += 1
		_check(deployed == expected_runs and completed == expected_runs, "Deployment and outcome history: " + story_id)
		_check(discoveries == 1, "One discovery event: " + story_id)
	_check(GameState.last_save_error == OK, "Progression autosave succeeded")


## Worker 06: separate disk-backed full employee-life acceptance, no fabricated Story evidence.
func _travel(tree: SceneTree, button_id: String, destination: String) -> bool:
	var old := tree.current_scene
	if not _named_press(old, button_id) or tree.current_scene == old:
		_check(false, "Transition accepted: " + destination)
		return false
	await tree.scene_changed
	await tree.process_frame
	var ok := tree.current_scene.scene_file_path == destination
	_check(ok, "Reached " + destination)
	return ok

func _return_web(tree: SceneTree) -> bool:
	var web := tree.current_scene
	if not _press(web, "Terminal") or tree.current_scene == web:
		_check(false, "Browser return accepted")
		return false
	await tree.scene_changed
	await tree.process_frame
	var ok := tree.current_scene.scene_file_path == BOOT and tree.root.content_scale_mode == _terminal_mode
	_check(ok, "Browser returns to terminal with restored scale")
	return ok

func _buy(web: Node, item_id: String) -> void:
	web.call("_begin", item_id)
	_press(web, "Confirm / retry")

func _events(kind: String) -> int:
	var count := 0
	for event in GameState.history:
		if event.type == kind:
			count += 1
	return count

func _identity() -> Dictionary:
	var ids := {}
	for item in GameState.inventory:
		ids[item.id] = item.instance_id
	return ids

func _verify_life(expected_runs: int) -> void:
	var state := GameState as State
	var services := Services.create(state)
	var housing := Housing.new(state)
	var employment: Dictionary = services.company.get_employment()
	_check(employment.get("rank") == "TRAINEE" and services.company.has_accommodation_entitlement() and services.company.can_access_company_shop(), "Trainee rank and scoped entitlements")
	_check(state.employee.money == 60 and state.inventory.size() == 5 and _identity().size() == 5, "Final balance 60 and five distinct definition IDs")
	var receipts: Dictionary = state.extensions.get("economy", {}).get("purchase_receipts", {})
	_check(receipts.size() == 3 and _events("item_purchased") == 3 and _events("company_joined") == 1, "Exactly three purchase receipts and one employment event")
	var ids := {}
	for item in state.inventory:
		ids[item.instance_id] = true
		var ownership := Inventory.ownership(state, item.instance_id)
		_check(ownership.get("owner_id") == state.employee.id and not item.instance_id.is_empty(), "Owned stable instance: " + item.id)
		if item.id in [FLASH, RADIO, COIN]:
			var provenance: Dictionary = ownership.get("provenance", {})
			var receipt: Dictionary = receipts.get(provenance.get("request_id", ""), {})
			var price: int = 25 if item.id == FLASH else (45 if item.id == RADIO else 20)
			_check(provenance.get("kind") == "purchase" and provenance.get("price") == price and receipt.get("instance_id") == item.instance_id and receipt.get("item_id") == item.id and receipt.get("price") == price, "Purchase provenance and receipt: " + item.id)
		else:
			_check(ownership.get("provenance", {}).get("kind") == "legacy_or_story" and item.metadata.get("source_story") == ("GS-TEST-001" if item.id == "ITEM-TEST-KEY" else "GS-TEST-002"), "Actual Story provenance: " + item.id)
	_check(ids.size() == 5, "No duplicate instance IDs")
	var placed := housing.list_placements()
	_check(placed.size() == 1 and placed[0].instance_id == _identity().get(RADIO) and placed[0].cell == Vector2i(4, 3), "Radio placement is same purchased owned instance")
	_check(state.extensions.get("residence", {}).get("radio_clue") == "afterhours.invalid" and state.extensions.get("browser", {}).get("discovered_sites", {}).get("SITE-UNLISTED-COUNTER") == true, "Radio clue and browser discovery persist")
	_check(_events("residence_radio_clue_discovered") == 1 and _events("website_discovered") == 1 and _events("residence_item_place") == 1, "No duplicate residence or website discovery events")
	_verify_progression(expected_runs)

func _final_seed(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	print("Wave 02 full acceptance seed")
	var state := GameState as State
	var services := Services.create(state)
	var terminal := tree.current_scene
	_check(state.employee.money == 0 and state.inventory.is_empty() and services.company.get_employment().is_empty() and state.discoveries.is_empty(), "Fresh isolated profile: no funds, employment or evidence")
	_check(_contains(terminal, "No active employment") and _contains(terminal, "$0 game dollars") and _disabled(terminal, "OpenDorm"), "Terminal shows unemployed, zero balance and dorm disabled")
	var before := state.get_transaction_snapshot()
	if not await _travel(tree, "OpenInternet", WEB):
		return
	var web := tree.current_scene
	_check(_contains(web, "Local Network / Directory"), "Public internet directory")
	web.call("_navigate", "company.invalid/shop")
	_check(_contains(web, "Access denied") and _button(web, "Purchase") == null and state.get_transaction_snapshot() == before, "Company shop denied with no stock or mutation")
	web.call("_navigate", "https://afterhours.invalid")
	_check(_contains(web, "Page not found"), "External address rejected in actual browser")
	if not await _return_web(tree):
		return
	terminal = tree.current_scene
	if not _named_press(terminal, "ReviewEmployment"):
		return
	var ui := terminal.get_node("EmployeeTerminal")
	# Exercise failure at real UI boundary without changing eligibility or injecting funds.
	var stage := ProjectSettings.globalize_path(PROFILE + ".tmp")
	_check(DirAccess.make_dir_absolute(stage) == OK, "Block employment staging")
	var history := state.history.duplicate(true)
	var original_bytes := FileAccess.get_file_as_string(PROFILE)
	_named_press(terminal, "AcceptEmployment")
	_check(_contains(terminal, "Employment not saved") and state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PROFILE) == original_bytes, "Failed UI employment transaction leaves state and disk unchanged")
	_check(DirAccess.remove_absolute(stage) == OK, "Unblock employment staging")
	if not _named_press(terminal, "AcceptEmployment"):
		return
	_check(state.employee.money == 150 and services.company.get_employment().get("rank") == "TRAINEE" and services.company.has_accommodation_entitlement(), "Accept employment: trainee, 150, dorm entitlement")
	before = state.get_transaction_snapshot()
	ui.call("_accept_employment")
	_check(state.get_transaction_snapshot() == before and _events("company_joined") == 1 and _disabled(terminal, "AcceptEmployment"), "Repeat acceptance no stipend")
	_press(terminal, "Dashboard")
	if not await _travel(tree, "OpenInternet", WEB):
		return
	web = tree.current_scene
	web.call("_navigate", "company.invalid/shop")
	_buy(web, FLASH)
	_buy(web, RADIO)
	_check(state.employee.money == 80 and state.inventory.size() == 2 and _contains(web, "$80 game dollars"), "Actual browser purchases flashlight 25 and radio 45, balance 80")
	if not await _return_web(tree):
		return
	terminal = tree.current_scene
	_check(_contains(terminal, "$80 game dollars"), "Terminal reflects 80")
	if not await _travel(tree, "OpenDorm", DORM):
		return
	var dorm := tree.current_scene
	_check_scale(tree, mode, aspect, size, factor)
	var owned := Inventory.list_owned(state, RADIO)
	if owned.size() != 1:
		_check(false, "Exactly one radio available for placement")
		return
	var id: String = owned[0].instance_id
	var picker := dorm.get("_items") as OptionButton
	for i in range(picker.item_count):
		if picker.get_item_metadata(i) == id:
			picker.select(i)
	_check(picker.get_item_metadata(picker.selected) == id, "Select actual radio instance in dorm")
	var exploration: Node = dorm.get("exploration")
	if not (_walk(exploration, Vector2i.UP, 1) and _walk(exploration, Vector2i.LEFT, 1) and _walk(exploration, Vector2i.UP, 1)):
		return
	_press(dorm, "Place ahead")
	var housing := Housing.new(state)
	var placements := housing.list_placements()
	_check(placements.size() == 1 and placements[0].instance_id == id and placements[0].cell == Vector2i(4,3), "Place selected radio via dorm control")
	if not (_walk(exploration, Vector2i.LEFT, 1) and _walk(exploration, Vector2i.UP, 1)):
		return
	_check(not exploration.try_step(Vector2i.RIGHT) and exploration.interact_nearby(), "Approach and inspect actual radio through exploration")
	var address: String = state.extensions.get("residence", {}).get("radio_clue", "")
	_check(address == "afterhours.invalid" and _contains(dorm, address), "Radio interaction displays fictional address")
	dorm.call("_return_to_terminal")
	if tree.current_scene == dorm:
		_check(false, "Dorm return accepted")
		return
	await tree.scene_changed
	await tree.process_frame
	_check(tree.current_scene.scene_file_path == BOOT and tree.root.content_scale_mode == _terminal_mode, "Dorm returns to terminal with scale restored")
	if not await _travel(tree, "OpenInternet", WEB):
		return
	web = tree.current_scene
	web.call("_navigate", address)
	_check(_contains(web, "Access denied") and _button(web, "Purchase") == null and not state.extensions.has("browser"), "Radio clue alone denied hidden vendor")
	if not await _return_web(tree):
		return
	terminal = tree.current_scene
	_press(terminal, "Assignments")
	if not await _travel(tree, "DeployTopDown", TOP_DOWN):
		return
	_check_scale(tree, mode, aspect, size, factor)
	var story := tree.current_scene
	if not _explore(story, true) or not _press(story, "RETURN / ABORT"):
		return
	await tree.scene_changed
	await tree.process_frame
	_check(tree.current_scene.scene_file_path == BOOT and tree.root.content_scale_mode == _terminal_mode, "Real key Story returns")
	_check(state.has_item("ITEM-TEST-KEY") and not state.has_rule("GS-TEST-002", "RULE-02"), "Key earned by gameplay before VN evidence")
	await _play_vn(tree, mode, aspect, size, factor)
	_check(state.has_rule("GS-TEST-002", "RULE-02") and state.has_item("ITEM-TEST-CALL-REGISTER"), "Real cabinet ending produces verified rule and register")
	_press(tree.current_scene, "Dashboard")
	if not await _travel(tree, "OpenInternet", WEB):
		return
	web = tree.current_scene
	web.call("_navigate", address)
	_check(_contains(web, "THE UNLISTED COUNTER") and _contains(web, "Odd Coin"), "Hidden vendor authorized by actual Stories")
	_buy(web, COIN)
	_check(state.employee.money == 60 and _contains(web, "$60 game dollars"), "Buy Odd Coin, balance 60")
	if not await _return_web(tree):
		return
	_verify_life(1)
	terminal = tree.current_scene
	_check(_contains(terminal, "$60 game dollars"), "Final terminal balance")
	_press(terminal, "Inventory")
	_check(_contains(terminal, id) and _contains(terminal, "Placed in dorm (4, 3) / still owned"), "Terminal displays owned placed radio")
	_named_press(terminal, "Inspect_" + id.sha256_text())
	_check(_contains(terminal, "PROVENANCE") and _contains(terminal, "purchase"), "Terminal shows purchase provenance")
	_press(terminal, "Archive")
	_check(_contains(terminal, "RULE-01") and _contains(terminal, "RULE-02"), "Terminal archive shows both actual rules")
	_press(terminal, "Personnel")
	_check(_contains(terminal, "Company Joined") and _contains(terminal, "Item Purchased") and _contains(terminal, "Website Discovered"), "Career events projected")
	var file := FileAccess.open(MANIFEST, FileAccess.WRITE)
	_check(file != null, "Write isolated restart manifest")
	if file != null:
		file.store_string(JSON.stringify(_identity()))
		file.close()

func _final_check(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	print("Wave 02 full acceptance restart/replay")
	var state := GameState as State
	_verify_life(1)
	var identity: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_check(identity is Dictionary and identity == _identity(), "Every item instance ID matches seed manifest")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PROFILE)
	var terminal := tree.current_scene
	_check(_contains(terminal, "$60 game dollars") and _contains(terminal, "Trainee"), "Restarted terminal shows career and funds")
	_named_press(terminal, "ReviewEmployment")
	terminal.get_node("EmployeeTerminal").call("_accept_employment")
	_check(_disabled(terminal, "AcceptEmployment"), "Restarted employment replay disabled")
	_press(terminal, "Dashboard")
	if not await _travel(tree, "OpenInternet", WEB):
		return
	var web := tree.current_scene
	var browser: Node = web
	var receipts: Dictionary = before.extensions.get("economy", {}).get("purchase_receipts", {})
	for request in receipts:
		var receipt: Dictionary = receipts[request]
		web.call("_navigate", "company.invalid/shop" if receipt.vendor == "company" else receipt.vendor)
		var result: Dictionary = browser.get("controller").purchase(receipt.item_id, request)
		_check(result.get("replayed", false) and result.get("instance_id") == receipt.instance_id, "Replay original browser receipt: " + receipt.item_id)
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PROFILE) == bytes, "Join and purchase replays leave state, history and disk unchanged")
	if not await _return_web(tree):
		return
	if not await _travel(tree, "OpenDorm", DORM):
		return
	var dorm := tree.current_scene
	var exploration: Node = dorm.get("exploration")
	if not (_walk(exploration, Vector2i.UP, 1) and _walk(exploration, Vector2i.LEFT, 1) and _walk(exploration, Vector2i.UP, 1)):
		return
	_check(not exploration.try_step(Vector2i.UP) and exploration.interact_nearby() and _contains(dorm, "afterhours.invalid"), "Restarted placed radio remains interactive")
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PROFILE) == bytes, "Radio rediscovery does not write")
	dorm.call("_return_to_terminal")
	await tree.scene_changed
	await tree.process_frame
	await _replay(tree, mode, aspect, size, factor)
	_verify_life(2)
	_check(identity == _identity() and state.employee.money == 60 and state.extensions == before.extensions, "Story replay preserves all IDs, funds and service namespaces")
