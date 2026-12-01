extends RefCounted
## Provisional employer dorm; all movable items occupy one floor cell.
const ID := "RES-STARTER-DORM"
const ROOM := "dorm"
const SPAWN := Vector2i(5, 6)
const ROWS := [
	"###########",
	"#.........#",
	"#.........#",
	"#.........#",
	"#.........#",
	"#.........#",
	"#.........#",
	"###########",
]

static func fixtures() -> Array:
	return [
		{"id": "bed", "cell": Vector2i(1, 1), "kind": "furniture", "label": "Bed"},
		{"id": "bed-foot", "cell": Vector2i(1, 2), "kind": "furniture", "label": "Bed"},
		{"id": "desk", "cell": Vector2i(8, 1), "kind": "document", "label": "Desk"},
		{"id": "wardrobe", "cell": Vector2i(9, 1), "kind": "furniture", "label": "Wardrobe"},
		{"id": "chair", "cell": Vector2i(8, 3), "kind": "furniture", "label": "Chair"},
		{"id": "exit", "cell": Vector2i(6, 6), "kind": "exit", "label": "Return to terminal"},
	]

static func rooms(placements: Array) -> Dictionary:
	var targets := fixtures()
	for record in placements:
		targets.append({"id": "item:" + String(record.instance_id), "cell": record.cell,
			"kind": "item", "label": record.name})
	return {ROOM: {"name": "Employer dormitory", "rows": ROWS.duplicate(), "targets": targets}}
