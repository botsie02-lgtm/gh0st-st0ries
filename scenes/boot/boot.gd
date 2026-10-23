extends Control

var header_label: Label
var content_panel: VBoxContainer

func _ready() -> void:
	_build_terminal()
	_refresh_header()
	_show_tab("Assignments")
	if not GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.connect(_on_state_changed)

func _build_terminal() -> void:
	var background := ColorRect.new()
	background.color = Color("11151a")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 20)
	margin.add_child(root)

	var title := Label.new()
	title.text = "GH0ST // EMPLOYEE TERMINAL"
	title.add_theme_font_size_override("font_size", 26)
	root.add_child(title)

	header_label = Label.new()
	header_label.add_theme_font_size_override("font_size", 16)
	root.add_child(header_label)

	var divider := HSeparator.new()
	root.add_child(divider)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	root.add_child(nav)
	for tab_name in ["Assignments", "Inventory", "Archive", "Messages", "Personnel"]:
		var button := Button.new()
		button.text = tab_name
		button.pressed.connect(_show_tab.bind(tab_name))
		nav.add_child(button)

	content_panel = VBoxContainer.new()
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_constant_override("separation", 12)
	root.add_child(content_panel)

	var footer := Label.new()
	footer.text = "Foundation build // placeholder art and copy"
	footer.modulate = Color("7f8b96")
	root.add_child(footer)

func _on_state_changed() -> void:
	_refresh_header()

func _refresh_header() -> void:
	if header_label == null:
		return
	header_label.text = "EMPLOYEE: %s   |   ID: %s   |   EMPLOYER: %s   |   STATUS: %s" % [
		GameState.employee.name,
		GameState.employee.id,
		GameState.employee.employer,
		GameState.employee.status
	]

func _clear_content() -> void:
	for child in content_panel.get_children():
		child.queue_free()

func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	content_panel.add_child(label)

func _add_copy(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content_panel.add_child(label)

func _show_tab(tab_name: String) -> void:
	_clear_content()
	_add_heading(tab_name.to_upper())

	match tab_name:
		"Assignments":
			_add_copy("TEST ASSIGNMENT // Unregistered storage anomaly\nRisk: LOW?\nPurpose: prove that a Story can modify persistent employee state.")
			var deploy := Button.new()
			deploy.text = "DEPLOY TO TEST STORY"
			deploy.pressed.connect(_deploy_test_story)
			content_panel.add_child(deploy)
		"Inventory":
			if GameState.inventory.is_empty():
				_add_copy("No registered items.")
			else:
				for item in GameState.inventory:
					_add_copy("• %s  [%s]" % [item.get("name", "Unknown"), item.get("id", "?")])
		"Archive":
			if GameState.discoveries.is_empty():
				_add_copy("No field rules have been verified.")
			else:
				for story_id in GameState.discoveries:
					_add_copy("%s" % story_id)
					for rule_id in GameState.discoveries[story_id]:
						var rule = GameState.discoveries[story_id][rule_id]
						_add_copy("  %s — %s" % [rule_id, rule.text])
		"Messages":
			_add_copy("[AUTOMATED] Welcome to the field systems prototype.\n\nNo one has approved your hazard allowance yet.")
		"Personnel":
			_add_copy("Clearance: %s\nFunds: $%s\nRecorded career events: %s" % [
				GameState.employee.clearance,
				GameState.employee.money,
				GameState.history.size()
			])

func _deploy_test_story() -> void:
	GameState.record_event("story_deployed", {"story_id": "GS-TEST-001"})
	get_tree().change_scene_to_file("res://gameplay/top_down/test_story.tscn")
