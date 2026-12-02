extends RefCounted
const ROOM := "office"
const SPAWN := Vector2i(7, 8)
const ROWS := [
	"################",
	"#..............#",
	"#..............#",
	"#..............#",
	"#..............#",
	"#..............#",
	"#..............#",
	"#..............#",
	"#..............#",
	"################",
]

## Solid targets and furniture share one authored collision map. Desk spans
## two cells; its visual anchor sits on the midpoint of the bottom edge.
static func targets() -> Array:
	return [
		_t("of.sign", 2, 7, "Sign-in notice", "document"),
		_t("of.printer", 3, 3, "Printer", "document"),
		_t("of.herbs", 7, 1, "Windowsill herbs", "document"),
		_t("of.equipment", 13, 2, "Equipment shelf", "document"),
		_t("of.board", 12, 1, "Dispatch board", "document"),
		_t("of.tea", 13, 7, "Tea station", "document"),
		_t("of.nessa", 4, 2, "Nessa Vale", "npc"),
		_t("of.ivo", 12, 3, "Ivo Renn", "npc"),
		_t("of.tamsin", 5, 6, "Tamsin Dey", "npc"),
		_t("of.anik", 8, 3, "Anik Sorel", "npc"),
		_t("of.leda", 11, 7, "Leda Quill", "npc"),
		_t("reception", 4, 4, "Reception desk", "furniture"),
		_t("reception-edge", 5, 4, "Reception desk", "furniture"),
		_t("intake-table", 8, 4, "Intake table", "furniture"),
		_t("intake-edge", 9, 4, "Intake table", "furniture"),
		_t("workstation", 10, 2, "Staff workstation", "furniture"),
		_t("workstation-edge", 11, 2, "Staff workstation", "furniture"),
		_t("cabinet", 1, 2, "Filing cabinet", "furniture"),
		_t("chair", 3, 6, "Waiting chair", "furniture"),
		_t("chair-two", 9, 6, "Spare chair", "furniture"),
		_t("exit", 8, 8, "Return to terminal", "exit"),
	]

static func _t(id: String, x: int, y: int, label: String, kind: String) -> Dictionary:
	return {"id": id, "cell": Vector2i(x, y), "label": label, "kind": kind, "solid": true}

static func rooms() -> Dictionary:
	return {ROOM: {"name": "Reception / staff room", "rows": ROWS.duplicate(), "targets": targets()}}

## World art positions expressed as tile-local bottom anchors. Wide desk
## anchor is at the join between two occupied cells.
static func props() -> Array:
	return [
		{"asset": "OFFICE-CABINET", "anchor": Vector2(24, 47)},
		{"asset": "OFFICE-DESK", "anchor": Vector2(80, 79)},
		{"asset": "OFFICE-DESK", "anchor": Vector2(144, 79)},
		{"asset": "OFFICE-DESK", "anchor": Vector2(176, 47)},
		{"asset": "OFFICE-CHAIR", "anchor": Vector2(56, 111)},
		{"asset": "OFFICE-CHAIR", "anchor": Vector2(152, 111)},
		{"asset": "OFFICE-PRINTER", "anchor": Vector2(56, 63)},
		{"asset": "OFFICE-HERBS", "anchor": Vector2(120, 31)},
		{"asset": "OFFICE-CABINET", "anchor": Vector2(216, 47)},
		{"asset": "OFFICE-FORM", "anchor": Vector2(40, 127)},
		{"asset": "OFFICE-FORM", "anchor": Vector2(200, 31)},
		{"asset": "OFFICE-MUG", "anchor": Vector2(216, 127)},
		{"asset": "OFFICE-FORM", "anchor": Vector2(136, 67), "depth": 79},
		{"asset": "OFFICE-MUG", "anchor": Vector2(72, 67), "depth": 79},
		{"asset": "OFFICE-DOOR", "anchor": Vector2(136, 143)},
	]
