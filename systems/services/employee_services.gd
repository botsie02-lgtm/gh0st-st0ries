extends RefCounted
## Trusted composition root. One state, one company predicate, no UI authorization.
const State = preload("res://core/game_state.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Purchase = preload("res://systems/economy/purchase_service.gd")

static func create(state: State) -> Dictionary:
	var companies := Company.new(state)
	# Capture the RefCounted service in the closure, retaining its lifetime even
	# when a caller keeps only the economy service.
	var authorize := func(snapshot: Dictionary) -> bool:
		return companies.can_access_company_shop_in_snapshot(snapshot)
	return {"company": companies, "economy": Purchase.new(state, authorize)}
