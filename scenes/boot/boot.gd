extends Control
## Keep the existing boot/return scene stable. Scaling is terminal-local.

const TERMINAL := preload("res://ui/employee_terminal/employee_terminal.tscn")

var _window: Window
var _previous_mode: Window.ContentScaleMode
var _previous_aspect: Window.ContentScaleAspect
var _previous_size: Vector2i
var _previous_factor: float
var _applying_scale := false

func _ready() -> void:
	_window = get_tree().root
	_previous_mode = _window.content_scale_mode
	_previous_aspect = _window.content_scale_aspect
	_previous_size = _window.content_scale_size
	_previous_factor = _window.content_scale_factor
	_apply_terminal_scale()
	_window.size_changed.connect(_apply_terminal_scale)
	var terminal := TERMINAL.instantiate() as Control
	add_child(terminal)
	terminal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _apply_terminal_scale() -> void:
	if _applying_scale:
		return
	_applying_scale = true
	# The foundation project is a fixed 1280x720 canvas. Give the terminal
	# its own responsive logical canvas, without changing gameplay scaling.
	if OS.has_feature("mobile"):
		var target := Vector2i(360, 640) if _window.size.x < _window.size.y else Vector2i(640, 360)
		if _window.content_scale_size != target:
			_window.content_scale_size = target
		_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		_window.content_scale_factor = 1.0
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	else:
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		_window.content_scale_factor = 1.0
	_applying_scale = false


func _exit_tree() -> void:
	if not is_instance_valid(_window):
		return
	if _window.size_changed.is_connected(_apply_terminal_scale):
		_window.size_changed.disconnect(_apply_terminal_scale)
	# Story scenes retain the foundation's original rendering contract.
	_window.content_scale_mode = _previous_mode
	_window.content_scale_aspect = _previous_aspect
	_window.content_scale_size = _previous_size
	_window.content_scale_factor = _previous_factor
