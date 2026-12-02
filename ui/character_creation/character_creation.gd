extends Control
## The opening identity belongs to the fictional character, not the account holder.
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Style = preload("res://ui/employee_terminal/terminal_style.gd")
const AUDIO = preload("res://systems/audio/cue_player.tscn")
const SHEETS = [
	preload("res://assets/pixel/characters/player-01.svg"),
	preload("res://assets/pixel/characters/player-02.svg"),
	preload("res://assets/pixel/characters/player-03.svg")
]
var _service: Onboarding
var _alias: LineEdit
var _pronouns: OptionButton
var _presets: Array[Button] = []
var _preview: TextureRect
var _selected := 0
var _summary: Label
var _feedback: Label
var _confirm: Button
var _defer: Button
var _continue: Button
var _music: CheckButton
var _audio: Node
var _busy := false
var _window: Window
var _scale: Array
var _scaling := false

func _ready() -> void:
	_service = Onboarding.new(get_node("/root/GameState") as State)
	_window = get_tree().root
	_scale = [_window.content_scale_mode, _window.content_scale_aspect, _window.content_scale_size, _window.content_scale_factor]
	_apply_scale()
	_window.size_changed.connect(_apply_scale)
	theme = Style.make_theme()
	_audio = AUDIO.instantiate()
	add_child(_audio)
	_build()
	_select(0)
	_refresh()

func _apply_scale() -> void:
	if _scaling:
		return
	_scaling = true
	if OS.has_feature("mobile"):
		_window.content_scale_size = Vector2i(360, 640) if _window.size.x < _window.size.y else Vector2i(640, 360)
		_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		_window.content_scale_factor = 1.0
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	else:
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		_window.content_scale_factor = 1.0
	_scaling = false

func _exit_tree() -> void:
	if not is_instance_valid(_window):
		return
	if _window.size_changed.is_connected(_apply_scale):
		_window.size_changed.disconnect(_apply_scale)
	_window.content_scale_mode = _scale[0]
	_window.content_scale_aspect = _scale[1]
	_window.content_scale_size = _scale[2]
	_window.content_scale_factor = _scale[3]

func _build() -> void:
	var background := ColorRect.new()
	background.color = Style.BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, Style.PAD)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.add_child(scroll)
	var page := Style.stack()
	scroll.add_child(page)
	var hero := Style.card(page)
	hero.add_child(Style.label("GH0ST ST0RIES", 30, Style.ACCENT))
	hero.add_child(Style.label("01 / AN ORDINARY EVENING", 13, Style.MUTED))
	hero.add_child(Style.label("The rain has not let up. Somewhere, a bus is running late.", 19))
	hero.add_child(Style.label("Before the journey, choose who you will be. Use a fictional name; no real personal details are needed.", 16))
	var identity := Style.card(page)
	identity.add_child(Style.label("Your character", 22))
	identity.add_child(Style.label("Fictional name / 1–40 characters", 14, Style.MUTED))
	_alias = LineEdit.new()
	_alias.name = "FictionalName"
	_alias.placeholder_text = "Character alias"
	_alias.max_length = 40
	_alias.custom_minimum_size.y = 52
	_alias.text_changed.connect(func(_value: String) -> void: _refresh())
	identity.add_child(_alias)
	identity.add_child(Style.label("Pronouns / optional", 14, Style.MUTED))
	_pronouns = OptionButton.new()
	_pronouns.name = "Pronouns"
	_pronouns.custom_minimum_size.y = 52
	for pronoun in ["Unspecified", "she/her", "he/him", "they/them"]:
		_pronouns.add_item(pronoun)
	_pronouns.select(0)
	_pronouns.item_selected.connect(func(_index: int) -> void: _refresh())
	identity.add_child(_pronouns)
	var look := Style.card(page)
	look.add_child(Style.label("Appearance", 22))
	look.add_child(Style.label("Choose any preset. Appearance is independent of pronouns.", 14, Style.MUTED))
	var row := HBoxContainer.new()
	look.add_child(row)
	for i in range(SHEETS.size()):
		var option := Style.action("0%d" % (i + 1), _select.bind(i))
		option.name = "Preset%d" % (i + 1)
		option.toggle_mode = true
		option.icon = _frame(i)
		option.expand_icon = true
		option.custom_minimum_size.y = 80
		row.add_child(option)
		_presets.append(option)
	_preview = TextureRect.new()
	_preview.name = "PlayerPreview"
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(64, 96)
	look.add_child(_preview)
	for button in _presets:
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var confirmation := Style.card(page)
	confirmation.add_child(Style.label("Review and begin", 22))
	_summary = Style.label("")
	confirmation.add_child(_summary)
	_feedback = Style.label("", 14, Style.WARNING)
	confirmation.add_child(_feedback)
	_confirm = Style.action("Save and begin", _save)
	_confirm.name = "SaveIdentity"
	confirmation.add_child(_confirm)
	_defer = Style.action("Begin later / terminal", _defer_identity)
	_defer.name = "DeferIdentity"
	confirmation.add_child(_defer)
	_continue = Style.action("Continue saved journey", _continue_saved)
	_continue.name = "ContinueSaved"
	confirmation.add_child(_continue)
	var sound := Style.card(page)
	sound.add_child(Style.label("Audio / optional", 18))
	_music = CheckButton.new()
	_music.text = "Play opening theme"
	_music.custom_minimum_size.y = 52
	_music.toggled.connect(_toggle_music)
	sound.add_child(_music)
	sound.add_child(Style.label("Music volume", 14, Style.MUTED))
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = 0.55
	volume.custom_minimum_size.y = 52
	volume.value_changed.connect(func(value: float) -> void: _audio.call("set_group_volume", "music", value))
	sound.add_child(volume)

func _frame(index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = SHEETS[index]
	texture.region = Rect2(16, 0, 16, 24)
	return texture

func _select(index: int) -> void:
	if index < 0 or index >= SHEETS.size():
		return
	_selected = index
	for i in range(_presets.size()):
		_presets[i].set_pressed_no_signal(i == index)
	_preview.texture = _frame(index)
	_refresh()

func _pronoun_id() -> String:
	return "unspecified" if _pronouns.selected == 0 else _pronouns.get_item_text(_pronouns.selected)

func _refresh() -> void:
	if _summary == null:
		return
	var status := _service.get_status()
	var editable: bool = status.ok and not status.legacy and not status.deferred and status.phase == "identity"
	var name_text := _alias.text.strip_edges()
	_summary.text = "%s\nPronouns: %s\nAppearance: %s" % [name_text if not name_text.is_empty() else "No name entered", _pronoun_id(), Onboarding.APPEARANCE_IDS[_selected]]
	_confirm.disabled = _busy or not editable
	_defer.disabled = _busy or not editable
	_alias.editable = editable and not _busy
	_pronouns.disabled = not editable or _busy
	for button in _presets:
		button.disabled = not editable or _busy
	_continue.visible = not editable
	_continue.disabled = _busy
	if not editable:
		_feedback.text = "Identity is not editable at this checkpoint. Continue to the saved destination."

func _save() -> void:
	if _busy:
		return
	var status := _service.get_status()
	if not status.ok or status.legacy or status.deferred or status.phase != "identity":
		_refresh()
		return
	_busy = true
	var result := _service.save_identity(_alias.text, _pronoun_id(), Onboarding.APPEARANCE_IDS[_selected])
	_busy = false
	if not result.ok:
		_feedback.text = "Enter a fictional name of 1–40 characters, without control characters." if result.error == "invalid_identity" else "Identity not saved (%s). Retry; your progress has not changed." % result.error
		_refresh()
		return
	_refresh()
	_open(_service.next_scene_path())

func _defer_identity() -> void:
	if _busy:
		return
	var status := _service.get_status()
	if not status.ok or status.legacy or status.deferred or status.phase != "identity":
		_refresh()
		return
	_busy = true
	var result := _service.defer()
	_busy = false
	if not result.ok:
		_feedback.text = "Could not save deferral (%s). Try again." % result.error
		return
	_refresh()
	_open(_service.next_scene_path())

func _continue_saved() -> void:
	if not _busy:
		_open(_service.next_scene_path())

func _toggle_music(enabled: bool) -> void:
	if enabled:
		if not bool(_audio.call("play_cue", "opening_theme")):
			_music.set_pressed_no_signal(false)
			_feedback.text = "Optional music unavailable. You can continue without sound."
	else:
		_audio.call("stop_group", "music")

func _open(path: String) -> void:
	if _busy or not is_inside_tree():
		return
	if not ResourceLoader.exists(path, "PackedScene"):
		_feedback.text = "Destination unavailable. Saved progress is retained; use Continue saved journey to retry."
		_continue.show()
		return
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null or not packed.can_instantiate():
		_feedback.text = "Destination could not load. Retry without changing your saved identity."
		_continue.show()
		return
	_busy = true
	_audio.call("stop_all")
	var error := get_tree().change_scene_to_packed(packed)
	if error != OK:
		_busy = false
		_refresh()
		_feedback.text = "Unable to open destination. Retry."
		_continue.show()
