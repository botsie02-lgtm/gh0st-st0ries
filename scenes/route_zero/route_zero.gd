extends Control

const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const Street = preload("res://scenes/route_zero/street_art.gd")
const Layout = preload("res://content/route_zero/street_layout.gd")
const Onboarding = preload("res://systems/onboarding/onboarding_service.gd")
const CueScene = preload("res://systems/audio/cue_player.tscn")
const Bank = preload("res://assets/audio/cue_bank.gd")
const SCRIPT_PATH := "res://content/narrative_drafts/opening/OPENING_SCRIPT.json"
const STAGE_COPY := {
	"rz.street": "Wet pavement. A takeaway shop is closing. An ordinary bus idles across the street. The shelter is lit. Your shopping bag is still with you.",
	"rz.ordinary": "An ordinary bus pulls up with a normal route number. Its wheels and reflection move together. The passenger boards. [A bus arrives, then pulls away.]",
	"rz.threshold": "A second vehicle approaches. Its display reads HOME VIA REQUEST. Its doors open. The pavement remains open. [The engine falls quiet. The doors open.]",
	"rz.approach": "The driver’s face is obscured by ordinary glare. The open door is in front of you; you remain on the pavement.",
	"rz.depart": "The display changes to OUT OF SERVICE. [The doors shut. The vehicle pulls away.]"
}
const CLOSEUPS := {
	"rz.timetable": preload("res://assets/pixel/environment/timetable_anomaly.svg"),
	"rz.seat": preload("res://assets/pixel/environment/seat_bag.svg"),
	"rz.ticket": preload("res://assets/pixel/environment/ticket_tray.svg"),
	"rz.nessa": preload("res://assets/pixel/portraits/nessa.svg"),
	"rz.contact": preload("res://assets/pixel/portraits/nessa.svg")
}
var service: RefCounted # injectable detached fixture; production uses GameState
var navigation: Callable # test seam, otherwise guarded real scene change
var exploration: Exploration
var art: Street
var audio: Node
var node_id := ""
var observed: Dictionary = {}
var checkpoint_saved := false
var _nodes: Dictionary = {}
var _pending_path := ""
var _mode := ""
var _intent := ""
var _caption: Label
var _copy: Label
var _buttons: VBoxContainer
var _image: TextureRect
var _error: Label
var _focus_serial := 0

func _ready() -> void:
	if service == null:
		service = Onboarding.new(GameState)
	_build()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCRIPT_PATH))
	if data is Dictionary:
		for scene in data.get("scenes",[]):
			if scene.get("owner") == "W05":
				for entry in scene.nodes:
					_nodes[entry.id] = entry
	var status: Dictionary = service.get_status()
	art.preset = status.get("identity",{}).get("appearance_id","PLAYER-01")
	if not status.ok or status.phase != "route_zero" or status.deferred:
		_lock(true)
		_mode = "navigation"
		_copy.text = "Route Zero is not the active checkpoint. Return to the terminal."
		_error.text = str(status.get("error",""))
		_pending_path = Onboarding.TERMINAL_PATH
		_add_button("Return to terminal",_retry_navigation)
		return
	if not _nodes.has("rz.street"):
		_lock(true)
		_copy.text = "Opening script unavailable. You can defer and return."
		_add_button("Leave for now",withdraw)
		return
	_show("rz.street")

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("252934")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation",18)
	add_child(split)
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.offset_left=16
	split.offset_right=-16
	split.offset_top=12
	split.offset_bottom=-12
	exploration = Exploration.new()
	exploration.configure(Layout.rooms(),"street",Vector2i(2,4),"ROUTE ZERO // EVENING")
	exploration.custom_minimum_size=Vector2(580,0)
	exploration.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	exploration.target_interacted.connect(_on_target)
	exploration.return_requested.connect(withdraw)
	for id in Layout.THRESHOLD:
		exploration.set_target_enabled(id,false)
	split.add_child(exploration)
	# The shared controller has no renderer injection API. Cover its board
	# with an input-transparent child, retaining all shared input/collision logic.
	art=Street.new()
	art.controller=exploration
	exploration._board.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exploration.set_status("Wet pavement • the way home remains open.")
	exploration.show_feedback("Walk to inspect a nearby object, or use the readable choices.")
	var side := VBoxContainer.new()
	side.custom_minimum_size=Vector2(470,0)
	side.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(side)
	var options := HBoxContainer.new()
	side.add_child(options)
	var mute := CheckButton.new()
	mute.text="Mute"
	options.add_child(mute)
	mute.toggled.connect(func(value: bool): audio.set_muted(value))
	var motion := CheckButton.new()
	motion.text="Reduced motion"
	options.add_child(motion)
	motion.toggled.connect(func(value: bool): art.reduced_motion=value)
	_caption=_label(side,"",16)
	_caption.modulate=Color("b8cbb3")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	_copy=_label(body,"",20)
	_image=TextureRect.new()
	_image.custom_minimum_size=Vector2(0,96)
	_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(_image)
	_image.hide()
	_error=_label(body,"",17)
	_error.modulate=Color("eee2c7")
	_buttons=VBoxContainer.new()
	body.add_child(_buttons)
	var leave := Button.new()
	leave.text="Leave / withdraw"
	leave.custom_minimum_size=Vector2(0,44)
	side.add_child(leave)
	leave.pressed.connect(withdraw)
	audio=CueScene.instantiate()
	add_child(audio)

func _label(parent: Node, message: String, font_size: int) -> Label:
	var label:=Label.new()
	label.text=message
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _clear_buttons() -> void:
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()

func _add_button(label: String, callback: Callable) -> void:
	var b:=Button.new()
	b.text=label
	b.custom_minimum_size=Vector2(0,44)
	_buttons.add_child(b)
	b.pressed.connect(callback)

func _lock(value: bool) -> void:
	exploration.set_physics_process(not value)
	exploration.set_process_unhandled_key_input(not value)
	# Disable shared touch movement controls during dialogue without disabling
	# the visual layer. The independent withdrawal button always remains.
	for child in exploration.get_children():
		if child is HBoxContainer:
			_set_buttons_disabled(child,value)
	if value:
		exploration._touch_direction=Vector2i.ZERO
		exploration._last_direction=Vector2i.ZERO

func _set_buttons_disabled(parent: Node, value: bool) -> void:
	for child in parent.get_children():
		if child is Button:
			child.disabled=value
		_set_buttons_disabled(child,value)

func _cue(id: String) -> void:
	var info: Dictionary=Bank.metadata(id)
	if not str(info.get("caption","")).is_empty():
		_caption.text=str(info.caption)
	audio.play_cue(id)

func _stage(next: String) -> void:
	match next:
		"rz.street":
			art.stage="street"
			_cue("street_ambience")
		"rz.ordinary":
			art.stage="ordinary"
			_cue("bus_arrival")
		"rz.threshold":
			art.stage="threshold"
			audio.stop_all()
			_cue("bus_anomaly")
			for id in Layout.ORDINARY:
				exploration.set_target_enabled(id,false)
			for id in Layout.THRESHOLD:
				exploration.set_target_enabled(id,true)
			exploration.set_status("HOME VIA REQUEST • the pavement is still here.")
		"rz.nessa":
			art.stage="nessa"
		"rz.depart":
			art.stage="depart"
			exploration.set_status("OUT OF SERVICE • the vehicle leaves.")
			audio.stop_all()
			_cue("street_ambience")
		"rz.contact":
			art.stage="contact"

func _show(next: String) -> void:
	if next.begins_with("exit."):
		match next:
			"exit.defer": withdraw()
			"exit.route_proceed": _finish("now")
			"exit.route_defer": _finish("later")
		return
	if not _nodes.has(next):
		_error.text="Opening dialogue unavailable: "+next
		return
	node_id=next
	_mode="dialogue"
	_error.text=""
	_clear_buttons()
	_stage(next)
	art.inspecting_reflection=next=="rz.reflection"
	var entry: Dictionary=_nodes[next]
	var kind: String=entry.kind
	_copy.text=("" if kind in ["direction","narrator","choice"] else kind+": ")+str(STAGE_COPY.get(next,entry.copy))
	_image.texture=CLOSEUPS.get(next)
	_image.visible=_image.texture!=null
	_lock(next not in ["rz.street.menu","rz.threshold.menu"])
	if entry.has("choices"):
		for choice in available_choices():
			_add_button(choice.label,choose.bind(choice.id))
	else:
		_add_button("Acknowledge / continue" if entry.has("observe_on_ack") else "Continue",acknowledge)
	# Buttons retain normal keyboard focus; movement uses physical keys only
	# when in a free exploration menu. Tab navigates choices.
	if next not in ["rz.street.menu","rz.threshold.menu"] and _buttons.get_child_count()>0:
		_buttons.get_child(0).call_deferred("grab_focus")

func available_choices() -> Array:
	var result: Array=[]
	if _mode!="dialogue":
		return result
	for choice in _nodes.get(node_id,{}).get("choices",[]):
		if not choice.has("requires_observation") or observed.get(choice.requires_observation,false):
			result.append(choice)
	return result

func choose(id: String) -> bool:
	for choice in available_choices():
		if choice.id==id:
			_show(choice.target)
			return true
	return false

func acknowledge() -> bool:
	if _mode!="dialogue" or not _nodes.has(node_id):
		return false
	var entry: Dictionary=_nodes[node_id]
	if not entry.has("next"):
		return false
	if entry.has("observe_on_ack") and entry.observe_on_ack in Onboarding.OBSERVATION_IDS:
		observed[entry.observe_on_ack]=true
	_show(entry.next)
	return true

func _on_target(id: String) -> void:
	if id=="leave":
		withdraw()
	elif node_id in ["rz.street.menu","rz.threshold.menu"] and _mode=="dialogue":
		choose("rz.c."+id)

func withdraw() -> void:
	if _mode=="navigation":
		_retry_navigation()
		return
	if checkpoint_saved:
		_defer_saved()
		return
	var result: Dictionary=service.defer()
	if not result.ok:
		_show_error("Withdrawal could not be saved. Your last checkpoint is unchanged.",result.error,withdraw)
		return
	observed.clear()
	_cue("ui_confirm")
	_navigate(Onboarding.TERMINAL_PATH)

func _finish(intent: String) -> void:
	_intent=intent
	if not checkpoint_saved:
		var result: Dictionary=service.complete_step("route_zero",observed)
		if not result.ok:
			_show_error("Encounter could not be saved. Your last checkpoint is unchanged.",result.error,_finish.bind(intent))
			return
		checkpoint_saved=true
		_cue("ui_confirm")
	if intent=="now":
		_navigate(Onboarding.OFFICE_PATH)
	else:
		_defer_saved()

func _defer_saved() -> void:
	var result: Dictionary=service.defer()
	if not result.ok:
		_lock(true)
		_mode="partial"
		_clear_buttons()
		_copy.text="Your encounter is saved. Returning to the terminal could not be saved. Retry or continue to the office."
		_error.text="Save error: "+str(result.error)
		_add_button("Retry deferral",_defer_saved)
		_add_button("Continue to office",_navigate.bind(Onboarding.OFFICE_PATH))
		return
	_cue("ui_confirm")
	_navigate(Onboarding.TERMINAL_PATH)

func _show_error(message: String, reason: String, retry: Callable) -> void:
	_mode="error"
	_lock(true)
	_error.text=message+" Error: "+reason
	_clear_buttons()
	_add_button("Retry",retry)
	_add_button("Stay here",_show.bind(node_id))

func _navigate(path: String) -> void:
	_pending_path=path
	_mode="navigation"
	_lock(true)
	_clear_buttons()
	_copy.text="Continuing to destination…"
	_error.text=""
	var result: int=ERR_FILE_NOT_FOUND
	if navigation.is_valid():
		result=int(navigation.call(path))
	elif ResourceLoader.exists(path,"PackedScene"):
		result=get_tree().change_scene_to_file(path)
	if result!=OK:
		_copy.text="The destination is not available. Any saved checkpoint is retained."
		_error.text="%s (%s)" % [path,error_string(result)]
		_add_button("Retry destination",_retry_navigation)
		if path!=Onboarding.TERMINAL_PATH:
			_add_button("Defer and return to terminal",_defer_saved)

func _retry_navigation() -> void:
	_navigate(_pending_path)
