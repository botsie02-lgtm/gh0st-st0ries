extends RefCounted
## Pure grid rules; no input, rendering, or persistent state.

static func can_enter(rows: Array, targets: Array, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= rows.size():
		return false
	var row: String = rows[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return false
	if row.substr(cell.x, 1) != ".":
		return false
	for entry in targets:
		var target: Dictionary = entry
		if target.get("solid", true) and target["cell"] == cell:
			return false
	return true

static func step(rows: Array, targets: Array, cell: Vector2i, direction: Vector2i) -> Vector2i:
	if absi(direction.x) + absi(direction.y) != 1:
		return cell
	var next := cell + direction
	return next if can_enter(rows, targets, next) else cell

static func nearby(targets: Array, cell: Vector2i, facing: Vector2i) -> Dictionary:
	# Prefer the object in front of the player; otherwise use authored order.
	var fallback: Dictionary = {}
	for entry in targets:
		var target: Dictionary = entry
		var offset: Vector2i = target["cell"] - cell
		if absi(offset.x) + absi(offset.y) > 1:
			continue
		if offset == facing:
			return target
		if fallback.is_empty():
			fallback = target
	return fallback
