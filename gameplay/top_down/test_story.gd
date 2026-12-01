extends Control
## GS-TEST-001 adapter: only this file knows GameState and the Story's rewards.

const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const Layout = preload("res://gameplay/top_down/storage_layout.gd")
const STORY_ID := "GS-TEST-001"
const ITEM_ID := "ITEM-TEST-KEY"
const RULE_ID := "RULE-01"
const RULE_TEXT := "The object can be safely handled while the room lights remain on."
const TERMINAL := "res://scenes/boot/boot.tscn"

var exploration: Exploration
var _objective_complete := false
var _returning := false

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("11181d")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	exploration = Exploration.new()
	exploration.configure(Layout.rooms(), "receiving", Vector2i(2, 8), "FIELD DEPLOYMENT // GS-TEST-001")
	exploration.target_interacted.connect(_on_target_interacted)
	exploration.return_requested.connect(_return_to_terminal)
	exploration.set_target_enabled("key", not GameState.has_item(ITEM_ID))
	add_child(exploration)
	exploration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exploration.offset_left = 24
	exploration.offset_right = -24
	exploration.offset_top = 16
	exploration.offset_bottom = -16

	# Redeployment does not duplicate this prototype's unique reward or rule.
	_objective_complete = GameState.has_item(ITEM_ID) and GameState.has_rule(STORY_ID, RULE_ID)
	_refresh_objective()
	exploration.show_feedback("Night shift. Locate the clerk and investigate bay 03.")

func _on_target_interacted(target_id: String) -> void:
	match target_id:
		"clerk":
			exploration.show_feedback("Night clerk: Bay 03 is still lit. Read the memo before handling anything. The last shift never signed out.")
		"memo":
			_discover_rule()
			exploration.show_feedback("Lighting memo: Never handle the unregistered object in darkness. Field rule archived.")
		"key":
			if not GameState.has_item(ITEM_ID):
				GameState.add_item(ITEM_ID, "Unregistered Brass Key", {"source_story": STORY_ID, "prototype": true})
			# Preserve the foundation's original direct-inspection discovery path.
			_discover_rule()
			exploration.set_target_enabled("key", false)
			exploration.show_feedback("Brass key recovered. Field rule archived. Something shifts behind the shelving.")
		"exit":
			_return_to_terminal()
			return
	_refresh_objective()

func _discover_rule() -> void:
	if not GameState.has_rule(STORY_ID, RULE_ID):
		GameState.discover_rule(STORY_ID, RULE_ID, RULE_TEXT)

func _refresh_objective() -> void:
	var item := GameState.has_item(ITEM_ID)
	var rule := GameState.has_rule(STORY_ID, RULE_ID)
	if item and rule and not _objective_complete:
		_objective_complete = true
		GameState.record_event("story_objective_completed", {"story_id": STORY_ID})
	var item_status := "RECOVERED" if item else "PENDING"
	var rule_status := "ARCHIVED" if rule else "PENDING"
	exploration.set_status("KEY: %s   //   RULE: %s%s" % [item_status, rule_status, "   //   RETURN TO TERMINAL" if _objective_complete else ""])

func _return_to_terminal() -> void:
	if _returning:
		return
	_returning = true
	var error := get_tree().change_scene_to_file(TERMINAL)
	if error != OK:
		_returning = false
		exploration.show_feedback("Terminal unavailable. Try again.")
		return
	GameState.record_event("story_completed" if _objective_complete else "story_abandoned", {"story_id": STORY_ID})
