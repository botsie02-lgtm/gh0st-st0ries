extends Control
const State = preload("res://core/game_state.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const Company = preload("res://systems/companies/company_service.gd")
const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const SharedBoard = preload("res://gameplay/top_down/exploration_board.gd")
const OfficeBoard = preload("res://scenes/office/office_board.gd")
const Layout = preload("res://content/office/office_layout.gd")
const Content = preload("res://content/office/office_content.gd")
const CueScene = preload("res://systems/audio/cue_player.tscn")
const TERMINAL := "res://scenes/boot/boot.tscn"
const INTAKE := "res://scenes/onboarding/intake.tscn"

var state: State
## Optional injected navigation port for isolated tests, default real scene load.
var navigation: Callable
var enable_audio := true
var onboarding: Onboarding
var company: Company
var exploration: Exploration
var office_board: OfficeBoard
var audio: Node
var last_interaction := ""
var dialogue: Label
var portrait: TextureRect
var intake_button: Button
var not_yet_button: Button
var _returning := false

func _ready() -> void:
	if state == null:
		state = get_node_or_null("/root/GameState") as State
	if state == null:
		return
	onboarding = Onboarding.new(state)
	company = Company.new(state)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var background := ColorRect.new()
	background.color = Color("302722")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 12
	root.offset_bottom = -12
	exploration = Exploration.new()
	exploration.size_flags_vertical = Control.SIZE_EXPAND_FILL
	exploration.configure(Layout.rooms(), Layout.ROOM, Layout.SPAWN, "LOCAL CONTRACTOR // OFFICE")
	exploration.target_interacted.connect(_interact)
	exploration.return_requested.connect(request_departure)
	root.add_child(exploration)
	# The shared controller has no renderer injection API. Attach a passive
	# renderer to its board; it never takes input or changes the shared script.
	for child in exploration.get_children():
		if child is SharedBoard:
			office_board = OfficeBoard.new()
			office_board.exploration = exploration
			var identity: Dictionary = onboarding.get_status().identity
			var preset: String = identity.get("appearance_id", "PLAYER-01")
			if preset in Onboarding.APPEARANCE_IDS:
				office_board.appearance = preset
			child.add_child(office_board)
			office_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			break
	var panel := HBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	root.add_child(panel)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 96)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(portrait)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(column)
	dialogue = Label.new()
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_font_size_override("font_size", 18)
	dialogue.custom_minimum_size = Vector2(0, 66)
	column.add_child(dialogue)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	intake_button = Button.new()
	intake_button.custom_minimum_size = Vector2(200, 44)
	intake_button.pressed.connect(request_intake)
	actions.add_child(intake_button)
	not_yet_button = Button.new()
	not_yet_button.text = "Not yet"
	not_yet_button.custom_minimum_size = Vector2(110, 44)
	not_yet_button.pressed.connect(_dismiss_intake)
	actions.add_child(not_yet_button)
	_set_intake_choice(false)
	var caption := Label.new()
	caption.text = Content.AMBIENCE_CAPTION
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(caption)
	dialogue.text = Content.COPY["of.reception"]
	exploration.show_feedback("Explore reception. Speak to staff or leave through the marked exit.")
	_refresh_status()
	state.state_changed.connect(_refresh_status)
	if enable_audio:
		audio = CueScene.instantiate()
		add_child(audio)
		audio.transition_to("office_ambience")

func _recruitment_available(status: Dictionary) -> bool:
	return status.ok and not status.deferred and status.phase in ["intake", "orientation"]

func _refresh_status() -> void:
	var status := onboarding.get_status()
	var employed := company.is_employed_by()
	var line := "Staff room • employee visit" if employed else "Reception • visitors welcome"
	if _recruitment_available(status):
		line += " • Speak to Anik when ready"
	elif status.ok and status.deferred:
		line += " • Resume your saved checkpoint from the terminal"
	if employed and company.has_accommodation_entitlement():
		line += " • Dorm access via terminal"
	exploration.set_status(line)
	if not _recruitment_available(status):
		_set_intake_choice(false)

func _set_intake_choice(show_choice: bool) -> void:
	intake_button.visible = show_choice
	not_yet_button.visible = show_choice
	if show_choice:
		intake_button.text = "Start the intake interview" if onboarding.get_status().phase == "intake" else "Continue orientation"

func _dismiss_intake() -> void:
	_set_intake_choice(false)
	dialogue.text = "Take your time. You can speak to Anik again or return to the terminal."

func _interact(id: String) -> void:
	if _returning:
		return
	last_interaction = id
	_set_intake_choice(false)
	portrait.texture = null
	if id == "exit":
		request_departure()
		return
	if Content.STAFF.has(id):
		var staff: Array = Content.STAFF[id]
		var status := onboarding.get_status()
		var copy: String = Content.COPY[id]
		if not _recruitment_available(status):
			copy = Content.REVISIT.get(id, copy)
		portrait.texture = Content.TEXTURES["PORTRAIT-" + staff[2]]
		dialogue.text = staff[0] + " — " + staff[1] + "\n" + copy
		if id == "of.anik" and _recruitment_available(status):
			_set_intake_choice(true)
	elif Content.INSPECTABLES.has(id):
		dialogue.text = Content.COPY[id]
	else:
		match id:
			"reception", "reception-edge": dialogue.text = "A worn reception desk. A mug has left a ring on the surface."
			"intake-table", "intake-edge": dialogue.text = "A small table with blank forms. Nothing is filled in for you."
			"workstation", "workstation-edge": dialogue.text = "A second-hand desk with a stack of unfinished paperwork."
			"cabinet": dialogue.text = "The filing cabinet is closed. The records belong to other people."
			_: dialogue.text = "A chair from a different furniture set."

func _navigate(path: String) -> Error:
	if navigation.is_valid():
		return navigation.call(path)
	if not ResourceLoader.exists(path, "PackedScene"):
		return ERR_FILE_NOT_FOUND
	return get_tree().change_scene_to_file(path)

func request_intake() -> bool:
	if _returning:
		return false
	var status := onboarding.get_status()
	if not _recruitment_available(status):
		dialogue.text = "Recruitment is not available at this checkpoint. Return to the terminal."
		_set_intake_choice(false)
		return false
	_returning = true
	var result := _navigate(INTAKE)
	if result != OK:
		_returning = false
		dialogue.text = "The interview room is unavailable. Your checkpoint is unchanged. Try again or leave."
		return false
	_stop_audio()
	return true

func request_departure() -> bool:
	if _returning:
		return false
	var status := onboarding.get_status()
	# Invalid state cannot be advanced or silently repaired. Stay with a
	# truthful error rather than claiming an incomplete checkpoint was saved.
	if not status.ok:
		dialogue.text = "Your checkpoint could not be verified. No changes were made."
		return false
	if status.phase != "complete":
		var result := onboarding.defer()
		if not result.ok:
			dialogue.text = "That step could not be saved. Your last saved checkpoint is unchanged. Retry or stay here."
			return false
	_returning = true
	var error := _navigate(TERMINAL)
	if error != OK:
		_returning = false
		dialogue.text = "Terminal unavailable. Your saved checkpoint is unchanged; retry returning."
		return false
	_stop_audio()
	return true

func _stop_audio() -> void:
	if is_instance_valid(audio):
		audio.stop_all()

func _exit_tree() -> void:
	_stop_audio()
