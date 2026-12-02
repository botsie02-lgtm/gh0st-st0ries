extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const OfficeLayout = preload("res://content/office/office_layout.gd")
const Content = preload("res://content/office/office_content.gd")
const IntakeData = preload("res://content/onboarding/intake_dialogue.gd")
const PATH := "user://wave03_final_profile.json"
const STARTUP := "res://scenes/startup/startup.tscn"
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VN := "res://gameplay/visual_novel/vn_story.tscn"
const DORM := "res://scenes/dorm/starter_dorm.tscn"
const WEB := "res://ui/browser/browser.tscn"
const Services = preload("res://systems/services/employee_services.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const FLASH := "ITEM-FLASHLIGHT"
const RADIO := "ITEM-YESTERDAY-RADIO"
const COIN := "ITEM-ODD-COIN"
const MANIFEST := "user://wave03_final_manifest.json"
var _terminal_mode: Window.ContentScaleMode
const ROUTE := "res://scenes/route_zero/route_zero.tscn"
const OFFICE := "res://scenes/office/starter_office.tscn"
const INTAKE := "res://scenes/onboarding/intake.tscn"
const BOOT := "res://scenes/boot/boot.tscn"
var state: State
var service: Onboarding
var failures := 0
var scale_before: Array
var terminal_scale: Array

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _scale() -> Array:
	return [root.content_scale_mode, root.content_scale_aspect, root.content_scale_size, root.content_scale_factor]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--test-memory"):
		quit(1)
		return
	state = root.get_node("GameState") as State
	state._save_path = PATH
	service = Onboarding.new(state)
	scale_before = _scale()
	if args.has("seed") or args.has("alternative"):
		_check(state.reset_local_profile() == OK, "isolated fresh disk profile")
		if await _identity_ui():
			if args.has("seed"):
				await _seed()
				_check(service.get_status().phase == "orientation" and service.get_status().deferred and state.employee.money == 150, "seed reached recoverable employed checkpoint")
			else:
				await _alternative()
				_check(service.get_status().phase == "orientation" and service.get_status().deferred and _empty_rewards(), "alternative reached unpaid decline")
	elif args.has("resume"):
		_check(state.load_game(), "independent process loads committed employment")
		if await _startup_to(BOOT):
			await _resume()
			if current_scene != null and current_scene.scene_file_path == BOOT and service.get_status().phase == "complete":
				await _complete_and_life()
			else:
				_check(false, "orientation must complete before employee life")
	elif args.has("check"):
		_check(state.load_game(), "independent process loads full career")
		await _verify_complete()
	elif args.has("legacy"):
		_check(state.reset_local_profile() == OK, "isolated legacy profile")
		state.update_employee({"name":"Legacy alias","money":81})
		var before := state.get_transaction_snapshot()
		var bytes := FileAccess.get_file_as_string(PATH)
		if await _startup_to(BOOT):
			_check(service.get_status().legacy and state.get_transaction_snapshot() == before and FileAccess.get_file_as_string(PATH) == bytes and _contains(current_scene,"Legacy alias"), "progressed legacy bypass preserves disk and career")
	else:
		_check(false, "explicit phase")
	if current_scene != null:
		current_scene.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	print("Wave 03 FINAL scene acceptance: %d failures" % failures)
	quit(0 if failures == 0 else 1)

func _enter(path: String) -> bool:
	_check(change_scene_to_file(path) == OK, "request " + path)
	if current_scene == null:
		await scene_changed
	return await _arrived(path)

func _arrived(path: String) -> bool:
	if current_scene == null:
		await scene_changed
	await process_frame
	await create_timer(0.12).timeout
	var ok := current_scene != null and current_scene.scene_file_path == path
	_check(ok, "real SceneTree arrived " + path)
	_check(root.get_node("GameState") == state, "same autoload")
	if path == BOOT:
		if terminal_scale.is_empty():
			terminal_scale = _scale()
		_check(_scale() == terminal_scale, "terminal scale restored")
	elif path != Onboarding.IDENTITY_PATH:
		_check(_scale() == scale_before, "gameplay scale restored")
	return ok

func _events(kind: String, step: String = "") -> int:
	var count := 0
	for event in state.history:
		if event.type == kind and (step.is_empty() or event.payload.get("step") == step):
			count += 1
	return count

func _empty_rewards() -> bool:
	return state.employee.money == 0 and state.inventory.is_empty() and state.discoveries.is_empty() and not Company.new(state).is_employed_by()

func _fault(blocked: bool) -> void:
	var tmp := ProjectSettings.globalize_path(PATH + ".tmp")
	var result := DirAccess.make_dir_absolute(tmp) if blocked else DirAccess.remove_absolute(tmp)
	_check(result == OK, "toggle actual staging obstruction")

func _route_start() -> Node:
	if current_scene == null or current_scene.scene_file_path != ROUTE:
		if not await _enter(service.next_scene_path()):
			return null
	var scene = current_scene
	_check(scene.scene_file_path == ROUTE and not scene.navigation.is_valid() and scene.art.preset == "PLAYER-03", "real route, original preset, no navigation injection")
	_check(scene.audio.active_cue("ambient") == "street_ambience" and not scene._caption.text.is_empty(), "ordinary caption/audio")
	scene.audio.set_muted(true)
	scene.art.reduced_motion = true
	scene.acknowledge()
	return scene

func _threshold(scene: Node) -> void:
	await create_timer(0.08).timeout
	_check(scene.choose("rz.c.wait") and scene.art.stage == "ordinary", "ordinary presentation")
	await create_timer(0.08).timeout
	scene.acknowledge()
	_check(scene.art.stage == "threshold" and scene.audio.active_cue("sfx") == "bus_anomaly" and scene.audio.active_cue("ambient").is_empty() and not scene._caption.text.is_empty(), "anomaly presentation and caption while muted")
	scene.acknowledge()

func _contact(scene: Node, choice: String) -> void:
	await create_timer(0.08).timeout
	_check(scene.choose("rz.c.back"), "step back from bus")
	scene.acknowledge()
	scene.choose("rz.c.say_unsure")
	scene.acknowledge()
	scene.acknowledge()
	scene.acknowledge()
	scene.acknowledge()
	await create_timer(0.08).timeout
	_check(scene.choose(choice), "voluntary contact choice")
	scene.acknowledge()

func _approach(office: Node, id: String) -> bool:
	for target in OfficeLayout.targets():
		if target.id != id:
			continue
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var cell: Vector2i = target.cell - direction
			if Grid.can_enter(OfficeLayout.ROWS, OfficeLayout.targets(), cell) and office.exploration.enter_room(OfficeLayout.ROOM, cell):
				office.exploration.try_step(direction)
				return office.exploration.interact_nearby() and office.last_interaction == id
	return false

func _office_to_intake() -> bool:
	var office = current_scene
	_check(not office.navigation.is_valid() and office.state == state and office.office_board.appearance == "PLAYER-03", "office shares autoload and appearance")
	_check(office.audio.active_cue("ambient") == "office_ambience", "office audio")
	var snapshot := state.get_transaction_snapshot()
	for id in Content.INSPECTABLES:
		_check(_approach(office, id) and office.dialogue.text == Content.COPY[id], "office inspect " + id)
	for id in Content.STAFF:
		_check(_approach(office, id) and office.portrait.texture != null, "office staff " + id)
	_check(state.get_transaction_snapshot() == snapshot, "office interactions read only")
	_check(_approach(office, "of.anik") and office.intake_button.visible, "explicit Anik entry")
	office.intake_button.pressed.emit()
	return await _arrived(INTAKE)

func _choice(id: String) -> void:
	var scene = current_scene
	var found := false
	for choice in scene.flow.choices():
		if choice.id == id:
			found = true
			break
	_check(found, "available " + id)
	if found:
		scene._on_choice(id)

func _advance(count: int = 1) -> void:
	for i in range(count):
		var scene = current_scene
		if scene == null or scene.scene_file_path != INTAKE:
			_check(false, "intake advance scene")
			return
		scene._on_advance()

func _offer_menu() -> void:
	_check(current_scene.flow.node_id == "or.offer", "unemployed offer")
	_advance(2)
	_check(current_scene.flow.node_id == "or.offer.menu", "offer terms")

func _intro() -> void:
	_check(current_scene.flow.node_id == "or.welcome", "orientation entry")
	_advance()
	for name in ["Nessa","Anik","Ivo","Tamsin","Leda"]:
		_check(current_scene.flow.current_node().speaker == name and current_scene._portrait.texture != null, "orientation portrait and text " + name)
		_advance()
	_advance()
	_check(current_scene.flow.node_id == "or.end.menu", "orientation end")

func _seed() -> void:
	var scene := await _route_start()
	if scene == null:
		return
	_check(scene.exploration.try_step(Vector2i.RIGHT), "street cardinal movement")
	_check(scene.exploration.enter_room("street", Vector2i(1,1)) and not scene.exploration.try_step(Vector2i.UP), "street wall collision")
	scene.choose("rz.c.timetable")
	_check(scene.observed.is_empty() and not scene.exploration.is_physics_processing(), "inspection not yet evidence; movement locked")
	scene.acknowledge()
	await _threshold(scene)
	_check(scene.observed == {"timetable":true}, "asset/audio visibility does not award evidence")
	scene.choose("rz.c.reflection")
	_check(scene.observed == {"timetable":true}, "reflection requires acknowledgement")
	scene.acknowledge()
	await _contact(scene, "rz.c.contact_now")
	if not await _arrived(OFFICE):
		return
	_check(service.get_status().observations == {"reflection":true,"timetable":true} and _empty_rewards(), "exact route checkpoint")
	if not await _office_to_intake():
		return
	_advance(2)
	var ids := []
	for c in current_scene.flow.choices():
		ids.append(c.id)
	_check(ids.has("in.c.reflection") and ids.has("in.c.timetable") and not ids.has("in.c.ticket") and not ids.has("in.c.seat"), "actual saved evidence gates dialogue")
	_choice("in.c.reflection")
	_advance()
	_choice("in.c.uncertain")
	_advance(2)
	var before := state.get_transaction_snapshot()
	_choice("in.c.assess")
	_advance(2)
	_choice("as.c.obs_cause")
	_advance()
	_choice("as.c.obs_retry")
	_advance()
	_choice("as.c.obs_concrete")
	_advance()
	_choice("as.c.obs_next")
	_advance()
	_choice("as.c.proc_read")
	_advance()
	_choice("as.c.proc_next")
	_advance()
	_choice("as.c.with_report")
	_advance()
	_choice("as.c.with_next")
	_check(state.get_transaction_snapshot() == before and _empty_rewards(), "all three practice exercises read only")
	_advance()
	_offer_menu()
	_choice("or.c.decline")
	_advance()
	if not await _arrived(BOOT):
		return
	_check(service.get_status().phase == "orientation" and service.get_status().deferred and _empty_rewards(), "decline persisted, no stipend")
	if not await _resume_button(OFFICE) or not await _office_to_intake():
		return
	_offer_menu()
	before = state.get_transaction_snapshot()
	var bytes := FileAccess.get_file_as_string(PATH)
	_fault(true)
	_choice("or.c.accept")
	_check(current_scene.flow.node_id == "or.join_error" and state.get_transaction_snapshot() == before and FileAccess.get_file_as_string(PATH) == bytes, "failed join rollback")
	_fault(false)
	_advance()
	_choice("or.c.retry_join")
	_offer_menu()
	_choice("or.c.accept")
	_check(state.employee.money == 150 and Company.new(state).has_accommodation_entitlement() and _events("company_joined") == 1, "one stipend and dorm")
	_intro()
	before = state.get_transaction_snapshot()
	bytes = FileAccess.get_file_as_string(PATH)
	_fault(true)
	_choice("or.c.finish")
	_check(current_scene.flow.node_id == "or.save_error" and state.get_transaction_snapshot() == before and FileAccess.get_file_as_string(PATH) == bytes, "orientation failure preserves join")
	_fault(false)
	_advance()
	_choice("or.c.leave_complete")
	if not await _arrived(BOOT):
		return
	_check(service.get_status().phase == "orientation" and service.get_status().deferred and state.employee.money == 150, "seed stops at persisted employed deferred orientation")

func _resume() -> void:
	_check(service.get_status().phase == "orientation" and service.get_status().deferred and state.employee.money == 150 and _events("company_joined") == 1, "restarted incomplete orientation and single join")
	if not await _resume_button(OFFICE) or not await _office_to_intake():
		return
	_check(current_scene.flow.node_id == "or.welcome", "already employed skips offer")
	_intro()
	_choice("or.c.recap")
	_intro()
	_choice("or.c.finish")
	if not await _arrived(BOOT):
		return
	_check(service.get_status().phase == "complete" and state.employee.money == 150 and _events("company_joined") == 1, "completed with exactly one stipend")

func _verify_complete() -> void:
	var status := service.get_status()
	_check(status.phase == "complete" and not status.deferred and status.identity == {"name":"Opening alias","pronoun_id":"they/them","appearance_id":"PLAYER-03"} and state.employee.name == "Opening alias" and state.employee.id == State.DEFAULT_EMPLOYEE.id, "complete persisted identity")
	_check(status.observations == {"reflection":true,"timetable":true}, "exact saved observations")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	_check(service.complete_step("orientation").ok and Company.new(state).join_company().already_joined and service.resume().ok, "completed checkpoint retries")
	_checkpoint_events()
	if not await _startup_to(BOOT):
		return
	_check(_contains(current_scene,"Opening alias") and _contains(current_scene,"Onboarding complete") and _contains(current_scene,"$60 game dollars"), "completed startup bypass projects career")
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "startup and retries unchanged")
	_terminal_mode = root.content_scale_mode
	await _final_check(self, scale_before[0], scale_before[1], scale_before[2], scale_before[3])
	_checkpoint_events()
	_check(service.get_status().identity == status.identity and service.get_status().phase == "complete", "replay preserves identity and onboarding")
	_check(Store.clear(PATH) == OK, "cleanup isolated profile")

func _alternative() -> void:
	var scene := await _route_start()
	if scene == null:
		return
	scene.choose("rz.c.timetable")
	scene.acknowledge()
	var before := state.get_transaction_snapshot()
	_fault(true)
	scene.withdraw()
	_check(state.get_transaction_snapshot() == before and scene.observed.has("timetable") and current_scene == scene, "failed withdrawal keeps pending evidence")
	_fault(false)
	scene.withdraw()
	if not await _arrived(BOOT):
		return
	_check(service.get_status().deferred and service.get_status().phase == "route_zero" and service.get_status().observations.is_empty(), "early withdrawal discards pending observations")
	if not await _resume_button(ROUTE):
		return
	scene = await _route_start()
	if scene == null:
		return
	await _threshold(scene)
	before = state.get_transaction_snapshot()
	_fault(true)
	await _contact(scene,"rz.c.contact_later")
	_check(state.get_transaction_snapshot() == before and not scene.checkpoint_saved and current_scene == scene, "failed route checkpoint stays")
	_fault(false)
	# The real commit emits synchronously after persistence. Obstruct ONLY the following defer.
	var fault_after_commit := func(): _fault(true)
	state.state_changed.connect(fault_after_commit, CONNECT_ONE_SHOT)
	scene._finish("later")
	_check(scene.checkpoint_saved and scene._mode == "partial" and service.get_status().phase == "intake" and not service.get_status().deferred and _events("onboarding_step_completed","route_zero") == 1, "real partial checkpoint/deferral failure")
	_fault(false)
	scene._defer_saved()
	if not await _arrived(BOOT):
		return
	_check(service.get_status().deferred and service.get_status().observations.is_empty() and _events("onboarding_step_completed","route_zero") == 1, "partial retry only defers")
	if not await _resume_button(OFFICE) or not await _office_to_intake():
		return
	_advance(2)
	_check(current_scene.flow.choices().size() == 4, "zero observation intake")
	_choice("in.c.private")
	_advance(2)
	_choice("in.c.skip_all")
	_advance()
	_offer_menu()
	_choice("or.c.decline")
	_advance()
	if not await _arrived(BOOT):
		return
	_check(service.get_status().phase == "orientation" and service.get_status().deferred and _empty_rewards(), "zero evidence path reaches voluntary decline")
	_check(Store.clear(PATH) == OK, "cleanup alternate")

# Final acceptance uses the actual configured startup and named controls.
func _startup_to(path: String) -> bool:
	_check(ProjectSettings.get_setting("application/run/main_scene") == STARTUP, "startup configured as main")
	_check(change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) == OK, "launch configured startup")
	await create_timer(0.25).timeout
	if current_scene == null or current_scene.scene_file_path != path:
		_check(false, "startup arrival " + path)
		return false
	_check(true, "startup arrival " + path)
	return true

func _resume_button(path: String) -> bool:
	if not _named_press(current_scene, "ResumeOnboarding"):
		return false
	return await _arrived(path)

func _identity_ui() -> bool:
	var initial := state.get_transaction_snapshot()
	if not await _startup_to(Onboarding.IDENTITY_PATH):
		return false
	var creation := current_scene
	_check(state.get_transaction_snapshot() == initial, "fresh startup read only")
	_named_press(creation, "SaveIdentity")
	_check(current_scene == creation and state.get_transaction_snapshot() == initial and _contains(creation,"Enter a fictional name"), "invalid identity rejected")
	var alias := creation.find_child("FictionalName",true,false) as LineEdit
	var pronouns := creation.find_child("Pronouns",true,false) as OptionButton
	alias.text = "Opening alias"
	pronouns.select(3)
	_named_press(creation,"Preset3")
	_fault(true)
	_named_press(creation,"SaveIdentity")
	_check(current_scene == creation and state.get_transaction_snapshot() == initial and _contains(creation,"Identity not saved"), "actual identity staging failure")
	_fault(false)
	_named_press(creation,"DeferIdentity")
	if not await _arrived(BOOT):
		return false
	_check(service.get_status().deferred and service.get_status().phase == "identity", "identity deferral saved")
	if not await _resume_button(Onboarding.IDENTITY_PATH):
		return false
	creation = current_scene
	alias = creation.find_child("FictionalName",true,false) as LineEdit
	pronouns = creation.find_child("Pronouns",true,false) as OptionButton
	alias.text = "Opening alias"
	pronouns.select(3)
	_named_press(creation,"Preset3")
	_named_press(creation,"SaveIdentity")
	if not await _arrived(ROUTE):
		return false
	_check(service.get_status().identity == {"name":"Opening alias","pronoun_id":"they/them","appearance_id":"PLAYER-03"}, "identity saved by UI")
	return true

func _checkpoint_events() -> void:
	_check(_events("company_joined") == 1 and _events("onboarding_identity_saved") == 1 and _events("onboarding_step_completed","route_zero") == 1 and _events("onboarding_step_completed","intake") == 1 and _events("onboarding_step_completed","orientation") == 1, "single grant and checkpoint events")

func _complete_and_life() -> void:
	_checkpoint_events()
	_check(_contains(current_scene,"Opening alias") and _contains(current_scene,"Onboarding complete") and _contains(current_scene,"$150 game dollars"), "complete dashboard identity and stipend")
	var before := state.get_transaction_snapshot()
	if not _named_press(current_scene,"OpenOffice") or not await _arrived(OFFICE):
		return
	_check(_approach(current_scene,"of.anik") and not current_scene.intake_button.visible and not current_scene.request_intake(), "completed office visit no recruitment")
	current_scene.request_departure()
	if not await _arrived(BOOT):
		return
	_check(state.get_transaction_snapshot() == before, "office revisit read only")
	_terminal_mode = root.content_scale_mode
	await _life_after_join(self, scale_before[0], scale_before[1], scale_before[2], scale_before[3])
	_check(state.employee.money == 60 and state.inventory.size() == 5 and FileAccess.file_exists(MANIFEST), "employee life completed")
	_checkpoint_events()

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
	_check(state.has_item("ITEM-TEST-KEY") and state.has_rule("GS-TEST-001", "RULE-01"), "Shared storage rewards")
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
		for item in state.inventory:
			if item.id == item_id:
				count += 1
		_check(count == 1, "Exactly one " + item_id)
	_check(state.has_rule("GS-TEST-001", "RULE-01"), "Storage rule retained")
	_check(state.has_rule("GS-TEST-002", "RULE-02"), "VN rule retained")
	for story_id in ["GS-TEST-001", "GS-TEST-002"]:
		var deployed := 0
		var completed := 0
		var discoveries := 0
		for event in state.history:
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
	_check(state.last_save_error == OK, "Progression autosave succeeded")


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

func _identity() -> Dictionary:
	var ids := {}
	for item in state.inventory:
		ids[item.id] = item.instance_id
	return ids

func _verify_life(expected_runs: int) -> void:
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

func _final_check(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	print("Wave 02 full acceptance restart/replay")
	_verify_life(1)
	var identity: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_check(identity is Dictionary and identity == _identity(), "Every item instance ID matches seed manifest")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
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
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "Join and purchase replays leave state, history and disk unchanged")
	if not await _return_web(tree):
		return
	if not await _travel(tree, "OpenDorm", DORM):
		return
	var dorm := tree.current_scene
	var exploration: Node = dorm.get("exploration")
	if not (_walk(exploration, Vector2i.UP, 1) and _walk(exploration, Vector2i.LEFT, 1) and _walk(exploration, Vector2i.UP, 1)):
		return
	_check(not exploration.try_step(Vector2i.UP) and exploration.interact_nearby() and _contains(dorm, "afterhours.invalid"), "Restarted placed radio remains interactive")
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "Radio rediscovery does not write")
	dorm.call("_return_to_terminal")
	await tree.scene_changed
	await tree.process_frame
	await _replay(tree, mode, aspect, size, factor)
	_verify_life(2)
	_check(identity == _identity() and state.employee.money == 60 and state.extensions == before.extensions, "Story replay preserves all IDs, funds and service namespaces")

func _life_after_join(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	var terminal := tree.current_scene
	var web: Node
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
