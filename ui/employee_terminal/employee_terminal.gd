extends Control
## Read-only projection of GameState; deployment is the only terminal action.

const Style := preload("res://ui/employee_terminal/terminal_style.gd")
const TABS := ["Dashboard", "Assignments", "Inventory", "Archive", "Messages", "Personnel"]
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VISUAL_NOVEL := "res://gameplay/visual_novel/vn_story.tscn"
const DESKTOP_WIDTH := 780.0

const NOTICES := [
	["OPS / 001", "Operations", "Field access approved", "Training deployments are available through Assignments. Return to this terminal to review recovered material."],
	["PAY / 004", "Payroll", "Hazard allowance pending", "No hazard allowance has been approved. Retain all field receipts until further notice."],
	["ARC / 009", "Records", "Duplicate correspondence", "If you receive a message bearing your own employee ID as the sender, do not acknowledge receipt. Forward a written report to your supervisor."]
]

var _active_tab := "Dashboard"
var _nav_buttons: Dictionary = {}
var _nav: GridContainer
var _layout: BoxContainer
var _scroll: ScrollContainer
var _page: VBoxContainer
var _dashboard_grid: GridContainer
var _summary: Label
var _feedback: Label
var _selected_item := -1
var _history_size := -1
var _refresh_pending := false
var _deploying := false

func _ready() -> void:
	theme = Style.make_theme()
	_build_shell()
	resized.connect(_reflow)
	GameState.state_changed.connect(_schedule_refresh)
	_refresh()
	_reflow()


func _process(_delta: float) -> void:
	# Foundation record_event() appends history without emitting state_changed.
	# Catch history-only changes without changing the shared state contract.
	if GameState.history.size() != _history_size:
		_schedule_refresh()


func _build_shell() -> void:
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
	var root := Style.stack()
	margin.add_child(root)
	var header := Style.card(root)
	header.add_child(Style.label("GH0ST / EMPLOYEE TERMINAL", 18, Style.ACCENT))
	_summary = Style.label("", 14, Style.MUTED)
	header.add_child(_summary)

	_layout = BoxContainer.new()
	_layout.vertical = true
	_layout.add_theme_constant_override("separation", Style.GAP)
	_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_layout)

	_nav = GridContainer.new()
	_nav.name = "Navigation"
	_nav.columns = 2
	_layout.add_child(_nav)
	for tab: String in TABS:
		var button := Style.action(tab, _show_tab.bind(tab))
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 14)
		_nav.add_child(button)
		_nav_buttons[tab] = button

	_scroll = ScrollContainer.new()
	_scroll.name = "ContentScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_layout.add_child(_scroll)
	_page = Style.stack()
	_page.name = "Page"
	_scroll.add_child(_page)

	_feedback = Style.label("", 14, Style.WARNING)
	_feedback.hide()
	root.add_child(_feedback)
	root.add_child(Style.label("INTERNAL USE ONLY  /  LOCAL PROTOTYPE", 12, Style.MUTED))


func _reflow() -> void:
	var wide := size.x >= DESKTOP_WIDTH
	_layout.vertical = not wide
	_nav.columns = 1 if wide else (3 if size.x >= 480.0 else 2)
	_nav.custom_minimum_size.x = 176.0 if wide else 0.0
	_nav.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	_nav.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if wide else Control.SIZE_FILL
	if is_instance_valid(_dashboard_grid):
		_dashboard_grid.columns = 2 if size.x >= 1000.0 else 1


func _show_tab(tab: String) -> void:
	if not TABS.has(tab):
		return
	_active_tab = tab
	_feedback.hide()
	_render_page(false)
	_update_navigation()


func _update_navigation() -> void:
	for tab in _nav_buttons:
		var button: Button = _nav_buttons[tab]
		button.set_pressed_no_signal(tab == _active_tab)


func _schedule_refresh() -> void:
	if _refresh_pending or not is_inside_tree():
		return
	_refresh_pending = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_pending = false
	if not is_inside_tree() or _deploying:
		return
	_history_size = GameState.history.size()
	var employee: Dictionary = GameState.employee
	_summary.text = "%s  /  %s  /  %s" % [
		employee.get("id", "Unknown"),
		employee.get("status", "Unknown"),
		employee.get("employer", "Unassigned")
	]
	_render_page(true)
	_update_navigation()


func _render_page(keep_scroll: bool) -> void:
	var old_scroll := _scroll.scroll_vertical if keep_scroll else 0
	var restore_focus := get_viewport().gui_get_focus_owner()
	var page_had_focus := is_instance_valid(restore_focus) and _page.is_ancestor_of(restore_focus)
	var focus_name := str(restore_focus.name) if page_had_focus else ""
	_dashboard_grid = null
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	_page.add_child(Style.label("WORKSPACE / %02d" % (TABS.find(_active_tab) + 1), 12, Style.MUTED))
	_page.add_child(Style.label(_active_tab, 26))
	match _active_tab:
		"Dashboard": _dashboard()
		"Assignments": _assignments()
		"Inventory": _inventory()
		"Archive": _archive()
		"Messages": _messages()
		"Personnel": _personnel()
	if page_had_focus:
		var replacement: Button = null
		if keep_scroll and not focus_name.is_empty():
			replacement = _page.find_child(focus_name, true, false) as Button
		if is_instance_valid(replacement) and not replacement.disabled:
			replacement.grab_focus()
		else:
			var active: Button = _nav_buttons[_active_tab]
			active.grab_focus()
	_scroll.set_deferred("scroll_vertical", old_scroll)


func _card(parent: Container, classification: String, title: String, description: String = "") -> VBoxContainer:
	var content := Style.card(parent)
	content.add_child(Style.label(classification, 12, Style.ACCENT))
	content.add_child(Style.label(title, 19))
	if not description.is_empty():
		content.add_child(Style.label(description))
	return content


func _field(parent: Container, key: String, value: Variant) -> void:
	var field := Style.stack()
	field.add_theme_constant_override("separation", 4)
	parent.add_child(field)
	field.add_child(Style.label(key.to_upper(), 12, Style.MUTED))
	field.add_child(Style.label(_display(value)))


func _display(value: Variant) -> String:
	if value is Dictionary or value is Array:
		return JSON.stringify(value)
	if value == null:
		return "Not recorded"
	return str(value)


func _employee_fields(parent: Container) -> void:
	var employee: Dictionary = GameState.employee
	_field(parent, "Employee name", employee.get("name", "Unknown"))
	_field(parent, "Employee ID", employee.get("id", "Unknown"))
	_field(parent, "Employer", employee.get("employer", "Unassigned"))
	_field(parent, "Status", employee.get("status", "Unknown"))
	_field(parent, "Clearance", employee.get("clearance", "Not recorded"))


func _dashboard() -> void:
	_dashboard_grid = GridContainer.new()
	_dashboard_grid.columns = 2 if size.x >= 1000.0 else 1
	_dashboard_grid.add_theme_constant_override("h_separation", Style.GAP)
	_dashboard_grid.add_theme_constant_override("v_separation", Style.GAP)
	_page.add_child(_dashboard_grid)
	var profile := _card(_dashboard_grid, "PERSONNEL / CURRENT SESSION", "Employee record")
	_employee_fields(profile)
	var overview := _card(_dashboard_grid, "OPERATIONS / SUMMARY", "Field activity")
	_field(overview, "Registered items", GameState.inventory.size())
	var count := 0
	for story_id in GameState.discoveries:
		var rules: Dictionary = GameState.discoveries[story_id]
		count += rules.size()
	_field(overview, "Archived rules", count)
	_field(overview, "Career events", GameState.history.size())
	overview.add_child(Style.action("Open assignments", _show_tab.bind("Assignments")))
	var bulletin := _card(_page, "NOTICE / OPS 001", "Operational bulletin", NOTICES[0][3])
	bulletin.add_child(Style.action("Read messages", _show_tab.bind("Messages")))


func _assignments() -> void:
	_page.add_child(Style.label("Available deployments. All risk classifications are provisional.", 16, Style.MUTED))
	_assignment("GS-TEST-001 / TOP-DOWN", "Unregistered storage anomaly",
		"Training / risk unverified. Speak to the clerk, read the memo, enter Bay 03 and recover the key. WASD / arrows or touch controls; E, Enter, Space or Interact.",
		TOP_DOWN, "GS-TEST-001")
	_assignment("GS-TEST-002 / VISUAL NOVEL", "The Unanswered Call",
		"Investigate an impossible telephone call. Select dialogue choices and file a report. Recovered evidence may unlock alternate routes.",
		VISUAL_NOVEL, "GS-TEST-002")


func _assignment(classification: String, title: String, description: String, path: String, story_id: String) -> void:
	var content := _card(_page, classification, title, description)
	var available := ResourceLoader.exists(path, "PackedScene")
	var status := "READY / TRAINING ACCESS" if available else "UNAVAILABLE / MODULE NOT INSTALLED"
	content.add_child(Style.label(status, 13, Style.ACCENT if available else Style.WARNING))
	var button := Style.action("Deploy to Story" if available else "Not installed",
		_deploy.bind(path, story_id), available)
	button.name = "DeployTopDown" if path == TOP_DOWN else "DeployVisualNovel"
	content.add_child(button)


func _deploy(path: String, story_id: String) -> void:
	if _deploying:
		return
	if not ResourceLoader.exists(path, "PackedScene"):
		_show_error("Deployment unavailable: module not installed.")
		_render_page(true)
		return
	var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
	if scene == null:
		_show_error("Deployment unavailable: scene could not be loaded.")
		return
	_deploying = true
	var state := GameState
	var error := get_tree().change_scene_to_packed(scene)
	if error != OK:
		_deploying = false
		_show_error("Deployment failed (error %s). No deployment recorded." % error)
		return
	# Both authored assignments carry stable Story IDs.
	var payload := {"scene_path": path}
	if not story_id.is_empty():
		payload["story_id"] = story_id
	state.record_event("story_deployed", payload)


func _show_error(message: String) -> void:
	_feedback.text = message
	_feedback.show()


func _inventory() -> void:
	_page.add_child(Style.label("%d registered item(s). Select an entry to inspect its record." % GameState.inventory.size(), 16, Style.MUTED))
	if GameState.inventory.is_empty():
		_card(_page, "REGISTER / EMPTY", "No registered items", "Recovered material will appear here after a field deployment.")
		_selected_item = -1
		return
	if _selected_item >= GameState.inventory.size():
		_selected_item = -1
	for index in range(GameState.inventory.size()):
		var item: Dictionary = GameState.inventory[index]
		var content := _card(_page, "ITEM / %03d" % (index + 1), str(item.get("name", "Unknown")))
		_field(content, "Identifier", item.get("id", "Not recorded"))
		var selected := _selected_item == index
		var inspect := Style.action("Close details" if selected else "Inspect record", _inspect_item.bind(index))
		inspect.name = "Inspect_%d" % index
		content.add_child(inspect)
		if selected:
			var details := Style.card(content)
			details.add_child(Style.label("REGISTERED METADATA", 12, Style.ACCENT))
			var metadata: Dictionary = item.get("metadata", {})
			if metadata.is_empty():
				details.add_child(Style.label("No additional metadata recorded.", 16, Style.MUTED))
			else:
				for key in metadata:
					_field(details, str(key).capitalize(), metadata[key])


func _inspect_item(index: int) -> void:
	_selected_item = -1 if _selected_item == index else index
	_render_page(true)


func _archive() -> void:
	_page.add_child(Style.label("Field observations and recorded Story activity.", 16, Style.MUTED))
	if GameState.discoveries.is_empty():
		_card(_page, "RULE REGISTER / EMPTY", "No field rules recorded", "Verified observations are added by Story modules.")
	for story_id in GameState.discoveries:
		var content := _card(_page, "RULE REGISTER", str(story_id))
		var rules: Dictionary = GameState.discoveries[story_id]
		for rule_id in rules:
			var rule: Dictionary = rules[rule_id]
			var verified := bool(rule.get("verified", false))
			content.add_child(Style.label("%s / %s" % [rule_id, "VERIFIED" if verified else "UNVERIFIED"], 13, Style.ACCENT if verified else Style.WARNING))
			content.add_child(Style.label(str(rule.get("text", "No description recorded."))))
	_page.add_child(Style.label("Story activity", 21))
	var found := false
	for index in range(GameState.history.size() - 1, -1, -1):
		var event: Dictionary = GameState.history[index]
		var payload: Dictionary = event.get("payload", {})
		if payload.has("story_id") or str(event.get("type", "")).begins_with("story_"):
			found = true
			_event_card(event)
	if not found:
		_card(_page, "ACTIVITY / EMPTY", "No Story activity recorded")


func _messages() -> void:
	_page.add_child(Style.label("System notices / sample corporate correspondence", 16, Style.MUTED))
	for notice in NOTICES:
		var content := _card(_page, notice[0], notice[2])
		content.add_child(Style.label("FROM / " + notice[1], 13, Style.MUTED))
		content.add_child(Style.label(notice[3]))


func _personnel() -> void:
	var profile := _card(_page, "PERSONNEL / INTERNAL", "Employee file")
	_employee_fields(profile)
	_field(profile, "Funds", "$%s" % GameState.employee.get("money", 0))
	_page.add_child(Style.label("Career events / %d" % GameState.history.size(), 21))
	if GameState.history.is_empty():
		_card(_page, "HISTORY / EMPTY", "No recorded career events")
	for index in range(GameState.history.size() - 1, -1, -1):
		_event_card(GameState.history[index])


func _event_card(event: Dictionary) -> void:
	var content := _card(_page, "EVENT / RECORDED", str(event.get("type", "Unknown")).capitalize())
	if event.has("unix_time"):
		_field(content, "Recorded (UTC)", Time.get_datetime_string_from_unix_time(int(event["unix_time"]), true))
	var payload: Dictionary = event.get("payload", {})
	for key in payload:
		_field(content, str(key).capitalize(), payload[key])
