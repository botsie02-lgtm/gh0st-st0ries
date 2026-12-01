extends Control
const State = preload("res://core/game_state.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Layout = preload("res://content/housing/starter_layout.gd")
const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const TERMINAL := "res://scenes/boot/boot.tscn"

var state: State
var day_key := "prototype-day-01"
var housing: Housing
var exploration: Exploration
var _items: OptionButton
var _actions: Array[Button] = []
var _container: VBoxContainer
var _returning := false
var _blocked := false

func _ready() -> void:
	if state == null:
		state = get_node_or_null("/root/GameState") as State
	housing = Housing.new(state)
	var background := ColorRect.new()
	background.color = Color("392e2c")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container = VBoxContainer.new()
	add_child(_container)
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.offset_left = 24
	_container.offset_right = -24
	_container.offset_top = 16
	_container.offset_bottom = -16
	if not housing.placement_status().ok:
		_show_blocked()
		return
	exploration = Exploration.new()
	exploration.size_flags_vertical = Control.SIZE_EXPAND_FILL
	exploration.configure(Layout.rooms(housing.list_placements()), Layout.ROOM, Layout.SPAWN, "EMPLOYEE RESIDENCE // ROOM 01")
	exploration.target_interacted.connect(_interact)
	exploration.return_requested.connect(_return_to_terminal)
	_container.add_child(exploration)
	var line := HBoxContainer.new()
	_container.add_child(line)
	_items = OptionButton.new()
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_items)
	for action in ["Place ahead", "Move ahead", "Remove"]:
		var button := Button.new()
		button.text = action
		button.custom_minimum_size = Vector2(120, 44)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_change.bind(action))
		line.add_child(button)
		_actions.append(button)
	_refresh_items()
	exploration.set_status("Employer-issued bed, desk and wardrobe. Select an owned object; face an empty tile to place it.")
	exploration.show_feedback("The radiator ticks. Someone has left the clock unplugged.")
	state.state_changed.connect(_state_changed)

func _show_blocked() -> void:
	_blocked = true
	var label := Label.new()
	label.text = "Dorm unavailable: residence entitlement or placement data could not be verified."
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_container.add_child(label)
	var back := Button.new()
	back.text = "Return to employee terminal"
	back.pressed.connect(_return_to_terminal)
	_container.add_child(back)

func _refresh_items() -> void:
	var previous := _selected_id()
	_items.clear()
	var selected := 0
	var placed: Array = housing.list_placements()
	for item in housing.list_placeable():
		var suffix := ""
		for entry in placed:
			if entry.instance_id == item.instance_id:
				suffix = " (placed at %d,%d)" % [entry.cell.x, entry.cell.y]
		_items.add_item(item.name + suffix)
		var index := _items.item_count - 1
		_items.set_item_metadata(index, item.instance_id)
		if item.instance_id == previous:
			selected = index
	if _items.item_count > 0:
		_items.select(selected)
	else:
		_items.add_item("No placeable items owned")
		_items.set_item_metadata(0, "")
		_items.select(0)
	for button in _actions:
		button.disabled = _selected_id().is_empty()

func _selected_id() -> String:
	if _items == null or _items.selected < 0:
		return ""
	return String(_items.get_item_metadata(_items.selected))

func _state_changed() -> void:
	if _blocked or _returning:
		return
	if not housing.placement_status().ok:
		exploration.hide()
		exploration.set_physics_process(false)
		exploration.set_process_unhandled_key_input(false)
		_items.get_parent().hide()
		_show_blocked()
		return
	var cell := exploration.player_cell
	var facing := exploration.facing
	exploration.configure(Layout.rooms(housing.list_placements()), Layout.ROOM, Layout.SPAWN, "EMPLOYEE RESIDENCE // ROOM 01")
	if not exploration.enter_room(Layout.ROOM, cell):
		exploration.enter_room(Layout.ROOM, Layout.SPAWN)
	exploration.facing = facing
	_refresh_items()

func _change(action: String) -> void:
	if _blocked or _returning:
		return
	var instance_id := _selected_id()
	var cell := exploration.player_cell + exploration.facing
	var result: Dictionary
	match action:
		"Place ahead": result = housing.place(instance_id, cell, exploration.player_cell)
		"Move ahead": result = housing.move(instance_id, cell, exploration.player_cell)
		_: result = housing.remove(instance_id)
	if not _blocked:
		exploration.show_feedback("Room updated." if result.ok else "Unable to change room: " + result.error)

func _interact(target_id: String) -> void:
	if _blocked or _returning:
		return
	if not housing.can_enter():
		_state_changed()
		return
	if target_id.begins_with("item:"):
		var result := housing.inspect(target_id.trim_prefix("item:"), day_key)
		exploration.show_feedback(result.get("text", "Inspection unavailable: " + String(result.error)))
		return
	match target_id:
		"bed", "bed-foot": exploration.show_feedback("Clean sheets. The pillow still holds a faint impression.")
		"desk": exploration.show_feedback("A blank timesheet and a mug. No name has been written yet.")
		"wardrobe": exploration.show_feedback("Two hangers. One moves when the door is closed.")
		"chair": exploration.show_feedback("A perfectly ordinary chair.")
		"exit": _return_to_terminal()

func _return_to_terminal() -> void:
	if _returning:
		return
	_returning = true
	if get_tree().change_scene_to_file(TERMINAL) != OK:
		_returning = false
		if exploration != null:
			exploration.show_feedback("Terminal unavailable. Try again.")
