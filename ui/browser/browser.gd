extends Control
## Local-only browser shell. No network or external URL APIs.
const State = preload("res://core/game_state.gd")
const Browser = preload("res://systems/browser/browser_controller.gd")
const Style = preload("res://ui/employee_terminal/terminal_style.gd")
const RETURN_SCENE := "res://scenes/boot/boot.tscn"

var state: State
var controller: Browser
var _address: LineEdit
var _balance: Label
var _back: Button
var _scroll: ScrollContainer
var _page: VBoxContainer
var _feedback: Label
var _history_open := false
var _intent: Dictionary = {}
var _busy := false
var _message := ""
var _message_error := false
var _window: Window
var _scale_mode: Window.ContentScaleMode
var _scale_aspect: Window.ContentScaleAspect
var _scale_size: Vector2i
var _scale_factor: float
var _scaling := false

func _ready() -> void:
	if state == null:
		state = get_node_or_null("/root/GameState") as State
	controller = Browser.new(state)
	_window = get_tree().root
	_scale_mode = _window.content_scale_mode
	_scale_aspect = _window.content_scale_aspect
	_scale_size = _window.content_scale_size
	_scale_factor = _window.content_scale_factor
	_apply_scale()
	_window.size_changed.connect(_apply_scale)
	theme = Style.make_theme()
	_build()
	state.state_changed.connect(_on_state_changed)
	_show(controller.home())

func _apply_scale() -> void:
	if _scaling:
		return
	_scaling = true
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
	_scaling = false

func _exit_tree() -> void:
	if not is_instance_valid(_window):
		return
	if _window.size_changed.is_connected(_apply_scale):
		_window.size_changed.disconnect(_apply_scale)
	_window.content_scale_mode = _scale_mode
	_window.content_scale_aspect = _scale_aspect
	_window.content_scale_size = _scale_size
	_window.content_scale_factor = _scale_factor

func _build() -> void:
	var background := ColorRect.new()
	background.color = Style.BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	var root := VBoxContainer.new()
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	header.add_child(Style.label("LOCAL NETWORK", 14, Style.ACCENT))
	var close := Style.action("Terminal", _return)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(close)
	var controls := HBoxContainer.new()
	root.add_child(controls)
	_back = Style.action("Back", _go_back)
	controls.add_child(_back)
	controls.add_child(Style.action("Home", _go_home))
	controls.add_child(Style.action("History", _toggle_history))
	var address_row := HBoxContainer.new()
	root.add_child(address_row)
	_address = LineEdit.new()
	_address.placeholder_text = "Enter internal address"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.custom_minimum_size.y = 52
	_address.max_length = 240
	_address.text_submitted.connect(_navigate)
	address_row.add_child(_address)
	var go := Style.action("Go", func() -> void: _navigate(_address.text))
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	address_row.add_child(go)
	_balance = Style.label("", 16, Style.ACCENT)
	root.add_child(_balance)
	_feedback = Style.label("", 14, Style.WARNING)
	_feedback.hide()
	root.add_child(_feedback)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_scroll)
	_page = Style.stack()
	_scroll.add_child(_page)

func _navigate(address: String) -> void:
	_intent = {}
	_history_open = false
	_message = ""
	_show(controller.navigate(address))

func _go_home() -> void:
	_navigate(Browser.HOME)

func _go_back() -> void:
	_intent = {}
	_history_open = false
	_message = ""
	_show(controller.back())

func _toggle_history() -> void:
	_intent = {}
	_history_open = not _history_open
	_message = ""
	_show(controller.refresh())

func _on_state_changed() -> void:
	# Avoid refreshing from inside the synchronous commit signal.
	_refresh.call_deferred()

func _refresh() -> void:
	if is_inside_tree() and not _busy:
		_show(controller.refresh(), false)

func _clear_page() -> void:
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()

func _show(view: Dictionary, reset_address: bool = true) -> void:
	_clear_page()
	_back.disabled = not controller.can_go_back()
	if reset_address:
		_address.text = controller.current_address()
		_scroll.scroll_vertical = 0
	_balance.text = "EMPLOYEE BALANCE  •  $%d game dollars" % controller.balance()
	if view.status != "ok":
		_message = ""
	_feedback.text = _message
	_feedback.visible = not _message.is_empty()
	_feedback.add_theme_color_override("font_color", Style.WARNING if _message_error else Style.ACCENT)
	if _history_open:
		var history_card := Style.card(_page)
		history_card.add_child(Style.label("Browsing history", 24))
		history_card.add_child(Style.label("This browser session • available pages only", 14, Style.MUTED))
		var entries := controller.history()
		entries.reverse()
		if entries.is_empty():
			history_card.add_child(Style.label("No available visits."))
		for address in entries:
			history_card.add_child(Style.action(address, _navigate.bind(address)))
		return
	var header := Style.card(_page)
	header.add_child(Style.label(view.subtitle, 12, Style.MUTED))
	header.add_child(Style.label(view.title, 24, Style.INK if view.status == "ok" else Style.WARNING))
	header.add_child(Style.label(view.body))
	if view.status != "ok":
		_intent = {}
		header.add_child(Style.action("Return to directory", _go_home))
		return
	if not _intent.is_empty() and _intent.get("vendor") != view.vendor:
		_intent = {}
	if not _intent.is_empty():
		var confirmation := Style.card(_page)
		confirmation.add_child(Style.label("Confirm purchase", 19, Style.ACCENT))
		for item in view.items:
			if item.id == _intent.item_id:
				confirmation.add_child(Style.label("%s — $%d game dollars" % [item.name, item.price]))
		confirmation.add_child(Style.action("Confirm / retry", _submit, not _busy))
		confirmation.add_child(Style.action("Cancel", _cancel, not _busy))
	for item in view.items:
		var product := Style.card(_page)
		product.add_child(Style.label(str(item.category).to_upper() + (" • UNIQUE" if item.unique else ""), 12, Style.MUTED))
		product.add_child(Style.label(item.name, 19))
		product.add_child(Style.label(view.product_copy.get(item.id, "")))
		product.add_child(Style.label("$%d game dollars" % item.price, 19, Style.ACCENT))
		product.add_child(Style.action("Purchase", _begin.bind(item.id), _intent.is_empty() and not _busy))
	for link in view.links:
		_page.add_child(Style.action(link.label, _navigate.bind(link.address)))

func _begin(item_id: String) -> void:
	if _busy or not _intent.is_empty():
		return
	var result := controller.begin_purchase(item_id)
	if result.ok:
		_intent = result
		_message = ""
	else:
		_message = _error_copy(result.error)
		_message_error = true
	_show(controller.refresh())

func _cancel() -> void:
	if _busy:
		return
	_intent = {}
	_message = ""
	_show(controller.refresh())

func _submit() -> void:
	if _busy or _intent.is_empty():
		return
	_busy = true
	var result := controller.purchase(_intent.item_id, _intent.request_id)
	_busy = false
	if result.ok:
		_message = "%s • $%d • Receipt %s" % [
			"Receipt already recorded" if result.replayed else "Purchase recorded",
			result.price, result.request_id]
		_message_error = false
		_intent = {}
	else:
		_message = _error_copy(result.error)
		_message_error = true
		if result.error not in ["save_failed", "stale_revision"]:
			_intent = {}
	_show(controller.refresh())

func _error_copy(code: String) -> String:
	match code:
		"insufficient_funds": return "Not enough game dollars."
		"already_owned": return "Already owned."
		"access_denied": return "Request could not be verified."
		"save_failed": return "Could not save purchase. No charge recorded. Retry the same request."
		"stale_revision": return "Employee record changed. Retry to recheck."
		_: return "Purchase unavailable. No new receipt confirmed."

func _return() -> void:
	if _busy:
		return
	if get_tree().change_scene_to_file(RETURN_SCENE) != OK:
		_message = "Unable to return to terminal."
		_message_error = true
		_show(controller.refresh())
