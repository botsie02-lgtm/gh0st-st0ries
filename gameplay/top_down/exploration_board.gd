extends Control
## Draws a logical 16-pixel tile grid with original geometric placeholders.

const TILE := 16
var _rows: Array = []
var _targets: Array = []
var _cell := Vector2i.ZERO
var _facing := Vector2i.DOWN
var _nearby_id := ""

func present(rows: Array, targets: Array, cell: Vector2i, facing: Vector2i, nearby_id: String) -> void:
	_rows = rows
	_targets = targets
	_cell = cell
	_facing = facing
	_nearby_id = nearby_id
	queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("11181d"))
	if _rows.is_empty():
		return
	var first_row: String = _rows[0]
	var map_size := Vector2(first_row.length() * TILE, _rows.size() * TILE)
	var scale_factor := minf(size.x / map_size.x, size.y / map_size.y)
	if scale_factor <= 0.0:
		return
	if scale_factor >= 1.0:
		scale_factor = floorf(scale_factor)
	var origin := ((size - map_size * scale_factor) * 0.5).floor()
	draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
	for y in range(_rows.size()):
		var row: String = _rows[y]
		for x in range(row.length()):
			_draw_tile(Vector2(x, y) * TILE, row.substr(x, 1), (x + y) % 2 == 0)
	for entry in _targets:
		_draw_target(entry)
	var pos := Vector2(_cell) * TILE
	# Employee silhouette, jacket, face and facing indicator.
	_rect(pos, Vector2(3, 3), Vector2(10, 12), "0b1015")
	_rect(pos, Vector2(4, 7), Vector2(8, 6), "70adb0")
	_rect(pos, Vector2(5, 3), Vector2(6, 5), "e3d5b3")
	_rect(pos, Vector2(7, 7) + Vector2(_facing) * 5, Vector2(2, 2), "f2e8ce")
	draw_set_transform(Vector2.ZERO)

func _draw_tile(pos: Vector2, symbol: String, alternate: bool) -> void:
	_rect(pos, Vector2.ZERO, Vector2(16, 16), "303c40" if alternate else "344145")
	match symbol:
		"#":
			_rect(pos, Vector2.ZERO, Vector2(16, 16), "161f27")
			_rect(pos, Vector2(0, 1), Vector2(16, 4), "52636a")
			_rect(pos, Vector2(1, 6), Vector2(14, 8), "293740")
		"C":
			_rect(pos, Vector2(1, 1), Vector2(14, 14), "141a1c")
			_rect(pos, Vector2(2, 2), Vector2(12, 10), "8a7454")
			_rect(pos, Vector2(3, 3), Vector2(10, 2), "b19a70")
			_rect(pos, Vector2(7, 5), Vector2(2, 7), "594a3b")
		_:
			_rect(pos, Vector2(0, 15), Vector2(16, 1), "29363a")

func _draw_target(target: Dictionary) -> void:
	var pos := Vector2(target["cell"]) * TILE
	match String(target.get("kind", "")):
		"npc":
			_rect(pos, Vector2(3, 3), Vector2(10, 12), "151b22")
			_rect(pos, Vector2(4, 7), Vector2(8, 6), "b38e61")
			_rect(pos, Vector2(5, 3), Vector2(6, 5), "d6c2a5")
		"document":
			_rect(pos, Vector2(3, 3), Vector2(10, 11), "e3d6b6")
			for y in [5, 8, 11]:
				_rect(pos, Vector2(5, y), Vector2(6, 1), "5c6261")
		"item":
			_rect(pos, Vector2(2, 2), Vector2(12, 12), "575066")
			_rect(pos, Vector2(4, 4), Vector2(6, 6), "e8d8af")
			_rect(pos, Vector2(6, 6), Vector2(2, 2), "575066")
			_rect(pos, Vector2(9, 8), Vector2(2, 5), "e8d8af")
			_rect(pos, Vector2(10, 11), Vector2(3, 2), "e8d8af")
		"door", "exit":
			_rect(pos, Vector2(2, 1), Vector2(12, 14), "17252a")
			_rect(pos, Vector2(3, 2), Vector2(10, 3), "9dc3a5")
			_rect(pos, Vector2(11, 7), Vector2(2, 2), "e3d6b6")
		_:
			_rect(pos, Vector2(4, 4), Vector2(8, 8), "b2bcb9")
	if target["id"] == _nearby_id:
		draw_rect(Rect2(pos + Vector2.ONE, Vector2(14, 14)), Color("f4d897"), false, 1.0)

func _rect(pos: Vector2, offset: Vector2, extent: Vector2, color: String) -> void:
	draw_rect(Rect2(pos + offset, extent), Color(color))
