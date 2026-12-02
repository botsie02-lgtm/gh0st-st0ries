extends SceneTree

const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const PATH := "user://onboarding_test_profile.json"
const LEGACY_PATH := "user://onboarding_legacy_test_profile.json"
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--test-memory"):
		_check(false, "explicit --test-memory required")
	elif args.has("seed"):
		_seed()
	elif args.has("check"):
		_restart()
	else:
		_memory()
	print("Onboarding tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func _signal() -> void:
	signals += 1

func _memory() -> void:
	var state := State.new()
	var service := Onboarding.new(state)
	state.state_changed.connect(_signal)
	var initial := state.get_transaction_snapshot()
	_check(service.get_status().phase == "identity" and service.next_scene_path() == Onboarding.IDENTITY_PATH, "fresh routing")
	_check(state.get_transaction_snapshot() == initial and state.history.is_empty(), "read-only fresh projection")
	for bad_name in ["", "   ", "a".repeat(41), "Two\nLines"]:
		_check(service.save_identity(bad_name).error == "invalid_identity", "invalid alias")
	_check(service.save_identity("Name", "other").error == "invalid_identity", "invalid pronouns")
	_check(service.save_identity("Name", "she/her", "PLAYER-04").error == "invalid_identity", "invalid appearance")
	_check(service.complete_step("intake").error == "invalid_transition", "cannot skip checkpoints")
	_check(service.complete_step("identity").error == "invalid_step", "identity owned by save_identity")
	_check(state.get_transaction_snapshot() == initial and signals == 0, "invalid calls unchanged")
	_check(service.save_identity("  Écho  ", "", "PLAYER-03").ok, "trimmed fictional alias")
	_check(state.employee.name == "Écho" and state.employee.id == initial.employee.id and state.employee.money == 0, "identity atomic, no money")
	_check(service.get_status().identity == {"name": "Écho", "pronoun_id": "unspecified", "appearance_id": "PLAYER-03"}, "identity fields")
	_check(state.history.size() == 1 and signals == 1 and state.revision == initial.revision + 1, "one identity event and signal")
	var after_identity := state.get_transaction_snapshot()
	_check(service.save_identity("Écho", "unspecified", "PLAYER-03").ok and service.save_identity("Different").error == "invalid_transition", "identity replay vs change")
	_check(service.complete_step("route_zero", {"unknown": true}).error == "invalid_observations", "unknown observation denied")
	_check(service.complete_step("route_zero", {"ticket": 1}).error == "invalid_observations", "nonboolean observation denied")
	_check(state.get_transaction_snapshot() == after_identity and signals == 1, "invalid observation and retry immutable")
	_check(service.defer().ok and service.next_scene_path() == Onboarding.TERMINAL_PATH, "defer to terminal")
	var deferred := state.get_transaction_snapshot()
	_check(service.defer().ok and service.complete_step("route_zero").error == "onboarding_deferred", "defer replay and transition denied")
	_check(state.get_transaction_snapshot() == deferred and signals == 2, "no event on defer retry")
	_check(service.resume().ok and service.next_scene_path() == Onboarding.ROUTE_ZERO_PATH, "resume same checkpoint")
	_check(service.resume().ok and signals == 3, "resume replay")
	_check(service.complete_step("route_zero", {"reflection": true, "seat": false}).ok, "route checkpoint")
	_check(service.get_status().observations == {"reflection": true} and service.next_scene_path() == Onboarding.OFFICE_PATH, "only observed evidence")
	var projection := service.get_status()
	projection.observations["ticket"] = true
	_check(service.get_status().observations == {"reflection": true}, "status detached")
	_check(service.complete_step("route_zero", {"reflection": true}).ok, "route replay")
	_check(service.complete_step("route_zero", {"ticket": true}).error == "observation_conflict", "no invented evidence on replay")
	_check(service.complete_step("intake", {"seat": true}).error == "invalid_observations", "intake cannot own route evidence")
	_check(service.complete_step("intake").ok and service.get_status().phase == "orientation", "intake checkpoint")
	_check(service.complete_step("orientation").error == "employment_required", "orientation employment gate")
	_check(state.employee.money == 0 and state.inventory.is_empty() and state.discoveries.is_empty(), "no route or intake rewards")
	_check(service.defer().ok and service.resume().ok and service.get_status().phase == "orientation", "decline/resume offer")
	var company := Company.new(state)
	_check(company.join_company().ok and state.employee.money == 150, "company alone grants stipend")
	_check(service.complete_step("orientation").ok and service.next_scene_path() == Onboarding.TERMINAL_PATH, "orientation complete")
	var finished := state.get_transaction_snapshot()
	var events := state.history.duplicate(true)
	_check(service.complete_step("orientation").ok and service.resume().ok and not service.defer().ok, "complete replay")
	_check(company.join_company().already_joined and state.get_transaction_snapshot() == finished and state.history == events, "no repeated stipend/event")
	state.free()

	# A progressed profile with no onboarding data must never be rerouted.
	var legacy := State.new()
	var old := Onboarding.new(legacy)
	legacy.update_employee({"id": "LEGACY-01", "name": "Old alias", "money": 44})
	legacy.add_item("OLD-KEY", "Old key")
	legacy.discover_rule("OLD", "RULE", "Old rule")
	_check(Company.new(legacy).join_company().ok, "legacy company fixture")
	var before := legacy.get_transaction_snapshot()
	var old_history := legacy.history.duplicate(true)
	_check(old.get_status().legacy and old.next_scene_path() == Onboarding.TERMINAL_PATH, "legacy bypass")
	_check(old.save_identity("Forced").error == "legacy_opt_in_required" and old.resume().error == "legacy_opt_in_required", "explicit opt-in required")
	_check(legacy.get_transaction_snapshot() == before and legacy.history == old_history, "legacy read and denial untouched")
	_check(old.opt_in().ok and old.opt_in().ok and old.get_status().phase == "identity", "legacy opt-in idempotent")
	_check(old.save_identity("New alias", "they/them", "PLAYER-02").ok, "legacy voluntary identity")
	_check(legacy.employee.id == before.employee.id and legacy.employee.money == before.employee.money and legacy.employee.employer == before.employee.employer, "career preserved")
	_check(legacy.inventory == before.inventory and legacy.discoveries == before.discoveries and legacy.extensions.company == before.extensions.company and legacy.history.slice(0, old_history.size()) == old_history, "legacy inventory rules employment history retained")
	legacy.free()
	for mode in ["history", "inventory", "rule", "employer", "namespace", "name"]:
		var profile := State.new()
		match mode:
			"history": profile.record_event("story_deployed")
			"inventory": profile.add_item("KEY", "Key")
			"rule": profile.discover_rule("STORY", "RULE", "Rule")
			"employer": profile.set_employer("Legacy label")
			"namespace": profile.commit_transaction(profile.revision, {"extensions": {"future": {}}}, "fixture")
			"name": profile.update_employee({"name": "Old alias"})
		_check(Onboarding.new(profile).next_scene_path() == Onboarding.TERMINAL_PATH, "progress marker " + mode)
		profile.free()
	var bad := State.new()
	bad.commit_transaction(bad.revision, {"extensions": {"onboarding": {"employee_id": "OTHER"}}}, "fixture")
	_check(Onboarding.new(bad).get_status().error == "employee_mismatch" and Onboarding.new(bad).next_scene_path() == Onboarding.TERMINAL_PATH, "ownership fail closed")
	bad.free()

func _seed() -> void:
	_check(Store.clear(PATH) == OK and Store.clear(LEGACY_PATH) == OK, "clear isolated profiles")
	var state := State.new()
	state._save_path = PATH
	_check(state.reset_local_profile() == OK, "initialize disk")
	var service := Onboarding.new(state)
	_check(service.get_status().phase == "identity", "initialization history not progression")
	_check(service.save_identity("Restart Alias", "he/him", "PLAYER-02").ok, "save identity")
	_check(service.complete_step("route_zero", {"ticket": true, "timetable": true}).ok, "save route")
	_check(service.complete_step("intake").ok and service.defer().ok, "persist deferred offer")
	state.free()
	# Genuine pre-onboarding disk profile: no namespace, career already exists.
	var legacy := State.new()
	legacy._save_path = LEGACY_PATH
	_check(legacy.reset_local_profile() == OK, "legacy initialize")
	legacy.update_employee({"id": "LEGACY-DISK", "name": "Original", "money": 30})
	legacy.add_item("OLD-KEY", "Old key")
	legacy.discover_rule("OLD", "RULE", "Old rule")
	_check(Company.new(legacy).join_company().ok, "legacy employed")
	legacy.free()

func _restart() -> void:
	var state := State.new()
	state._save_path = PATH
	_check(state.load_game(), "relaunch deferred profile")
	var service := Onboarding.new(state)
	var status := service.get_status()
	_check(status.phase == "orientation" and status.deferred and status.identity.name == "Restart Alias" and status.identity.pronoun_id == "he/him" and status.identity.appearance_id == "PLAYER-02", "identity/checkpoint persisted")
	_check(status.observations == {"ticket": true, "timetable": true} and service.next_scene_path() == Onboarding.TERMINAL_PATH, "observations and defer persisted")
	_check(service.resume().ok and service.next_scene_path() == Onboarding.OFFICE_PATH, "resume saved offer")
	_check(Company.new(state).join_company().ok and state.employee.money == 150, "join persisted before checkpoint")
	var snapshot := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	var bytes := FileAccess.get_file_as_string(PATH)
	state.state_changed.connect(_signal)
	signals = 0
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "inject disk failure")
	_check(service.complete_step("orientation").error == "save_failed", "checkpoint write fails")
	_check(state.get_transaction_snapshot() == snapshot and state.history == history and signals == 0 and FileAccess.get_file_as_string(PATH) == bytes, "failure leaves prior generation and state")
	_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "remove fault")
	state.free()
	var recovered := State.new()
	recovered._save_path = PATH
	_check(recovered.load_game(), "reload after checkpoint failure")
	var resumed := Onboarding.new(recovered)
	_check(resumed.get_status().phase == "orientation" and recovered.employee.money == 150, "join survived checkpoint failure")
	var join := Company.new(recovered).join_company()
	_check(join.ok and join.already_joined and join.stipend_awarded == 0, "no second stipend")
	_check(resumed.complete_step("orientation").ok and recovered.employee.money == 150, "checkpoint retry")
	var event_count := recovered.history.size()
	recovered.free()
	var complete := State.new()
	complete._save_path = PATH
	_check(complete.load_game() and Onboarding.new(complete).next_scene_path() == Onboarding.TERMINAL_PATH, "completed restart")
	_check(Onboarding.new(complete).complete_step("orientation").ok and complete.history.size() == event_count, "completed retry no event")
	complete.free()
	var legacy := State.new()
	legacy._save_path = LEGACY_PATH
	_check(legacy.load_game(), "legacy disk loaded")
	var old_bytes := FileAccess.get_file_as_string(LEGACY_PATH)
	var old_snapshot := legacy.get_transaction_snapshot()
	_check(Onboarding.new(legacy).get_status().legacy and Onboarding.new(legacy).next_scene_path() == Onboarding.TERMINAL_PATH, "legacy restart bypass")
	_check(legacy.employee.id == "LEGACY-DISK" and legacy.employee.money == 180 and legacy.has_item("OLD-KEY") and legacy.has_rule("OLD", "RULE") and Company.new(legacy).is_employed_by(), "legacy progress intact")
	_check(legacy.get_transaction_snapshot() == old_snapshot and FileAccess.get_file_as_string(LEGACY_PATH) == old_bytes, "legacy projection no write")
	legacy.free()
	_check(Store.clear(PATH) == OK and Store.clear(LEGACY_PATH) == OK, "cleanup")
