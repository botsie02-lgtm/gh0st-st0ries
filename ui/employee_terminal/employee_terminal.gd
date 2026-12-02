extends Control
## Committed employee projections; all domain mutations are delegated to services.

const Style := preload("res://ui/employee_terminal/terminal_style.gd")
const State = preload("res://core/game_state.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Inventory = preload("res://systems/items/inventory_queries.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const TABS := ["Dashboard", "Assignments", "Employment", "Inventory", "Archive", "Messages", "Personnel"]
const DORM := "res://scenes/dorm/starter_dorm.tscn"
const INTERNET := "res://ui/browser/browser.tscn"
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VISUAL_NOVEL := "res://gameplay/visual_novel/vn_story.tscn"
const DESKTOP_WIDTH := 780.0

const NOTICES := [
	["OPS / 001", "Operations", "Field access approved", "Training deployments are available through Assignments. Return to this terminal to review recovered material."],
	["PAY / 004", "Payroll", "Hazard allowance pending", "No hazard allowance has been approved. Retain all field receipts until further notice."],
	["ARC / 009", "Records", "Duplicate correspondence", "If you receive a message bearing your own employee ID as the sender, do not acknowledge receipt. Forward a written report to your supervisor."]
]

var _state: State
var _company: Company
var _housing: Housing
var _onboarding: Onboarding
var _opening_busy := false
var _joining := false
var _nav_scroll: ScrollContainer
var _active_tab := "Dashboard"
var _nav_buttons: Dictionary = {}
var _nav: GridContainer
var _layout: BoxContainer
var _scroll: ScrollContainer
var _page: VBoxContainer
var _dashboard_grid: GridContainer
var _summary: Label
var _feedback: Label
var _selected_item := ""
var _history_size := -1
var _refresh_pending := false
var _deploying := false

func _ready() -> void:
	_state = get_node("/root/GameState") as State
	var services := Services.create(_state)
	_company = services.company
	_housing = Housing.new(_state)
	_onboarding = Onboarding.new(_state)
	theme = Style.make_theme()
	_build_shell()
	resized.connect(_reflow)
	_state.state_changed.connect(_schedule_refresh)
	_refresh()
	_reflow()


func _process(_delta: float) -> void:
	# Retain compatibility with history-only updates; commits also emit state_changed.
	if _state.history.size() != _history_size:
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

	_nav_scroll = ScrollContainer.new()
	_nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_scroll.follow_focus = true
	_layout.add_child(_nav_scroll)
	_nav = GridContainer.new()
	_nav.name = "Navigation"
	_nav.columns = 2
	_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav_scroll.add_child(_nav)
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
	var wide := size.x >= DESKTOP_WIDTH or (size.x >= 560.0 and size.y < 480.0)
	_layout.vertical = not wide
	_nav.columns = 1 if wide else (3 if size.x >= 480.0 else 2)
	_nav_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if wide else ScrollContainer.SCROLL_MODE_DISABLED
	_nav_scroll.custom_minimum_size.x = 176.0 if wide else 0.0
	_nav_scroll.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	_nav_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	if is_instance_valid(_dashboard_grid):
		_dashboard_grid.columns = 2 if size.x >= 1000.0 else 1

func _show_tab(tab: String) -> void:
	if _deploying or _joining or not TABS.has(tab):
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
	_history_size = _state.history.size()
	var employee: Dictionary = _state.employee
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
		"Employment": _employment()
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
	var employee: Dictionary = _state.get_transaction_snapshot().employee
	var employment := _company.get_employment()
	_field(parent, "Employee name", employee.get("name", "Unknown"))
	var opening := _onboarding.get_status()
	if opening.ok and not opening.identity.is_empty():
		_field(parent, "Pronouns", str(opening.identity.get("pronoun_id", "unspecified")))
		_field(parent, "Appearance", opening.identity.get("appearance_id", "Not recorded"))
	_field(parent, "Opening status", _opening_status_text(opening))
	_field(parent, "Employee ID", employee.get("id", "Unknown"))
	_field(parent, "Employer", employee.get("employer", "Unassigned"))
	_field(parent, "Employee status", employee.get("status", "Unknown"))
	_field(parent, "Employment status", "Employed" if not employment.is_empty() else "No active employment")
	_field(parent, "Rank", str(employment.get("rank", "Not assigned")).capitalize())
	_field(parent, "Clearance", employment.get("clearance", employee.get("clearance", "Not recorded")))
	if not employment.is_empty() and employment.get("clearance") != employee.get("clearance"):
		_field(parent, "Field clearance", employee.get("clearance", "Not recorded"))


func _balance_text() -> String:
	return "$%d game dollars" % int(_state.get_transaction_snapshot().employee.money)


func _accommodation_status(path: String = DORM) -> Dictionary:
	# Authorization is always the company/housing service, never an employer label.
	if not _company.has_accommodation_entitlement(Company.STARTER_RESIDENCE_ID):
		return {"ok": false, "text": "Accommodation unavailable: no active dorm entitlement. Review Employment."}
	if not ResourceLoader.exists(path, "PackedScene"):
		return {"ok": false, "text": "Accommodation unavailable: dorm scene not installed."}
	var status := _housing.placement_status()
	if not status.ok:
		return {"ok": false, "text": "Accommodation unavailable: residence records could not be verified."}
	return {"ok": true, "text": "Starter dorm / access authorized"}


func _named_action(parent: Container, node_name: String, copy: String, callback: Callable, available: bool = true) -> Button:
	var button := Style.action(copy, callback, available)
	button.name = node_name
	parent.add_child(button)
	return button


func _dashboard() -> void:
	_dashboard_grid = GridContainer.new()
	_dashboard_grid.columns = 2 if size.x >= 1000.0 else 1
	_dashboard_grid.add_theme_constant_override("h_separation", Style.GAP)
	_dashboard_grid.add_theme_constant_override("v_separation", Style.GAP)
	_page.add_child(_dashboard_grid)
	var profile := _card(_dashboard_grid, "PERSONNEL / CURRENT SESSION", "Employee record")
	_employee_fields(profile)
	_field(profile, "Current balance", _balance_text())
	_named_action(profile, "ReviewEmployment", "Review employment", _show_tab.bind("Employment"))
	var overview := _card(_dashboard_grid, "OPERATIONS / ACCESS", "Employee services")
	_opening_actions(overview)
	_named_action(overview, "OpenAssignments", "Open assignments", _show_tab.bind("Assignments"))
	var accommodation := _accommodation_status()
	overview.add_child(Style.label(accommodation.text, 14, Style.ACCENT if accommodation.ok else Style.WARNING))
	_named_action(overview, "OpenDorm", "Open dormitory" if accommodation.ok else "Dorm unavailable", _open_dorm, accommodation.ok)
	var browser_available := ResourceLoader.exists(INTERNET, "PackedScene")
	overview.add_child(Style.label("Public directory / no employment required" if browser_available else "Internet unavailable: module not installed.", 14, Style.MUTED if browser_available else Style.WARNING))
	_named_action(overview, "OpenInternet", "Open internet" if browser_available else "Internet unavailable", _open_internet, browser_available)
	_field(overview, "Registered items", Inventory.list_owned(_state).size())
	var count := 0
	for story_id in _state.discoveries:
		var rules: Dictionary = _state.discoveries[story_id]
		count += rules.size()
	_field(overview, "Archived rules", count)
	_field(overview, "Career events", _state.history.size())
	var activity := _card(_page, "PERSONNEL / ACTIVITY", "Recent career activity")
	if _state.history.is_empty():
		activity.add_child(Style.label("No recorded career events.", 14, Style.MUTED))
	for index in range(_state.history.size() - 1, maxi(-1, _state.history.size() - 4), -1):
		var event: Dictionary = _state.history[index]
		activity.add_child(Style.label(str(event.get("type", "Unknown")).capitalize()))
	_named_action(activity, "OpenPersonnel", "Full career record", _show_tab.bind("Personnel"))
	var bulletin := _card(_page, "NOTICE / OPS 001", "Operational bulletin", NOTICES[0][3])
	bulletin.add_child(Style.action("Read messages", _show_tab.bind("Messages")))


func _opening_status_text(status: Dictionary) -> String:
	if not status.ok:
		return "Unavailable / saved opening record could not be verified"
	if status.legacy:
		return "Existing career / opening optional"
	if status.phase == "complete":
		return "Onboarding complete"
	var phase := str(status.phase).capitalize()
	return "Deferred / " + phase if status.deferred else "In progress / " + phase


func _opening_actions(parent: Container) -> void:
	var status := _onboarding.get_status()
	parent.add_child(Style.label(_opening_status_text(status), 14, Style.MUTED if status.ok else Style.WARNING))
	if not status.ok:
		_named_action(parent, "ResumeOnboarding", "Opening unavailable", _resume_opening, false)
	elif status.legacy:
		var installed := ResourceLoader.exists(Onboarding.IDENTITY_PATH, "PackedScene")
		parent.add_child(Style.label("Optional: experience the opening without resetting your existing career. You may choose a new fictional alias.", 14, Style.MUTED))
		_named_action(parent, "OptInOnboarding", "Begin optional opening" if installed else "Opening not installed", _opt_in_opening, installed)
	elif status.phase != "complete":
		var destination := _checkpoint_path(status)
		var installed := ResourceLoader.exists(destination, "PackedScene")
		_named_action(parent, "ResumeOnboarding", "Resume onboarding" if installed else "Checkpoint unavailable", _resume_opening, installed)
	var office_allowed := _can_visit_office(status)
	var office_installed := ResourceLoader.exists(Onboarding.OFFICE_PATH, "PackedScene")
	if not office_allowed:
		parent.add_child(Style.label("Office visit available after onboarding or through the saved intake checkpoint.", 14, Style.MUTED))
	elif not office_installed:
		parent.add_child(Style.label("Office scene not installed.", 14, Style.WARNING))
	_named_action(parent, "OpenOffice", "Visit company office" if office_allowed and office_installed else "Office unavailable", _visit_office, office_allowed and office_installed)


func _checkpoint_path(status: Dictionary) -> String:
	# Pure service routing is authoritative after resume; use phase only to
	# preview whether the deferred destination is installed.
	if not status.deferred:
		return _onboarding.next_scene_path()
	match status.phase:
		"identity": return Onboarding.IDENTITY_PATH
		"route_zero": return Onboarding.ROUTE_ZERO_PATH
		"intake", "orientation": return Onboarding.OFFICE_PATH
		_: return Onboarding.TERMINAL_PATH


func _can_visit_office(status: Dictionary) -> bool:
	return status.ok and status.phase == "complete" and (not status.legacy or _company.is_employed_by())


func _resume_opening() -> void:
	if _opening_busy or _deploying or _joining:
		return
	var status := _onboarding.get_status()
	if not status.ok or status.legacy or status.phase == "complete":
		_show_error("No resumable opening checkpoint.")
		return
	if not ResourceLoader.exists(_checkpoint_path(status), "PackedScene"):
		_show_error("Saved checkpoint scene unavailable. Progress retained.")
		return
	_opening_busy = true
	var result := _onboarding.resume()
	_opening_busy = false
	if not result.ok:
		_show_error("Could not resume (%s). Your saved progress is unchanged." % result.error)
		return
	if not _open_scene(_onboarding.next_scene_path()):
		_refresh()


func _opt_in_opening() -> void:
	if _opening_busy or _deploying or _joining:
		return
	var status := _onboarding.get_status()
	if not status.ok or not status.legacy:
		_show_error("Optional opening is no longer available.")
		return
	if not ResourceLoader.exists(Onboarding.IDENTITY_PATH, "PackedScene"):
		_show_error("Character creation scene unavailable.")
		return
	_opening_busy = true
	var result := _onboarding.opt_in()
	_opening_busy = false
	if not result.ok:
		_show_error("Could not start optional opening (%s). Existing career unchanged." % result.error)
		return
	if not _open_scene(_onboarding.next_scene_path()):
		_refresh()


func _visit_office() -> void:
	if not _can_visit_office(_onboarding.get_status()):
		_show_error("Office visit unavailable. Resume your saved opening instead.")
		return
	_open_scene(Onboarding.OFFICE_PATH)


func _employment() -> void:
	var definition := _company.get_company_definition()
	var current := _company.get_employment()
	var eligibility := _company.can_join_company()
	var offer := _card(_page, "RECRUITMENT / PROVISIONAL", str(definition.get("display_name", "Company offer")),
		"Review the entry-level field employment terms. All compensation is fictional game currency.")
	_field(offer, "Position", str(definition.get("entry_rank", "Not assigned")).capitalize())
	_field(offer, "Entry clearance", definition.get("entry_clearance", "Not recorded"))
	_field(offer, "One-time starting stipend", "$%d game dollars" % int(definition.get("starter_stipend", 0)))
	var grants: Array = definition.get("residence_entitlements", [])
	_field(offer, "Accommodation", "Starter dorm entitlement" if Company.STARTER_RESIDENCE_ID in grants else "Not included")
	_field(offer, "Current balance", _balance_text())
	if not current.is_empty():
		offer.add_child(Style.label("Employment already active. No additional stipend is payable.", 16, Style.ACCENT))
		_named_action(offer, "AcceptEmployment", "Already employed", _accept_employment, false)
	elif not eligibility.ok:
		offer.add_child(Style.label(_join_error(str(eligibility.error)), 16, Style.WARNING))
		_named_action(offer, "AcceptEmployment", "Offer unavailable", _accept_employment, false)
	else:
		offer.add_child(Style.label("Acceptance registers employment and any eligible one-time stipend in a single transaction.", 14, Style.MUTED))
		_named_action(offer, "AcceptEmployment", "Accept employment", _accept_employment, not _joining)
	_named_action(offer, "ReturnDashboard", "Back to dashboard", _show_tab.bind("Dashboard"))


func _join_error(code: String) -> String:
	match code:
		"employee_ineligible": return "Offer unavailable: employee is not eligible."
		"already_employed": return "Offer unavailable: another employment record exists."
		"employee_mismatch", "invalid_company_state": return "Offer unavailable: employment records could not be verified."
		"recruitment_closed", "unknown_company": return "Recruitment is currently unavailable."
		"balance_limit": return "Offer unavailable: stipend exceeds the supported balance limit."
		"save_failed": return "Employment not saved. No change was committed; try again."
		"stale_revision": return "Employee record changed. Review the offer and try again."
		_: return "Employment could not be accepted (%s). No change was committed." % code


func _accept_employment() -> void:
	if _joining or _deploying or _active_tab != "Employment":
		return
	_joining = true
	var button := _page.find_child("AcceptEmployment", true, false) as Button
	if is_instance_valid(button):
		button.disabled = true
	# The company service rechecks eligibility and deduplicates even stale UI events.
	var result := _company.join_company()
	_joining = false
	_refresh()
	if not result.ok:
		_show_error(_join_error(str(result.error)))
	elif result.already_joined:
		_show_feedback("Employment already active. Balance unchanged.", false)
	else:
		_show_feedback("Employment accepted. Stipend credited: $%d." % int(result.stipend_awarded), false)


func _open_dorm() -> void:
	if _deploying or _joining:
		return
	var status := _accommodation_status()
	if not status.ok:
		_render_page(true)
		_show_error(str(status.text))
		return
	_open_scene(DORM)


func _open_internet() -> void:
	# Directory access is public; the browser handles all storefront gates.
	_open_scene(INTERNET)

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
	_open_scene(path, story_id)


func _open_scene(path: String, story_id: String = "") -> bool:
	if _deploying or _joining or _opening_busy or not is_inside_tree():
		return false
	# All dorm entry paths must recheck the authoritative service, even if
	# a previously enabled button was clicked after entitlement changed.
	if path == DORM:
		var status := _accommodation_status()
		if not status.ok:
			_show_error(str(status.text))
			return false
	if not ResourceLoader.exists(path, "PackedScene"):
		_show_error("Destination unavailable: module not installed.")
		_render_page(true)
		return false
	var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
	if scene == null or not scene.can_instantiate():
		_show_error("Destination unavailable: scene could not be loaded.")
		return false
	_deploying = true
	var state := _state
	var error := get_tree().change_scene_to_packed(scene)
	if error != OK:
		_deploying = false
		_show_error("Unable to open destination (error %s). Try again." % error)
		return false
	# Only the existing Story deployments produce a Story history event.
	if not story_id.is_empty():
		state.record_event("story_deployed", {"scene_path": path, "story_id": story_id})
	return true

func _show_error(message: String) -> void:
	_show_feedback(message, true)


func _show_feedback(message: String, warning: bool) -> void:
	_feedback.text = message
	_feedback.add_theme_color_override("font_color", Style.WARNING if warning else Style.ACCENT)
	_feedback.show()


func _inventory() -> void:
	var owned := Inventory.list_owned(_state)
	_page.add_child(Style.label("%d registered item(s). Select an entry to inspect its record." % owned.size(), 16, Style.MUTED))
	if owned.is_empty():
		_card(_page, "REGISTER / EMPTY", "No registered items", "Recovered material will appear here after a field deployment.")
		_selected_item = ""
		return
	if not _selected_item.is_empty() and not Inventory.owns_instance(_state, _selected_item):
		_selected_item = ""
	var status := _housing.placement_status()
	var placements: Dictionary = {}
	if status.ok:
		for placement in _housing.list_placements():
			placements[placement.instance_id] = placement.cell
	for index in range(owned.size()):
		var item: Dictionary = owned[index]
		var instance_id := str(item.instance_id)
		var metadata: Dictionary = item.get("metadata", {})
		var ownership := Inventory.ownership(_state, instance_id)
		var content := _card(_page, "ITEM / %03d" % (index + 1), str(item.get("name", "Unknown")))
		_field(content, "Identifier", item.get("id", "Not recorded"))
		_field(content, "Instance ID", instance_id)
		_field(content, "Category", str(metadata.get("category", "Not classified")).capitalize())
		_field(content, "Owner", ownership.get("owner_id", "Not recorded"))
		if not status.ok:
			_field(content, "Placement", "Placement status unavailable")
		elif placements.has(instance_id):
			var cell: Vector2i = placements[instance_id]
			_field(content, "Placement", "Placed in dorm (%d, %d) / still owned" % [cell.x, cell.y])
		else:
			_field(content, "Placement", "Not placed")
		var selected := _selected_item == instance_id
		_named_action(content, "Inspect_" + instance_id.sha256_text(), "Close details" if selected else "Inspect record", _inspect_item.bind(instance_id))
		if selected:
			var details := Style.card(content)
			details.add_child(Style.label("REGISTERED METADATA", 12, Style.ACCENT))
			_field(details, "Provenance", ownership.get("provenance", "Not recorded"))
			if metadata.is_empty():
				details.add_child(Style.label("No additional metadata recorded.", 16, Style.MUTED))
			else:
				for key in metadata:
					_field(details, str(key).capitalize(), metadata[key])


func _inspect_item(instance_id: String) -> void:
	if not Inventory.owns_instance(_state, instance_id):
		_selected_item = ""
	else:
		_selected_item = "" if _selected_item == instance_id else instance_id
	_render_page(true)

func _archive() -> void:
	_page.add_child(Style.label("Field observations and recorded Story activity.", 16, Style.MUTED))
	if _state.discoveries.is_empty():
		_card(_page, "RULE REGISTER / EMPTY", "No field rules recorded", "Verified observations are added by Story modules.")
	for story_id in _state.discoveries:
		var content := _card(_page, "RULE REGISTER", str(story_id))
		var rules: Dictionary = _state.discoveries[story_id]
		for rule_id in rules:
			var rule: Dictionary = rules[rule_id]
			var verified := bool(rule.get("verified", false))
			content.add_child(Style.label("%s / %s" % [rule_id, "VERIFIED" if verified else "UNVERIFIED"], 13, Style.ACCENT if verified else Style.WARNING))
			content.add_child(Style.label(str(rule.get("text", "No description recorded."))))
	_page.add_child(Style.label("Story activity", 21))
	var found := false
	for index in range(_state.history.size() - 1, -1, -1):
		var event: Dictionary = _state.history[index]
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
	_field(profile, "Funds", _balance_text())
	_named_action(profile, "PersonnelEmployment", "Review employment", _show_tab.bind("Employment"))
	_page.add_child(Style.label("Career events / %d" % _state.history.size(), 21))
	if _state.history.is_empty():
		_card(_page, "HISTORY / EMPTY", "No recorded career events")
	for index in range(_state.history.size() - 1, -1, -1):
		_event_card(_state.history[index])


func _event_card(event: Dictionary) -> void:
	var content := _card(_page, "EVENT / RECORDED", str(event.get("type", "Unknown")).capitalize())
	if event.has("unix_time"):
		_field(content, "Recorded (UTC)", Time.get_datetime_string_from_unix_time(int(event["unix_time"]), true))
	var payload: Dictionary = event.get("payload", {})
	for key in payload:
		_field(content, str(key).capitalize(), payload[key])
