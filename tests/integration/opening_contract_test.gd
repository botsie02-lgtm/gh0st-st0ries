extends SceneTree
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	_check(OS.get_cmdline_user_args().has("--test-memory"), "isolated fixture")
	var script_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/narrative_drafts/opening/OPENING_SCRIPT.json"))
	var keys: Array = script_data.observations
	_check(keys == Onboarding.OBSERVATION_IDS, "narrative observation contract")
	var intake_choices: Array = []
	for scene in script_data.scenes:
		for node in scene.nodes:
			if node.id == "in.account":
				intake_choices = node.choices
	for mask in range(16):
		var state := State.new()
		var service := Onboarding.new(state)
		var appearance: String = Onboarding.APPEARANCE_IDS[mask % 3]
		var pronoun: String = Onboarding.PRONOUN_IDS[mask % 4]
		_check(service.save_identity("Alias", pronoun, appearance).ok, "identity preset and pronouns")
		_check(service.defer().ok and service.resume().ok and service.get_status().phase == "route_zero", "early leave resumes route")
		var observed := {}
		for index in range(keys.size()):
			if mask & (1 << index):
				observed[keys[index]] = true
		_check(service.complete_step("route_zero", observed).ok, "route completion")
		_check(service.defer().ok and service.next_scene_path() == Onboarding.TERMINAL_PATH and service.resume().ok and service.next_scene_path() == Onboarding.OFFICE_PATH, "contact later resumes office")
		var saved: Dictionary = service.get_status().observations
		var available := []
		for choice in intake_choices:
			if choice.has("requires_observation") and saved.get(choice.requires_observation, false):
				available.append(choice.requires_observation)
		_check(available.size() == observed.size() and saved == observed, "only observed details available")
		for key in available:
			_check(observed.has(key), "no invented detail")
		_check(service.complete_step("intake").ok and service.defer().ok and service.resume().ok, "decline and resume orientation")
		_check(state.employee.money == 0 and state.inventory.is_empty() and state.discoveries.is_empty() and not service.complete_step("orientation").ok, "no rewards before voluntary join")
		var company := Company.new(state)
		_check(company.join_company().ok and service.complete_step("orientation").ok and state.employee.money == 150, "join and orientation")
		var before := state.get_transaction_snapshot()
		_check(company.join_company().already_joined and service.complete_step("orientation").ok and state.get_transaction_snapshot() == before, "retry no duplicate")
		state.free()
	print("Opening service contract: 16 observation subsets, %d failures" % failures)
	quit(0 if failures == 0 else 1)
