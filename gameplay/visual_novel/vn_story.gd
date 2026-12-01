extends Control

const Runtime = preload("res://gameplay/visual_novel/vn_runtime.gd")
const TERMINAL := "res://scenes/boot/boot.tscn"
const BACKGROUNDS := {
	"office": preload("res://gameplay/visual_novel/art/office.svg"),
	"switchboard": preload("res://gameplay/visual_novel/art/switchboard.svg"),
	"blackout": preload("res://gameplay/visual_novel/art/blackout.svg")
}
const PORTRAITS := {
	"coworker": preload("res://gameplay/visual_novel/art/coworker.svg"),
	"caller": preload("res://gameplay/visual_novel/art/caller.svg")
}

@export_file("*.json") var story_file: String = "res://gameplay/visual_novel/stories/unanswered_call.json"
@export_file("*.tscn") var return_scene: String = TERMINAL

var _runtime = Runtime.new()
var _title: Label
var _background: TextureRect
var _portrait: TextureRect
var _speaker: Label
var _dialogue: Label
var _actions: VBoxContainer
var _scroll: ScrollContainer
var _exit: Button
var _leaving := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ui()
	var parser := JSON.new()
	var file := FileAccess.open(story_file, FileAccess.READ)
	if file == null or parser.parse(file.get_as_text()) != OK:
		_show_error("Unable to read Story data.")
		return
	if not parser.data is Dictionary or not _runtime.start(parser.data, GameState):
		_show_error("Invalid Story definition or shared state.")
		return
	_title.text = "%s // %s" % [_runtime.story_id(), _runtime.story_title()]
	_render()


func _build_ui() -> void:
	var base := ColorRect.new()
	base.color = Color("0c1016")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	_title = _label("FIELD DEPLOYMENT // VISUAL NOVEL", 22)
	column.add_child(_title)
	_exit = _button("RETURN / ABORT")
	_exit.pressed.connect(_return_to_terminal)
	column.add_child(_exit)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	_scroll.add_child(content)

	_background = TextureRect.new()
	_background.custom_minimum_size = Vector2(0, 210)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.clip_contents = true
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_background)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.add_child(_portrait)
	_portrait.anchor_left = 0.62
	_portrait.anchor_right = 0.92
	_portrait.anchor_bottom = 1.0

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("171e28")
	style.border_color = Color("768897")
	style.set_border_width_all(3)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	content.add_child(panel)
	var text_column := VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 8)
	panel.add_child(text_column)
	_speaker = _label("", 22)
	_speaker.add_theme_color_override("font_color", Color("b6cdd0"))
	text_column.add_child(_speaker)
	_dialogue = _label("", 26)
	text_column.add_child(_dialogue)

	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	content.add_child(_actions)


func _label(copy: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(copy: String) -> Button:
	var button := Button.new()
	button.text = copy
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 22)
	return button


func _clear_actions() -> void:
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()


func _render() -> void:
	_clear_actions()
	var node: Dictionary = _runtime.current_node()
	_background.texture = BACKGROUNDS.get(str(node.get("background", "")))
	_portrait.texture = PORTRAITS.get(str(node.get("portrait", "")))
	_portrait.visible = _portrait.texture != null
	_speaker.text = str(node.get("speaker", ""))
	_speaker.visible = not _speaker.text.is_empty()
	_dialogue.text = str(node["text"])
	_exit.text = "RETURN / ABORT"
	if node.has("choices"):
		var choices: Array[Dictionary] = _runtime.available_choices()
		for index in range(choices.size()):
			var button := _button(str(choices[index]["label"]))
			button.pressed.connect(_choose.bind(index))
			_actions.add_child(button)
	else:
		var button := _button("FILE REPORT" if node.has("outcome") else "CONTINUE  >")
		button.pressed.connect(_advance)
		_actions.add_child(button)
	_scroll.set_deferred("scroll_vertical", 0)


func _choose(index: int) -> void:
	if not _leaving and _runtime.choose(index):
		_render()


func _advance() -> void:
	if _leaving or not _runtime.advance():
		return
	if _runtime.is_finished():
		_show_report()
	else:
		_render()


func _show_report() -> void:
	_clear_actions()
	var outcome: Dictionary = _runtime.current_node()["outcome"]
	_speaker.visible = true
	_speaker.text = "REPORT FILED // " + str(outcome["id"]).to_upper()
	_dialogue.text = "Outcome recorded in employee history."
	if not outcome.get("discoveries", []).is_empty():
		_dialogue.text += "\nField rule available in Archive."
	if not outcome.get("items", []).is_empty():
		_dialogue.text += "\nEvidence available in Inventory."
	_exit.text = "RETURN TO EMPLOYEE TERMINAL"
	var button := _button("RETURN TO EMPLOYEE TERMINAL")
	button.pressed.connect(_return_to_terminal)
	_actions.add_child(button)
	_scroll.set_deferred("scroll_vertical", 0)


func _show_error(message: String) -> void:
	_clear_actions()
	_speaker.visible = true
	_speaker.text = "STORY ERROR"
	_dialogue.text = message
	_exit.text = "RETURN TO EMPLOYEE TERMINAL"


func _return_to_terminal() -> void:
	if _leaving:
		return
	_leaving = true
	_runtime.abandon()
	var error := get_tree().change_scene_to_file(return_scene)
	if error != OK:
		_leaving = false
		_show_error("Unable to load return scene. Try again.")
