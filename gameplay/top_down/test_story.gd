extends Control
## GS-TEST-001 adapter: only this file knows GameState and the Story's rewards.

const Exploration = preload("res://gameplay/top_down/exploration_controller.gd")
const Layout = preload("res://gameplay/top_down/storage_layout.gd")
const Definition = preload("res://systems/story/story_definition.gd")
const Instance = preload("res://systems/story/story_instance.gd")
const Runner = preload("res://systems/story/story_runner.gd")
const STORY_ID := "GS-TEST-001"
const ITEM_ID := "ITEM-TEST-KEY"
const RULE_ID := "RULE-01"
const RULE_TEXT := "The object can be safely handled while the room lights remain on."
const TERMINAL := "res://scenes/boot/boot.tscn"

var exploration: Exploration
var _runner: Runner
var _objective_complete := false
var _returning := false

func _ready() -> void:
	var definition := Definition.new()
	definition.story_id = STORY_ID
	definition.title = "Unregistered storage anomaly"
	_runner = Runner.new(Instance.new(definition), GameState)
	var background := ColorRect.new()
	background.color = Color("11181d")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	exploration = Exploration.new()
	exploration.configure(Layout.rooms(), "receiving", Vector2i(2, 8), "FIELD DEPLOYMENT // GS-TEST-001")
	exploration.target_interacted.connect(_on_target_interacted)
	exploration.return_requested.connect(_return_to_terminal)
	exploration.set_target_enabled("key", not _has({"type": "has_item", "item_id": ITEM_ID}))
	add_child(exploration)
	exploration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exploration.offset_left = 24
	exploration.offset_right = -24
	exploration.offset_top = 16
	exploration.offset_bottom = -16

	# Redeployment does not duplicate this prototype's unique reward or rule.
	_objective_complete = _has({"type": "has_item", "item_id": ITEM_ID}) and _has({"type": "has_discovered_rule", "rule_id": RULE_ID})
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
			if not _has({"type": "has_item", "item_id": ITEM_ID}):
				_action({"type": "give_item", "item_id": ITEM_ID, "display_name": "Unregistered Brass Key", "metadata": {"source_story": STORY_ID, "prototype": true}})
			# Preserve the foundation's original direct-inspection discovery path.
			_discover_rule()
			exploration.set_target_enabled("key", false)
			exploration.show_feedback("Brass key recovered. Field rule archived. Something shifts behind the shelving.")
		"exit":
			_return_to_terminal()
			return
	_refresh_objective()

func _discover_rule() -> void:
	if not _has({"type": "has_discovered_rule", "rule_id": RULE_ID}):
		_action({"type": "discover_rule", "rule_id": RULE_ID, "text": RULE_TEXT})

func _refresh_objective() -> void:
	var item := _has({"type": "has_item", "item_id": ITEM_ID})
	var rule := _has({"type": "has_discovered_rule", "rule_id": RULE_ID})
	if item and rule and not _objective_complete:
		_objective_complete = true
		_action({"type": "complete_objective", "objective_id": "recover_key_and_rule"})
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
	if _objective_complete:
		_action({"type": "end_story", "outcome": "recovered"})
	else:
		_action({"type": "record_event", "event_type": "story_abandoned", "payload": {"story_id": STORY_ID}})

func _has(condition: Dictionary) -> bool:
	var result := _runner.evaluate_condition(condition)
	if not result.ok:
		push_error(result.error)
	return result.ok and result.value

func _action(action: Dictionary) -> bool:
	var result := _runner.execute_action(action)
	if not result.ok:
		push_error(result.error)
	return result.ok
