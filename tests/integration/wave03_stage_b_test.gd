extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const OfficeLayout = preload("res://content/office/office_layout.gd")
const Content = preload("res://content/office/office_content.gd")
const IntakeData = preload("res://content/onboarding/intake_dialogue.gd")
const PATH := "user://wave03_stage_b_profile.json"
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
		_check(service.save_identity("Opening alias", "they/them", "PLAYER-03").ok, "approved identity service")
		if args.has("seed"):
			await _seed()
		else:
			await _alternative()
	elif args.has("resume"):
		_check(state.load_game(), "separate process loads committed employment")
		await _resume()
	elif args.has("check"):
		_check(state.load_game(), "separate process loads complete checkpoint")
		await _verify_complete()
	else:
		_check(false, "explicit phase")
	if current_scene != null:
		current_scene.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	print("Wave 03 Stage B scene acceptance: %d failures" % failures)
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
	else:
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
	_check(service.resume().ok, "explicit approved service resume; startup/terminal action Stage C")
	if not await _enter(service.next_scene_path()) or not await _office_to_intake():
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
	_check(service.resume().ok, "explicit resume")
	if not await _enter(service.next_scene_path()) or not await _office_to_intake():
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
	_check(status.observations == {"reflection":true,"timetable":true} and state.employee.money == 150 and state.inventory.is_empty() and state.discoveries.is_empty() and Company.new(state).has_accommodation_entitlement(), "complete persisted observations and rewards")
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	_check(service.complete_step("orientation").ok and Company.new(state).join_company().already_joined and service.resume().ok, "retry completed operations")
	_check(_events("company_joined") == 1 and _events("onboarding_identity_saved") == 1 and _events("onboarding_step_completed","route_zero") == 1 and _events("onboarding_step_completed","intake") == 1 and _events("onboarding_step_completed","orientation") == 1, "exact checkpoint and join events")
	if not await _enter(service.next_scene_path()):
		return
	if not await _enter(OFFICE):
		return
	var office = current_scene
	_check(_approach(office,"of.anik") and not office.intake_button.visible and not office.request_intake(), "completed revisit no offer")
	office.request_departure()
	if not await _arrived(BOOT):
		return
	_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "revisit and retries unchanged")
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
	_check(service.resume().ok, "resume early route")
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
	_check(service.resume().ok, "resume office")
	if not await _enter(service.next_scene_path()) or not await _office_to_intake():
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
