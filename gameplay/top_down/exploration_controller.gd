extends VBoxContainer
## Reusable input, grid movement, room transitions, and proximity interactions.
## Configure before adding to the scene tree; connect signals for Story actions.

signal target_interacted(target_id: String)
signal return_requested
signal room_changed(new_room_id: String)

const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const Board = preload("res://gameplay/top_down/exploration_board.gd")
const REPEAT_SECONDS := 0.15

var room_id := ""
var player_cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var _rooms: Dictionary = {}
var _disabled: Dictionary = {}
var _starting_room := ""
var _starting_cell := Vector2i.ZERO
var _title := ""
var _touch_direction := Vector2i.ZERO
var _last_direction := Vector2i.ZERO
var _repeat_left := 0.0
## Opt-in: when an external dialogue control has focus, arrows navigate UI; WASD still moves.
var reserve_gui_arrows := false
var _board: Board
var _room_label: Label
var _status_label: Label
var _prompt_label: Label
var _feedback_label: Label

func configure(rooms: Dictionary, starting_room: String, starting_cell: Vector2i, title: String) -> void:
	_rooms = rooms.duplicate(true)
	_starting_room = starting_room
	_starting_cell = starting_cell
	_title = title

func _ready() -> void:
	_build_ui()
	if not enter_room(_starting_room, _starting_cell):
		show_feedback("Invalid starting room or cell.")
		set_physics_process(false)

func _physics_process(delta: float) -> void:
	var direction := _read_direction()
	if direction == Vector2i.ZERO:
		_last_direction = Vector2i.ZERO
		_repeat_left = 0.0
		return
	_repeat_left -= delta
	if direction != _last_direction or _repeat_left <= 0.0:
		try_step(direction)
		_repeat_left = REPEAT_SECONDS
	_last_direction = direction

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			interact_nearby()
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touch_direction = Vector2i.ZERO
		_last_direction = Vector2i.ZERO

func _read_direction() -> Vector2i:
	if _touch_direction != Vector2i.ZERO:
		return _touch_direction
	var use_arrows := not reserve_gui_arrows or get_viewport().gui_get_focus_owner() == null
	var left := Input.is_physical_key_pressed(KEY_A) or (use_arrows and Input.is_key_pressed(KEY_LEFT))
	var right := Input.is_physical_key_pressed(KEY_D) or (use_arrows and Input.is_key_pressed(KEY_RIGHT))
	var up := Input.is_physical_key_pressed(KEY_W) or (use_arrows and Input.is_key_pressed(KEY_UP))
	var down := Input.is_physical_key_pressed(KEY_S) or (use_arrows and Input.is_key_pressed(KEY_DOWN))
	var x := int(right) - int(left)
	var y := int(down) - int(up)
	# Four directions only; horizontal takes precedence if both axes are held.
	return Vector2i(x, 0) if x != 0 else Vector2i(0, y)

func _rows(for_room: String) -> Array:
	var room: Dictionary = _rooms.get(for_room, {})
	return room.get("rows", [])

func _active_targets(for_room: String) -> Array:
	var room: Dictionary = _rooms.get(for_room, {})
	var targets: Array = []
	for entry in room.get("targets", []):
		var target: Dictionary = entry
		if not _disabled.has(target["id"]):
			targets.append(target)
	return targets

func enter_room(new_room_id: String, spawn: Vector2i) -> bool:
	if not _rooms.has(new_room_id):
		return false
	if not Grid.can_enter(_rows(new_room_id), _active_targets(new_room_id), spawn):
		return false
	room_id = new_room_id
	player_cell = spawn
	facing = Vector2i.DOWN
	_refresh()
	room_changed.emit(room_id)
	return true

func try_step(direction: Vector2i) -> bool:
	if absi(direction.x) + absi(direction.y) != 1 or room_id.is_empty():
		return false
	facing = direction
	var previous := player_cell
	player_cell = Grid.step(_rows(room_id), _active_targets(room_id), player_cell, direction)
	_refresh()
	return previous != player_cell

func interact_nearby() -> bool:
	if room_id.is_empty():
		return false
	var target := Grid.nearby(_active_targets(room_id), player_cell, facing)
	if target.is_empty():
		show_feedback("Nothing within reach.")
		return false
	if target.has("destination"):
		var destination: String = target["destination"]
		var spawn: Vector2i = target["spawn"]
		if not enter_room(destination, spawn):
			show_feedback("Passage unavailable.")
			return false
		show_feedback("Entered %s." % _rooms[room_id].get("name", room_id))
	else:
		target_interacted.emit(target["id"])
	return true

func set_target_enabled(target_id: String, enabled: bool) -> void:
	if enabled:
		_disabled.erase(target_id)
	else:
		_disabled[target_id] = true
	if is_node_ready():
		_refresh()

func set_status(message: String) -> void:
	_status_label.text = message

func show_feedback(message: String) -> void:
	_feedback_label.text = message

func _refresh() -> void:
	var targets := _active_targets(room_id)
	var target := Grid.nearby(targets, player_cell, facing)
	var room: Dictionary = _rooms.get(room_id, {})
	_room_label.text = "AREA // %s" % room.get("name", room_id)
	_prompt_label.text = "E / ENTER / SPACE or INTERACT: %s" % target["label"] if not target.is_empty() else "Approach a person, object or doorway."
	_board.present(_rows(room_id), targets, player_cell, facing, target.get("id", ""))

func _label(parent: Node, message: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _button(parent: Node, caption: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button

func _build_ui() -> void:
	add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	add_child(header)
	var heading := _label(header, _title, 24)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(header, "RETURN / ABORT", Vector2(164, 44)).pressed.connect(func(): return_requested.emit())
	_status_label = _label(self, "")
	_room_label = _label(self, "", 16)
	_room_label.modulate = Color("a7c8bd")

	_board = Board.new()
	_board.custom_minimum_size = Vector2(256, 160)
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_board)
	_prompt_label = _label(self, "")
	_prompt_label.modulate = Color("f4d897")
	_feedback_label = _label(self, "")
	_feedback_label.custom_minimum_size = Vector2(0, 48)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 16)
	add_child(controls)
	var pad := GridContainer.new()
	pad.columns = 3
	controls.add_child(pad)
	pad.add_child(Control.new())
	_direction_button(pad, "UP", Vector2i.UP)
	pad.add_child(Control.new())
	_direction_button(pad, "LEFT", Vector2i.LEFT)
	_direction_button(pad, "DOWN", Vector2i.DOWN)
	_direction_button(pad, "RIGHT", Vector2i.RIGHT)
	var help := _label(controls, "WASD / arrows to move\nTouch: hold a direction", 16)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button(controls, "INTERACT", Vector2(140, 56)).pressed.connect(func(): interact_nearby())

func _direction_button(parent: Node, caption: String, direction: Vector2i) -> void:
	var button := _button(parent, caption, Vector2(68, 44))
	button.button_down.connect(func():
		_touch_direction = direction
		# A quick tap must move once, even between physics frames.
		try_step(direction)
		_last_direction = direction
		_repeat_left = REPEAT_SECONDS
	)
	button.button_up.connect(func():
		if _touch_direction == direction:
			_touch_direction = Vector2i.ZERO
			_last_direction = Vector2i.ZERO
	)


## Scene-local passive renderer overlay; keep shared grid and collision authoritative.
func attach_renderer(renderer: Control) -> bool:
	if not is_instance_valid(_board) or renderer.get_parent() != null:
		return false
	_board.add_child(renderer)
	renderer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	renderer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return true

func nearby_target() -> Dictionary:
	return Grid.nearby(_active_targets(room_id), player_cell, facing).duplicate(true)

## Lock player input without freezing the renderer. Existing scenes are unchanged
## unless they invoke this method. Programmatic grid operations remain available.
func set_exploration_input_enabled(enabled: bool) -> void:
	set_physics_process(enabled)
	set_process_unhandled_key_input(enabled)
	_touch_direction = Vector2i.ZERO
	_last_direction = Vector2i.ZERO
	_repeat_left = 0.0
	for child in get_children():
		if child is HBoxContainer:
			_set_input_buttons(child, enabled)

func _set_input_buttons(parent: Node, enabled: bool) -> void:
	for child in parent.get_children():
		if child is Button:
			child.disabled = not enabled
		_set_input_buttons(child, enabled)
