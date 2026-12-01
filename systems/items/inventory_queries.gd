extends RefCounted
const State = preload("res://core/game_state.gd")

## Inventory membership is authoritative ownership for the current employee.
## Unknown Story definitions are intentionally not filtered.
static func list_owned(state: State, definition_id: String = "") -> Array[Dictionary]:
	var snapshot := state.get_transaction_snapshot()
	var result: Array[Dictionary] = []
	for item in snapshot.inventory:
		if definition_id.is_empty() or item.id == definition_id:
			result.append(item)
	return result

static func find_instance(state: State, instance_id: String) -> Dictionary:
	for item in list_owned(state):
		if item.instance_id == instance_id:
			return item
	return {}

static func owns_instance(state: State, instance_id: String) -> bool:
	return not find_instance(state, instance_id).is_empty()

static func ownership(state: State, instance_id: String) -> Dictionary:
	var item := find_instance(state, instance_id)
	if item.is_empty():
		return {}
	return {"owner_id": state.get_transaction_snapshot().employee.id,
		"instance_id": instance_id, "definition_id": item.id,
		"provenance": item.metadata.get("provenance", {"kind": "legacy_or_story", "metadata": item.metadata})}
