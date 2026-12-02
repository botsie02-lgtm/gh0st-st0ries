extends SceneTree

const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Flow = preload("res://scenes/onboarding/intake.flow.gd")
const SCENE = preload("res://scenes/onboarding/intake.tscn")
const PATH := "user://intake_test_profile.json"
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-memory"):
		_check(false, "explicit test isolation required")
	else:
		_check(Flow.validate(), "valid presentation graph")
		for mask in range(16):
			_observations(mask)
		_exercises()
		_disk()
		_invalid()
		await _scene_smoke()
	print("Intake tests: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", label)


func _seed(state: State, observed: Dictionary = {}) -> void:
	var service := Onboarding.new(state)
	_check(service.save_identity("Intake fixture").ok, "identity")
	_check(service.complete_step("route_zero", observed).ok, "route checkpoint")


func _to_account(flow: Flow) -> void:
	flow.enter()
	_check(flow.node_id == "in.start", "intake entry")
	_check(flow.advance() and flow.advance() and flow.node_id == "in.account", "account menu")


func _to_questions(flow: Flow, account_choice: String = "in.c.finish_account") -> void:
	_check(flow.choose(account_choice), "account response")
	if flow.node_id in ["in.uncertain", "in.private"]:
		_check(flow.advance(), "account alternative")
	_check(flow.advance() and flow.node_id == "in.questions", "questions")


func _skip(flow: Flow) -> void:
	_check(flow.choose("in.c.skip_all") and flow.node_id == "as.done", "skip exercises")


func _to_offer_menu(flow: Flow) -> void:
	_check(flow.node_id == "or.offer", "offer entry")
	_check(flow.advance() and flow.advance() and flow.node_id == "or.offer.menu", "offer terms before decision")


func _introductions(flow: Flow) -> void:
	_check(flow.node_id == "or.welcome", "orientation entry")
	_check(flow.advance(), "welcome")
	for speaker in ["Nessa", "Anik", "Ivo", "Tamsin", "Leda"]:
		_check(flow.current_node().get("speaker") == speaker, "introduction " + speaker)
		_check(flow.advance(), "advance " + speaker)
	_check(flow.node_id == "or.end" and flow.advance() and flow.node_id == "or.end.menu", "orientation end menu")


func _observations(mask: int) -> void:
	var state := State.new()
	var observed := {}
	for i in range(Flow.OBSERVATIONS.size()):
		if mask & (1 << i):
			observed[Flow.OBSERVATIONS[i]] = true
	_seed(state, observed)
	var before := state.get_transaction_snapshot()
	var flow := Flow.new(state)
	_to_account(flow)
	var ids := []
	for choice in flow.choices():
		ids.append(choice.id)
	for id in Flow.OBSERVATIONS:
		var available: bool = observed.has(id)
		_check(ids.has("in.c." + id) == available, "observation mask %d %s" % [mask, id])
		_check(flow.choose("in.c." + id) == available, "selection gate " + id)
		if available:
			_check(flow.node_id == "in." + id and flow.advance(), "observed detail feedback")
	for id in ["uncertain", "private", "finish_account", "defer_account"]:
		_check(ids.has("in.c." + id), "unconditional " + id)
	_check(state.get_transaction_snapshot() == before, "interview read only")
	_to_questions(flow, "in.c.private" if mask == 0 else "in.c.uncertain")
	_skip(flow)
	_check(flow.advance(), "intake checkpoint")
	_check(Onboarding.new(state).get_status().phase == "orientation", "offer follows intake")
	_to_offer_menu(flow)
	_check(flow.choose("or.c.decline") and flow.advance() and flow.return_requested, "decline and defer")
	_check(Onboarding.new(state).get_status().deferred and not Company.new(state).is_employed_by(), "declined no employment")
	_check(state.employee.money == 0 and state.inventory.is_empty() and state.discoveries.is_empty(), "no pre-join rewards")
	_check(Onboarding.new(state).get_status().observations == observed, "observations unchanged")
	state.free()


func _exercises() -> void:
	var state := State.new()
	_seed(state)
	var flow := Flow.new(state)
	_to_account(flow)
	_to_questions(flow)
	var before := state.get_transaction_snapshot()
	_check(flow.choose("in.c.assess") and flow.advance() and flow.advance(), "observation exercise")
	_check(flow.choose("as.c.obs_cause") and flow.advance(), "nonpunitive observation feedback")
	_check(flow.choose("as.c.obs_retry") and flow.advance(), "observation retry")
	_check(flow.choose("as.c.obs_concrete") and flow.advance() and flow.choose("as.c.obs_next"), "observation completion")
	_check(flow.advance() and flow.choose("as.c.proc_open") and flow.advance(), "nonpunitive procedure feedback")
	_check(flow.choose("as.c.proc_retry") and flow.advance() and flow.choose("as.c.proc_skip"), "procedure skip after retry")
	_check(flow.advance() and flow.choose("as.c.with_press") and flow.advance(), "nonpunitive withdrawal feedback")
	_check(flow.choose("as.c.with_retry") and flow.advance() and flow.choose("as.c.with_help") and flow.advance(), "withdrawal retry")
	_check(flow.choose("as.c.with_next") and flow.node_id == "as.done", "finish optional exercises")
	_check(state.get_transaction_snapshot() == before, "simulations write no evidence, rules, money or score")
	_check(flow.advance(), "exercise completion checkpoint")
	_to_offer_menu(flow)
	_check(flow.choose("or.c.accept") and Company.new(state).is_employed_by(), "voluntary accept")
	_check(state.employee.money == 150 and Company.new(state).has_accommodation_entitlement(), "company stipend/dorm")
	_introductions(flow)
	_check(flow.choose("or.c.recap"), "repeat introductions")
	_introductions(flow)
	_check(flow.choose("or.c.finish") and flow.return_requested, "complete orientation")
	_check(Onboarding.new(state).get_status().phase == "complete", "complete authoritative")
	var done := state.get_transaction_snapshot()
	flow.enter()
	_check(flow.return_requested and not flow.choose("or.c.accept"), "completed entry bypass")
	_check(state.get_transaction_snapshot() == done and state.employee.money == 150, "no replay grant")
	state.free()


func _disk() -> void:
	_check(Store.clear(PATH) == OK, "clear isolated disk")
	var state := State.new()
	state._save_path = PATH
	_check(state.reset_local_profile() == OK, "disk fixture")
	_seed(state, {"ticket": true})
	var flow := Flow.new(state)
	_to_account(flow)
	_to_questions(flow)
	_skip(flow)
	var before := state.get_transaction_snapshot()
	_fault(true)
	_check(not flow.advance() and flow.node_id == "as.done" and not flow.last_error.is_empty(), "intake save error")
	_check(state.get_transaction_snapshot() == before, "intake rollback")
	_fault(false)
	_check(flow.advance(), "retry intake")
	_to_offer_menu(flow)
	before = state.get_transaction_snapshot()
	_fault(true)
	_check(not flow.choose("or.c.accept") and flow.node_id == "or.join_error", "join failure")
	_check(state.get_transaction_snapshot() == before and state.employee.money == 0, "join rollback")
	_fault(false)
	_check(flow.advance() and flow.choose("or.c.retry_join"), "join retry status")
	_to_offer_menu(flow)
	_check(flow.choose("or.c.accept"), "join retry succeeds")
	_introductions(flow)
	before = state.get_transaction_snapshot()
	var bytes := FileAccess.get_file_as_string(PATH)
	_fault(true)
	_check(not flow.choose("or.c.finish") and flow.node_id == "or.save_error", "orientation save error")
	_check(state.get_transaction_snapshot() == before and FileAccess.get_file_as_string(PATH) == bytes, "committed employment preserved")
	_check(flow.advance() and not flow.choose("or.c.leave_complete") and not flow.return_requested, "failed defer stays")
	_fault(false)
	_check(flow.choose("or.c.leave_complete") and flow.return_requested, "retry defer")
	state.free()
	var recovered := State.new()
	recovered._save_path = PATH
	_check(recovered.load_game(), "restart committed employment")
	var service := Onboarding.new(recovered)
	_check(service.get_status().deferred and service.resume().ok, "resume orientation")
	var resumed := Flow.new(recovered)
	resumed.enter()
	_check(resumed.node_id == "or.welcome" and recovered.employee.money == 150, "already-employed entry skips offer")
	_introductions(resumed)
	_fault(true)
	_check(not resumed.choose("or.c.finish"), "orientation retry setup")
	_fault(false)
	_check(resumed.advance() and resumed.choose("or.c.retry_complete"), "retry checkpoint without join")
	_check(service.get_status().phase == "complete" and recovered.employee.money == 150, "complete exactly one stipend")
	var joined := 0
	for event in recovered.history:
		if event.type == "company_joined":
			joined += 1
	_check(joined == 1, "single company event")
	recovered.free()
	_check(Store.clear(PATH) == OK, "cleanup")


func _fault(blocked: bool) -> void:
	var path := ProjectSettings.globalize_path(PATH + ".tmp")
	var result := DirAccess.make_dir_absolute(path) if blocked else DirAccess.remove_absolute(path)
	_check(result == OK, "toggle staging fault")


func _invalid() -> void:
	var state := State.new()
	var flow := Flow.new(state)
	flow.enter()
	var before := state.get_transaction_snapshot()
	_check(flow.node_id.is_empty() and not flow.last_error.is_empty(), "invalid phase blocked")
	_check(flow.leave() and state.get_transaction_snapshot() == before, "invalid entry read-only exit")
	state.free()


func _scene_smoke() -> void:
	# Autoload is protected by --test-memory; no scene change needed for rendering smoke.
	var state = root.get_node("GameState")
	_seed(state, {"reflection": true})
	var scene = SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	_check(scene.flow.node_id == "in.start", "actual scene initial entry")
	scene._on_advance()
	scene._on_advance()
	await process_frame
	_check(scene.flow.node_id == "in.account" and scene.flow.choices().size() == 5, "actual rendered account menu")
	scene._mute(true)
	scene._audio.stop_all()
	await create_timer(0.12).timeout
	scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
