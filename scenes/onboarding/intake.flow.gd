extends RefCounted
## Presentation flow only. All durable changes are delegated to Stage A services.
const Data = preload("res://content/onboarding/intake_dialogue.gd")
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const ACTIONS := ["exit.defer", "exit.intake_complete", "exit.join", "exit.orientation_complete", "or.route"]
const OBSERVATIONS := ["reflection", "ticket", "seat", "timetable"]
const SPEAKERS := ["", "Nessa", "Anik", "Ivo", "Tamsin", "Leda"]
var _onboarding: Onboarding
var _company: Company
var node_id := ""
var last_error := ""
var notice := ""
var return_requested := false
var confirmed := false


func _init(state: State) -> void:
	_onboarding = Onboarding.new(state)
	_company = Company.new(state)


static func validate() -> bool:
	var choice_ids := {}
	for id in Data.NODES:
		var node: Dictionary = Data.NODES[id]
		if not node.get("speaker") in SPEAKERS or not node.get("text") is String:
			return false
		if node.has("next") == node.has("choices"):
			return false
		if node.has("next"):
			if not _valid_target(node["next"]):
				return false
		else:
			var fallback := false
			for choice in node["choices"]:
				if str(choice.get("id", "")).is_empty() or choice_ids.has(choice["id"]) or str(choice.get("label", "")).is_empty():
					return false
				choice_ids[choice["id"]] = true
				if not _valid_target(choice.get("target", "")):
					return false
				if choice.has("observation"):
					if not choice["observation"] in OBSERVATIONS:
						return false
				else:
					fallback = true
			if not fallback:
				return false
	return Data.NODES.has("in.start") and Data.NODES.has("or.welcome")


static func _valid_target(target: String) -> bool:
	return Data.NODES.has(target) or target in ACTIONS


func enter() -> void:
	node_id = ""
	last_error = ""
	notice = ""
	return_requested = false
	confirmed = false
	if not validate():
		last_error = "Dialogue data is invalid. Return to the terminal."
		return
	var status := _onboarding.get_status()
	if not status.ok:
		last_error = "Onboarding status is unavailable: " + str(status.error)
		return
	if status.deferred or status.phase == "complete":
		notice = "Onboarding is deferred or already complete. Return to the terminal."
		return_requested = true
	elif status.phase == "intake":
		node_id = "in.start"
	elif status.phase == "orientation":
		_route_offer()
	else:
		last_error = "Intake is not available at the saved phase: " + str(status.phase)


func current_node() -> Dictionary:
	return Data.NODES.get(node_id, {}).duplicate(true)


func choices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if return_requested:
		return result
	var status := _onboarding.get_status()
	if not status.ok or status.deferred:
		return result
	for choice in current_node().get("choices", []):
		if not choice.has("observation") or status.observations.get(choice["observation"], false) == true:
			result.append(choice.duplicate(true))
	return result


func advance() -> bool:
	var node := current_node()
	if return_requested or not node.has("next"):
		return false
	return _go(str(node["next"]))


func choose(choice_id: String) -> bool:
	for choice in choices():
		if choice["id"] == choice_id:
			return _go(str(choice["target"]))
	return false


func leave() -> bool:
	if return_requested:
		return true
	# Invalid entry is a read-only escape, never an implicit phase mutation.
	if node_id.is_empty():
		return_requested = true
		return true
	return _go("exit.defer")


func _route_offer() -> void:
	node_id = "or.welcome" if _company.is_employed_by() else "or.offer"


func _go(target: String) -> bool:
	confirmed = false
	last_error = ""
	notice = ""
	if return_requested or not _valid_target(target):
		return false
	var status := _onboarding.get_status()
	var expected := "orientation" if node_id.begins_with("or.") else "intake"
	if not status.ok or status.deferred or status.phase != expected:
		last_error = "The saved phase has changed or is unavailable. Return to the terminal and resume explicitly."
		node_id = ""
		return false
	match target:
		"exit.defer":
			var result := _onboarding.defer()
			if not result.ok:
				return _failed(result, "Returning to the terminal")
			confirmed = true
			return_requested = true
			notice = "Checkpoint deferred. Resume from the terminal."
		"exit.intake_complete":
			var result := _onboarding.complete_step("intake")
			if not result.ok:
				return _failed(result, "Intake")
			confirmed = true
			notice = "Intake checkpoint saved."
			_route_offer()
		"exit.join":
			if _company.is_employed_by():
				node_id = "or.welcome"
				notice = "Existing employment confirmed."
				return true
			var result := _company.join_company()
			if not result.ok or not _company.is_employed_by():
				node_id = "or.join_error"
				return _failed(result, "Employment")
			confirmed = true
			notice = "Employment confirmed. Starter allowance awarded: %d game dollars." % int(result.stipend_awarded)
			node_id = "or.welcome"
		"exit.orientation_complete":
			var result := _onboarding.complete_step("orientation")
			if not result.ok:
				node_id = "or.save_error"
				return _failed(result, "Orientation; existing employment remains recorded")
			confirmed = true
			notice = "Orientation checkpoint saved."
			return_requested = true
		"or.route":
			_route_offer()
		_:
			node_id = target
	return true


func _failed(result: Dictionary, operation: String) -> bool:
	last_error = "%s could not be confirmed (%s). Your last saved checkpoint is unchanged. Retry or stay here." % [operation, str(result.get("error", "unknown"))]
	return false
