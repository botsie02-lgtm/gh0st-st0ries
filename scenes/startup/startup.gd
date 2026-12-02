extends Control
## Initial launch only. Ordinary scene returns still go directly to boot.
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Style = preload("res://ui/employee_terminal/terminal_style.gd")
var _busy := false
var _message: Label

func _ready() -> void:
	theme = Style.make_theme()
	var background := ColorRect.new()
	background.color = Style.BACKGROUND
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var panel := Style.stack()
	scroll.add_child(panel)
	panel.add_child(Style.label("GH0ST ST0RIES", 30, Style.ACCENT))
	_message = Style.label("Checking local records...", 16)
	panel.add_child(_message)
	panel.add_child(Style.action("Retry startup", _route))
	panel.add_child(Style.action("Open employee terminal", _open_terminal))
	_route.call_deferred()

func _route() -> void:
	if _busy or not is_inside_tree():
		return
	var state := get_node("/root/GameState") as State
	var onboarding := Onboarding.new(state)
	_open(onboarding.next_scene_path())

func _open_terminal() -> void:
	_open(Onboarding.TERMINAL_PATH)

func _open(path: String) -> void:
	if _busy or not is_inside_tree():
		return
	if not ResourceLoader.exists(path, "PackedScene"):
		_message.text = "Opening scene unavailable. Retry or open the terminal. No progress changed."
		return
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null or not packed.can_instantiate():
		_message.text = "Opening scene could not load. Your records have not been changed."
		return
	_busy = true
	var error := get_tree().change_scene_to_packed(packed)
	if error != OK:
		_busy = false
		_message.text = "Unable to open scene. Retry or open the terminal."
