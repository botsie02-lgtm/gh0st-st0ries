extends SceneTree
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Office = preload("res://scenes/office/starter_office.gd")
const Scene = preload("res://scenes/office/starter_office.tscn")
const Layout = preload("res://content/office/office_layout.gd")
const Content = preload("res://content/office/office_content.gd")
const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const Store = preload("res://core/save_store.gd")
const PATH := "user://office_test_profile.json"
var failures := 0
var requests: Array[String] = []
var nav_error: Error = OK

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	if value:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _nav(path: String) -> Error:
	requests.append(path)
	return nav_error

func _make(state: State, audio_enabled: bool = false) -> Office:
	var office := Scene.instantiate() as Office
	office.state = state
	office.navigation = _nav
	office.enable_audio = audio_enabled
	root.add_child(office)
	return office

func _approach(office: Office, id: String) -> bool:
	var targets := Layout.targets()
	for target in targets:
		if target.id != id:
			continue
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var cell: Vector2i = target.cell - direction
			if Grid.can_enter(Layout.ROWS, targets, cell):
				if not office.exploration.enter_room(Layout.ROOM, cell):
					continue
				office.exploration.try_step(direction) # solid object; faces it
				return office.exploration.interact_nearby() and office.last_interaction == id
	return false

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-memory"):
		_check(false, "isolation required")
		quit(1)
		return
	var state := State.new()
	var onboarding := Onboarding.new(state)
	var company := Company.new(state)
	_check(onboarding.save_identity("Office fixture", "unspecified", "PLAYER-03").ok and onboarding.complete_step("route_zero", {"ticket": true}).ok, "intake fixture")
	var office := _make(state, true)
	_check(office.office_board != null and office.office_board.appearance == "PLAYER-03", "office constructed with identity preset")
	_check(office.audio.active_cue("ambient") == "office_ambience", "scene local ambience")
	office.audio.set_muted(true)
	_check(office.exploration.try_step(Vector2i.UP), "shared controller movement")
	_check(office.exploration.enter_room(Layout.ROOM, Vector2i(1, 1)) and not office.exploration.try_step(Vector2i.LEFT), "wall collision")
	var targets := Layout.targets()
	var reachable := {Layout.SPAWN: true}
	var pending: Array[Vector2i] = [Layout.SPAWN]
	while not pending.is_empty():
		var here: Vector2i = pending.pop_front()
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var cell: Vector2i = here + direction
			if Grid.can_enter(Layout.ROWS, targets, cell) and not reachable.has(cell):
				reachable[cell] = true
				pending.append(cell)
	for target in targets:
		var access := false
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			access = access or reachable.has(target.cell + direction)
		_check(access, "reachable target " + String(target.id))
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	for id in Content.INSPECTABLES:
		_check(_approach(office, id) and office.dialogue.text == Content.COPY[id], "inspect " + id)
	for id in Content.STAFF:
		_check(_approach(office, id) and office.dialogue.text.contains(Content.COPY[id]) and office.portrait.texture == Content.TEXTURES["PORTRAIT-" + Content.STAFF[id][2]], "staff " + id)
	_check(_approach(office, "of.anik") and office.intake_button.visible, "explicit intake option")
	office.not_yet_button.pressed.emit()
	_check(not office.intake_button.visible and requests.is_empty(), "not yet stays in office")
	nav_error = ERR_FILE_NOT_FOUND
	_check(not office.request_intake() and requests.back() == Office.INTAKE and office.dialogue.text.contains("unavailable"), "missing intake handled")
	_check(before == state.get_transaction_snapshot() and history == state.history, "interactions and missing destination preserve state")
	nav_error = OK
	_check(office.request_intake() and requests.back() == Office.INTAKE, "intake handoff")
	_check(office.audio.active_cue("ambient").is_empty(), "handoff stops audio")
	_check(before == state.get_transaction_snapshot(), "intake route read only")
	await create_timer(0.15).timeout
	office.free()
	office = _make(state)
	state._save_path = PATH
	_check(Store.clear(PATH) == OK, "clear fixture")
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "block staging")
	var count := requests.size()
	_check(not office.request_departure() and requests.size() == count and before == state.get_transaction_snapshot(), "failed defer stays in office")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp"))
	state._save_path = ""
	_check(office.request_departure() and requests.back() == Office.TERMINAL and onboarding.get_status().deferred and onboarding.get_status().phase == "intake", "departure defers intake")
	office.free()
	_check(onboarding.resume().ok and onboarding.complete_step("intake").ok, "orientation fixture")
	office = _make(state)
	_check(_approach(office, "of.anik") and office.intake_button.text == "Continue orientation", "orientation entry option")
	_check(office.request_intake() and requests.back() == Office.INTAKE, "orientation handoff")
	office.free()
	office = _make(state)
	_check(office.request_departure() and onboarding.get_status().phase == "orientation" and onboarding.get_status().deferred, "orientation deferred")
	office.free()
	_check(onboarding.resume().ok and company.join_company().ok and onboarding.complete_step("orientation").ok, "completed employee fixture")
	before = state.get_transaction_snapshot()
	history = state.history.duplicate(true)
	office = _make(state)
	_check(_approach(office, "of.anik") and not office.intake_button.visible and not office.request_intake(), "complete employee cannot reopen intake")
	_check(office.request_departure() and requests.back() == Office.TERMINAL and before == state.get_transaction_snapshot() and history == state.history, "completed departure read only")
	office.free()
	state.free()
	await create_timer(0.15).timeout
	await process_frame
	print("Office: %d failures" % failures)
	quit(0 if failures == 0 else 1)
