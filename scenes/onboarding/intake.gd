extends Control

const Flow = preload("res://scenes/onboarding/intake.flow.gd")
const Data = preload("res://content/onboarding/intake_dialogue.gd")
const AUDIO = preload("res://systems/audio/cue_player.tscn")
const BOOT := "res://scenes/boot/boot.tscn"
const PORTRAITS = {
	"Nessa": preload("res://assets/pixel/portraits/nessa.svg"),
	"Anik": preload("res://assets/pixel/portraits/anik.svg"),
	"Ivo": preload("res://assets/pixel/portraits/ivo.svg"),
	"Tamsin": preload("res://assets/pixel/portraits/tamsin.svg"),
	"Leda": preload("res://assets/pixel/portraits/leda.svg")
}
const DESK = preload("res://assets/pixel/environment/office_desk.svg")
const FORM = preload("res://assets/pixel/environment/office_form.svg")
const MUG = preload("res://assets/pixel/environment/office_mug.svg")
const CLOCKS = preload("res://content/onboarding/training_clocks.svg")

var flow: Flow
var _audio
var _speaker: Label
var _copy: Label
var _status: Label
var _caption: Label
var _portrait: TextureRect
var _illustration: TextureRect
var _actions: VBoxContainer
var _scroll: ScrollContainer
var _leave: Button
var _busy := false
var _focus_serial := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ui()
	flow = Flow.new(get_node("/root/GameState"))
	flow.enter()
	_audio = AUDIO.instantiate()
	add_child(_audio)
	_audio.transition_to("office_ambience")
	_render()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("252934")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var title := _label("LOCAL CONTRACTOR // INTAKE & ORIENTATION", 24)
	column.add_child(title)
	_leave = _button("Leave for now")
	_leave.pressed.connect(_on_leave)
	column.add_child(_leave)
	var mute := CheckButton.new()
	mute.text = "Mute office audio"
	mute.custom_minimum_size.y = 44
	mute.toggled.connect(_mute)
	column.add_child(mute)
	_caption = _label("[A low ventilation hum in the quiet office.]", 18)
	column.add_child(_caption)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	_scroll.add_child(body)
	var art := HBoxContainer.new()
	art.alignment = BoxContainer.ALIGNMENT_CENTER
	art.add_theme_constant_override("separation", 10)
	body.add_child(art)
	for texture in [DESK, FORM, MUG]:
		var prop := _texture(Vector2(64, 64))
		prop.texture = texture
		art.add_child(prop)
	_portrait = _texture(Vector2(192, 192))
	art.add_child(_portrait)
	_illustration = _texture(Vector2(0, 128))
	_illustration.texture = CLOCKS
	body.add_child(_illustration)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("343946")
	style.border_color = Color("b9956d")
	style.set_border_width_all(2)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	body.add_child(panel)
	var text_column := VBoxContainer.new()
	panel.add_child(text_column)
	_speaker = _label("", 22)
	_speaker.add_theme_color_override("font_color", Color("eee2c7"))
	text_column.add_child(_speaker)
	_copy = _label("", 25)
	text_column.add_child(_copy)
	_status = _label("", 20)
	body.add_child(_status)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	body.add_child(_actions)


func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 22)
	return button


func _texture(minimum: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = minimum
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _mute(muted: bool) -> void:
	if is_instance_valid(_audio):
		_audio.set_muted(muted)


func _render() -> void:
	_focus_serial += 1
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	var node := flow.current_node()
	var speaker := str(node.get("speaker", ""))
	_portrait.texture = PORTRAITS.get(speaker)
	_portrait.visible = _portrait.texture != null and not flow.return_requested
	_illustration.visible = flow.node_id in ["as.observation", "as.obs.menu"] and not flow.return_requested
	_speaker.text = speaker if not speaker.is_empty() else ("Your response" if node.has("choices") else "Intake")
	_copy.text = str(node.get("text", ""))
	_status.text = flow.last_error if not flow.last_error.is_empty() else flow.notice
	_status.visible = not _status.text.is_empty()
	_leave.text = "Return to terminal" if flow.return_requested or node.is_empty() else "Leave for now"
	if flow.return_requested:
		_speaker.text = "Checkpoint status"
		_copy.text = flow.notice if not flow.notice.is_empty() else "Return to the employee terminal."
		_add_action("Return to employee terminal", _on_leave)
	elif node.is_empty():
		_copy.text = "No intake dialogue is available at this checkpoint."
		_add_action("Return to employee terminal", _on_leave)
	elif node.has("choices"):
		# Keep the exercise instructions visible at choice time; no memory/visual test.
		var prompt_id: String = str({"as.obs.menu": "as.observation", "as.proc.menu": "as.procedure", "as.with.menu": "as.withdrawal"}.get(flow.node_id, ""))
		if not prompt_id.is_empty():
			_copy.text = str(Data.NODES[prompt_id]["text"]) + "\n\n" + _copy.text
		for choice in flow.choices():
			_add_action(str(choice["label"]), _on_choice.bind(str(choice["id"])))
	else:
		_add_action("Retry saving intake" if flow.node_id == "as.done" and not flow.last_error.is_empty() else "Continue", _on_advance)
	if _actions.get_child_count() > 0:
		call_deferred("_focus_current", _focus_serial)
	_scroll.set_deferred("scroll_vertical", 0)


func _focus_current(serial: int) -> void:
	if is_inside_tree() and serial == _focus_serial and _actions.get_child_count() > 0:
		_actions.get_child(0).grab_focus()

func _add_action(label: String, callback: Callable) -> void:
	var button := _button(label)
	button.pressed.connect(callback)
	_actions.add_child(button)


func _on_choice(id: String) -> void:
	if _busy:
		return
	flow.choose(id)
	_after_action()


func _on_advance() -> void:
	if _busy:
		return
	flow.advance()
	_after_action()


func _after_action() -> void:
	if flow.confirmed:
		_audio.play_cue("ui_confirm")
	_render()
	if flow.return_requested:
		_return_to_terminal()


func _on_leave() -> void:
	if _busy:
		return
	if not flow.return_requested:
		flow.leave()
		_after_action()
		return
	if flow.return_requested and not _busy:
		_return_to_terminal()


func _return_to_terminal() -> void:
	_busy = true
	_audio.stop_all()
	var result := get_tree().change_scene_to_file(BOOT)
	if result != OK:
		_busy = false
		_status.text = "Checkpoint retained. Terminal could not be loaded; try returning again."
		_status.visible = true
