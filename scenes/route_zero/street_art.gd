extends Control
## Presentation only. Reads the composed controller; never moves it or grants evidence.
const Tiles = preload("res://assets/pixel/environment/street_tiles.svg")
const Shelter = preload("res://assets/pixel/environment/bus_shelter.svg")
const Timetable = preload("res://assets/pixel/environment/timetable.svg")
const StrangeTimetable = preload("res://assets/pixel/environment/timetable_anomaly.svg")
const Bus = preload("res://assets/pixel/environment/bus_ordinary.svg")
const StrangeBus = preload("res://assets/pixel/environment/bus_anomalous.svg")
const Reflection = preload("res://assets/pixel/environment/bus_reflection.svg")
const Nessa = preload("res://assets/pixel/characters/nessa.svg")
const Players := {
	"PLAYER-01": preload("res://assets/pixel/characters/player-01.svg"),
	"PLAYER-02": preload("res://assets/pixel/characters/player-02.svg"),
	"PLAYER-03": preload("res://assets/pixel/characters/player-03.svg")
}
var controller: Control
var inspecting_reflection := false
var _inspection_elapsed := 0.0
var preset := "PLAYER-01"
var reduced_motion := false
var stage := "street"
var _elapsed := 0.0
var _walk_time := 0.0
var _last_cell := Vector2i(-1,-1)
var _previous_stage := ""
var _frame := 1
var _walk_index := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true

func _process(delta: float) -> void:
	if not is_instance_valid(controller):
		return
	if stage != _previous_stage:
		_elapsed = 0.0
		_previous_stage = stage
	_elapsed += delta
	_inspection_elapsed = _inspection_elapsed + delta if inspecting_reflection else 0.0
	var cell: Vector2i = controller.player_cell
	if cell != _last_cell:
		_last_cell = cell
		_walk_time = 0.22
		_walk_index = (_walk_index + 1) % 4
		_frame = [0,1,2,1][_walk_index]
	_walk_time = maxf(0.0, _walk_time - delta)
	if _walk_time == 0.0 or reduced_motion:
		_frame = 1
	queue_redraw()

func _tile(x: int, y: int, atlas: Vector2i) -> void:
	draw_texture_rect_region(Tiles, Rect2(x*16,y*16,16,16), Rect2(Vector2(atlas)*16,Vector2(16,16)))

func _sprite(sheet: Texture2D, cell: Vector2i, row: int, frame: int) -> void:
	var point := Vector2(cell)*16 + Vector2(0,-8)
	draw_texture_rect_region(sheet, Rect2(point,Vector2(16,24)), Rect2(frame*16,row*24,16,24))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size), Color("171e29"))
	if not is_instance_valid(controller) or size.x <= 0 or size.y <= 0:
		return
	var factor := minf(size.x/320.0,size.y/160.0)
	if factor >= 1.0:
		factor = floorf(factor)
	draw_set_transform(((size-Vector2(320,160)*factor)*0.5).floor(),0.0,Vector2.ONE*factor)
	for y in range(10):
		for x in range(20):
			var atlas := Vector2i(4 if (x+y)%3==0 else 3,0)
			if y==0:
				atlas=Vector2i(3 if x<6 else 2,1)
			elif y==6:
				atlas=Vector2i(0,1)
			elif y>6:
				atlas=Vector2i(1 if (x+y)%2==0 else 0,0)
			_tile(x,y,atlas)
	# Fixed warm streetlight pools and wet pavement marks, no flashing.
	for x in [48,240]:
		draw_rect(Rect2(x-18,62,36,6),Color(0.82,0.66,0.39,0.22))
		draw_rect(Rect2(x-10,72,20,2),Color(0.82,0.66,0.39,0.35))
		draw_rect(Rect2(x,8,2,47),Color("687e87"))
		draw_rect(Rect2(x-4,7,10,4),Color("eee2c7"))
		draw_rect(Rect2(x-4,145,8,2),Color(0.82,0.66,0.39,0.3))
	draw_texture_rect(Shelter,Rect2(112,0,64,48),false)
	draw_texture_rect(StrangeTimetable if stage=="threshold" else Timetable,Rect2(136,8,24,24),false)
	if stage=="street" or stage=="ordinary":
		# Optional generic passenger sprite was not delivered: anonymous silhouette.
		draw_rect(Rect2(197,31,8,15),Color("634e43"))
		draw_rect(Rect2(198,26,6,6),Color("b9956d"))
	if stage in ["ordinary","threshold","nessa","depart"]:
		var bus_x := 112.0
		var reflection_x := bus_x
		if stage=="ordinary" and not reduced_motion:
			bus_x = lerpf(192.0,112.0,clampf(_elapsed/0.7,0.0,1.0))
			reflection_x = bus_x
		elif stage in ["threshold","nessa"]:
			if not reduced_motion:
				bus_x = lerpf(192.0,112.0,clampf(_elapsed/0.6,0.0,1.0))
			# Deliberately separate positions; persists until player advances.
			reflection_x = 184.0 if reduced_motion else lerpf(192.0,184.0,clampf((_elapsed-0.6)/0.7,0.0,1.0))
			if inspecting_reflection and not reduced_motion:
				reflection_x = lerpf(184.0,bus_x,clampf((_inspection_elapsed-0.8)/1.2,0.0,1.0))
		elif stage=="depart":
			bus_x = 160.0 if reduced_motion else lerpf(112.0,320.0,clampf(_elapsed/1.2,0.0,1.0))
			reflection_x = bus_x
		draw_texture_rect(Reflection,Rect2(reflection_x,144,128,16),false)
		draw_texture_rect(StrangeBus if stage in ["threshold","nessa"] else Bus,Rect2(bus_x,96,128,48),false)

	if stage=="nessa" or stage=="depart" or stage=="contact":
		_sprite(Nessa,Vector2i(17,3),1,1)
	# Shared proximity rules select the same target as the input controller.
	var grid = preload("res://gameplay/top_down/grid_movement.gd")
	var nearby: Dictionary = grid.nearby(controller._active_targets(controller.room_id),controller.player_cell,controller.facing)
	if not nearby.is_empty():
		draw_rect(Rect2(Vector2(nearby.cell)*16+Vector2.ONE,Vector2(14,14)),Color("eee2c7"),false,1.0)
	var facing: Vector2i = controller.facing
	var row := 0
	match facing:
		Vector2i.LEFT: row=1
		Vector2i.RIGHT: row=2
		Vector2i.UP: row=3
	var cell: Vector2i = controller.player_cell
	_sprite(Players.get(preset,Players["PLAYER-01"]),cell,row,_frame)
	# Shopping bag is a drawn prop, not an inventory item.
	draw_rect(Rect2(Vector2(cell)*16+Vector2(12,7),Vector2(4,7)),Color("d9d0b7"))
	draw_rect(Rect2(Vector2(cell)*16+Vector2(13,5),Vector2(2,2)),Color("b9956d"))
	draw_set_transform(Vector2.ZERO)
