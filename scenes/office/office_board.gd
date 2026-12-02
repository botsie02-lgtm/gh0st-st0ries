extends Control
## Office-local renderer; exploration remains authoritative for movement,
## facing, targets and proximity. No collision or input logic here.
const Layout = preload("res://content/office/office_layout.gd")
const Content = preload("res://content/office/office_content.gd")
const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const TILE := 16
var exploration: Exploration
var appearance := "PLAYER-01"
var _last_cell := Vector2i(-1, -1)
var _last_facing := Vector2i.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)

func _process(_delta: float) -> void:
	if exploration != null and (_last_cell != exploration.player_cell or _last_facing != exploration.facing):
		_last_cell = exploration.player_cell
		_last_facing = exploration.facing
		queue_redraw()

func _region(asset: String, id: String) -> Rect2:
	for region in Content.ART[asset].regions:
		if region.id == id:
			var r: Array = region.rect
			return Rect2(r[0], r[1], r[2], r[3])
	return Rect2()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("302722"))
	if exploration == null:
		return
	var extent := Vector2(16 * TILE, Layout.ROWS.size() * TILE)
	var scale_factor := minf(size.x / extent.x, size.y / extent.y)
	if scale_factor <= 0:
		return
	if scale_factor >= 1:
		scale_factor = floorf(scale_factor)
	var origin := ((size - extent * scale_factor) * 0.5).floor()
	draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
	for y in range(Layout.ROWS.size()):
		for x in range(16):
			var tile := "floor_scuffed" if (x + y * 3) % 5 == 0 else "floor"
			if Layout.ROWS[y].substr(x, 1) == "#":
				tile = "wall_corner" if x == 0 or x == 15 else "wall"
				if y == 0 and x in [6, 7, 8]:
					tile = "wall_window"
			elif y >= 7 and x in [6, 7, 8, 9]:
				tile = "rug" if y == 7 else "threshold"
			var rect := Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE))
			draw_texture_rect_region(Content.TEXTURES["OFFICE-TILES"], rect, _region("OFFICE-TILES", tile))
	# Warm desk-light patches, restrained and static; no hidden clue in colour.
	for cell in [Vector2(4, 4), Vector2(8, 4), Vector2(10, 2)]:
		draw_rect(Rect2(cell * TILE - Vector2(8, 12), Vector2(48, 38)), Color(1.0, 0.72, 0.28, 0.09))
	var entries := Layout.props()
	for target in Layout.targets():
		if Content.STAFF.has(target.id):
			entries.append({"asset": Content.STAFF[target.id][2], "anchor": _foot(target.cell), "direction": "down"})
	entries.append({"asset": appearance, "anchor": _foot(exploration.player_cell), "direction": _direction(exploration.facing)})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("depth", a.anchor.y)) < float(b.get("depth", b.anchor.y)))
	for entry in entries:
		_draw_entry(entry)
	var nearby := Grid.nearby(Layout.targets(), exploration.player_cell, exploration.facing)
	if not nearby.is_empty():
		draw_rect(Rect2(Vector2(nearby.cell) * TILE + Vector2.ONE, Vector2(14, 14)), Color("f4d897"), false, 1.0)
	draw_set_transform(Vector2.ZERO)

func _foot(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2(8, 15)

func _direction(facing: Vector2i) -> String:
	match facing:
		Vector2i.UP: return "up"
		Vector2i.LEFT: return "left"
		Vector2i.RIGHT: return "right"
	return "down"

func _draw_entry(entry: Dictionary) -> void:
	var asset: String = entry.asset
	var record: Dictionary = Content.ART[asset]
	var texture: Texture2D = Content.TEXTURES[asset]
	var anchor: Vector2 = entry.anchor
	if record.kind == "character_sheet":
		var foot: Array = record.foot_anchor
		var source := _region(asset, String(entry.direction) + "_" + str(record.idle_frame))
		draw_texture_rect_region(texture, Rect2(anchor - Vector2(foot[0], foot[1]), source.size), source)
	else:
		var bottom: Array = record.anchor
		draw_texture(texture, anchor - Vector2(bottom[0], bottom[1]))
