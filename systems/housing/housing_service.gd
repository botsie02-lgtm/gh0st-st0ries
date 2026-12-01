extends RefCounted
## Synchronous main-thread domain service. No separate inventory or save file.
const State = preload("res://core/game_state.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const Layout = preload("res://content/housing/starter_layout.gd")
const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const RADIO := "ITEM-YESTERDAY-RADIO"
const ADDRESS := "afterhours.invalid"
const PLACEABLE := [RADIO, "ITEM-FLASHLIGHT", "ITEM-ODD-COIN"]
const FORECASTS := [
	"Yesterday: light rain in unoccupied rooms. Do not answer the second knock.",
	"Yesterday: fog in the corridor, clearing before it arrived.",
	"Yesterday: sunshine at midnight. The window remembers another sky.",
	"Yesterday: a cold front moved through an empty chair.",
]
var _state: State
var _company: Company

func _init(state: State) -> void:
	_state = state
	_company = Company.new(state)

func can_enter() -> bool:
	return _company.has_accommodation_entitlement(Layout.ID)

func _result(snapshot: Dictionary, error: String = "") -> Dictionary:
	return {"ok": error.is_empty(), "error": error, "revision": snapshot.revision}

func _residence(snapshot: Dictionary) -> Dictionary:
	return snapshot.extensions.get("residence", {})

func _owned(snapshot: Dictionary, instance_id: String) -> Dictionary:
	for item in snapshot.inventory:
		if item.instance_id == instance_id:
			return item
	return {}

func _cell(record: Variant) -> Vector2i:
	if not record is Dictionary:
		return Vector2i(-1, -1)
	var x: Variant = record.get("x")
	var y: Variant = record.get("y")
	for value in [x, y]:
		if not (value is int or value is float):
			return Vector2i(-1, -1)
		if not is_finite(float(value)) or float(value) != floor(float(value)) or value < 0 or value > 100:
			return Vector2i(-1, -1)
	return Vector2i(int(x), int(y))

func _valid_placements(snapshot: Dictionary, placements: Variant) -> bool:
	if not placements is Dictionary:
		return false
	var targets := Layout.fixtures()
	for instance_id in placements:
		var item := _owned(snapshot, instance_id)
		var cell := _cell(placements[instance_id])
		if item.is_empty() or not item.id in PLACEABLE or cell == Layout.SPAWN:
			return false
		if not Grid.can_enter(Layout.ROWS, targets, cell):
			return false
		targets.append({"cell": cell})
	return _connected(targets)

## Keep every remaining floor cell reachable from the reserved spawn and
## each solid object adjacent to at least one reachable floor cell.
func _connected(targets: Array) -> bool:
	var visited := {Layout.SPAWN: true}
	var queue: Array[Vector2i] = [Layout.SPAWN]
	while not queue.is_empty():
		var here: Vector2i = queue.pop_front()
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = here + direction
			if not visited.has(next) and Grid.can_enter(Layout.ROWS, targets, next):
				visited[next] = true
				queue.append(next)
	for y in range(Layout.ROWS.size()):
		for x in range(Layout.ROWS[y].length()):
			var cell := Vector2i(x, y)
			if Grid.can_enter(Layout.ROWS, targets, cell) and not visited.has(cell):
				return false
	for target in targets:
		var adjacent := false
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if visited.has(target.cell + direction):
				adjacent = true
		if not adjacent:
			return false
	return true

func list_placeable() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if can_enter():
		for item in Inventory.list_owned(_state):
			if item.id in PLACEABLE:
				result.append(item)
	return result

func placement_status() -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	if not can_enter():
		return _result(snapshot, "access_denied")
	if not _valid_placements(snapshot, _residence(snapshot).get("placements", {})):
		return _result(snapshot, "invalid_residence_state")
	return _result(snapshot)

func list_placements() -> Array:
	var result: Array = []
	var snapshot := _state.get_transaction_snapshot()
	var placements: Variant = _residence(snapshot).get("placements", {})
	if not can_enter() or not _valid_placements(snapshot, placements):
		return result
	for instance_id in placements:
		var item := _owned(snapshot, instance_id)
		result.append({"instance_id": instance_id, "definition_id": item.id,
			"name": item.name, "cell": _cell(placements[instance_id])})
	return result

func place(instance_id: String, cell: Vector2i, player_cell: Vector2i = Layout.SPAWN, expected_revision: int = -1) -> Dictionary:
	return _change("place", instance_id, cell, player_cell, expected_revision)

func move(instance_id: String, cell: Vector2i, player_cell: Vector2i = Layout.SPAWN, expected_revision: int = -1) -> Dictionary:
	return _change("move", instance_id, cell, player_cell, expected_revision)

func remove(instance_id: String, expected_revision: int = -1) -> Dictionary:
	return _change("remove", instance_id, Vector2i.ZERO, Layout.SPAWN, expected_revision)

func _change(action: String, instance_id: String, cell: Vector2i, player_cell: Vector2i, expected_revision: int) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	if not can_enter():
		return _result(snapshot, "access_denied")
	if expected_revision != -1 and snapshot.revision != expected_revision:
		return _result(snapshot, "stale_revision")
	var item := _owned(snapshot, instance_id)
	if item.is_empty():
		return _result(snapshot, "not_owned")
	if not item.id in PLACEABLE:
		return _result(snapshot, "not_placeable")
	var residence := _residence(snapshot)
	var raw: Variant = residence.get("placements", {})
	if not _valid_placements(snapshot, raw):
		return _result(snapshot, "invalid_residence_state")
	var placements: Dictionary = raw
	if action == "place" and placements.has(instance_id):
		return _result(snapshot, "already_placed")
	if action != "place" and not placements.has(instance_id):
		return _result(snapshot, "not_placed")
	if action == "remove":
		placements.erase(instance_id)
	else:
		if cell == player_cell or cell == Layout.SPAWN:
			return _result(snapshot, "reserved_cell")
		if action == "move" and _cell(placements[instance_id]) == cell:
			return _result(snapshot)
		placements[instance_id] = {"x": cell.x, "y": cell.y}
		if not _valid_placements(snapshot, placements):
			return _result(snapshot, "invalid_placement")
	residence["placements"] = placements
	return _state.commit_transaction(snapshot.revision, {"extensions": {"residence": residence}},
		"residence_item_" + action, {"residence_id": Layout.ID, "instance_id": instance_id})

## Deterministic fictional forecast; injected day key, no wall clock or network.
func inspect(instance_id: String, day_key: String) -> Dictionary:
	var snapshot := _state.get_transaction_snapshot()
	if not can_enter():
		return _result(snapshot, "access_denied")
	var residence := _residence(snapshot)
	var placements: Variant = residence.get("placements", {})
	if not _valid_placements(snapshot, placements):
		return _result(snapshot, "invalid_residence_state")
	if not placements.has(instance_id):
		return _result(snapshot, "not_placed")
	var item := _owned(snapshot, instance_id)
	if item.id != RADIO:
		var ordinary := _result(snapshot)
		ordinary["text"] = item.name + ". Quiet for now."
		return ordinary
	if day_key.strip_edges().is_empty() or day_key.length() > 128:
		return _result(snapshot, "invalid_day_key")
	var index := day_key.sha256_text().substr(0, 6).hex_to_int() % FORECASTS.size()
	var result := _result(snapshot)
	if residence.get("radio_clue") != ADDRESS:
		residence["radio_clue"] = ADDRESS
		result = _state.commit_transaction(snapshot.revision, {"extensions": {"residence": residence}},
			"residence_radio_clue_discovered", {"instance_id": instance_id, "address": ADDRESS})
	if result.ok:
		result["text"] = FORECASTS[index] + " A voice whispers: " + ADDRESS
		result["address"] = ADDRESS
	return result
