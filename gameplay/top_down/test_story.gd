extends Control

var player: ColorRect
var artifact: ColorRect
var status_label: Label
var instruction_label: Label
var has_completed_objective := false
const MOVE_SPEED := 240.0

func _ready() -> void:
	_build_scene()

func _process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	player.position += direction * MOVE_SPEED * delta
	player.position.x = clampf(player.position.x, 24.0, maxf(24.0, size.x - player.size.x - 24.0))
	player.position.y = clampf(player.position.y, 120.0, maxf(120.0, size.y - player.size.y - 24.0))

	if has_completed_objective:
		instruction_label.text = "Objective complete. Return to the employee terminal."
		return

	var distance := player.get_global_rect().get_center().distance_to(artifact.get_global_rect().get_center())
	if distance < 90.0:
		instruction_label.text = "[ENTER/SPACE] Inspect the unregistered object"
		if Input.is_action_just_pressed("ui_accept"):
			_collect_artifact()
	else:
		instruction_label.text = "Arrow keys: move   •   Approach the pale object"

func _build_scene() -> void:
	var background := ColorRect.new()
	background.color = Color("171a1d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var header := ColorRect.new()
	header.color = Color("0b0d0f")
	header.position = Vector2.ZERO
	header.size = Vector2(1280, 92)
	add_child(header)

	var title := Label.new()
	title.position = Vector2(28, 20)
	title.text = "FIELD DEPLOYMENT // GS-TEST-001"
	title.add_theme_font_size_override("font_size", 22)
	add_child(title)

	status_label = Label.new()
	status_label.position = Vector2(28, 53)
	status_label.text = "Objective: inspect the unregistered object."
	add_child(status_label)

	# Placeholder walls: intentionally ugly. The first milestone proves state and flow, not art.
	for wall_data in [
		[Vector2(120, 190), Vector2(720, 36)],
		[Vector2(120, 190), Vector2(36, 360)],
		[Vector2(120, 514), Vector2(720, 36)],
		[Vector2(804, 190), Vector2(36, 360)]
	]:
		var wall := ColorRect.new()
		wall.color = Color("43484d")
		wall.position = wall_data[0]
		wall.size = wall_data[1]
		add_child(wall)

	player = ColorRect.new()
	player.color = Color("d8dde3")
	player.position = Vector2(260, 330)
	player.size = Vector2(28, 28)
	add_child(player)

	artifact = ColorRect.new()
	artifact.color = Color("c6b6d9")
	artifact.position = Vector2(680, 350)
	artifact.size = Vector2(22, 22)
	add_child(artifact)

	instruction_label = Label.new()
	instruction_label.position = Vector2(28, 650)
	instruction_label.text = "Arrow keys: move"
	add_child(instruction_label)

	var return_button := Button.new()
	return_button.text = "RETURN / ABORT"
	return_button.position = Vector2(1060, 28)
	return_button.size = Vector2(180, 42)
	return_button.pressed.connect(_return_to_terminal)
	add_child(return_button)

func _collect_artifact() -> void:
	has_completed_objective = true
	artifact.visible = false
	GameState.add_item(
		"ITEM-TEST-KEY",
		"Unregistered Brass Key",
		{"source_story": "GS-TEST-001", "prototype": true}
	)
	GameState.discover_rule(
		"GS-TEST-001",
		"RULE-01",
		"The object can be safely handled while the room lights remain on."
	)
	GameState.record_event("story_objective_completed", {"story_id": "GS-TEST-001"})
	status_label.text = "Objective complete: item registered and field rule archived."

func _return_to_terminal() -> void:
	if has_completed_objective:
		GameState.record_event("story_completed", {"story_id": "GS-TEST-001"})
	else:
		GameState.record_event("story_abandoned", {"story_id": "GS-TEST-001"})
	get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")
