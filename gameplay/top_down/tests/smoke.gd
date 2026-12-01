extends Node
## Run only with an isolated/fresh employee profile.

const Grid = preload("res://gameplay/top_down/grid_movement.gd")
const StoryScene = preload("res://gameplay/top_down/test_story.tscn")
var _failures := 0

func _ready() -> void:
	var rows := ["#####", "#...#", "#.C.#", "#####"]
	var target := {"id": "npc", "cell": Vector2i(3, 1)}
	_check(Grid.step(rows, [target], Vector2i(1, 1), Vector2i.LEFT) == Vector2i(1, 1), "wall collision")
	_check(Grid.step(rows, [target], Vector2i(2, 1), Vector2i.DOWN) == Vector2i(2, 1), "crate collision")
	_check(Grid.step(rows, [target], Vector2i(2, 1), Vector2i.RIGHT) == Vector2i(2, 1), "NPC collision")
	_check(Grid.step(rows, [], Vector2i(1, 1), Vector2i(1, 1)) == Vector2i(1, 1), "no diagonal")
	_check(Grid.nearby([target], Vector2i(1, 1), Vector2i.RIGHT).is_empty(), "out of reach")
	_check(Grid.nearby([target], Vector2i(2, 1), Vector2i.RIGHT) == target, "adjacent target")
	if GameState.has_item("ITEM-TEST-KEY") or GameState.has_rule("GS-TEST-001", "RULE-01"):
		_check(false, "fresh profile required")
		get_tree().quit(1)
		return
	var story := StoryScene.instantiate()
	add_child(story)
	var controller = story.exploration
	_check(controller.player_cell == Vector2i(2, 8), "spawn")
	_check(not controller.enter_room("missing", Vector2i.ZERO), "reject unknown room")
	_check(not controller.enter_room("receiving", Vector2i.ZERO), "reject blocked spawn")
	_check(controller.enter_room("receiving", Vector2i(5, 1)), "clerk setup")
	_check(controller.interact_nearby(), "NPC interaction")
	_check(controller.enter_room("receiving", Vector2i(12, 1)), "memo setup")
	_check(controller.interact_nearby(), "memo interaction")
	_check(GameState.has_rule("GS-TEST-001", "RULE-01"), "rule shared")
	_check(controller.enter_room("receiving", Vector2i(13, 5)), "door setup")
	_check(controller.interact_nearby(), "door interaction")
	_check(controller.room_id == "storage" and controller.player_cell == Vector2i(2, 5), "destination spawn")
	_check(controller.enter_room("storage", Vector2i(12, 4)), "item setup")
	_check(controller.interact_nearby(), "item pickup")
	_check(GameState.has_item("ITEM-TEST-KEY"), "item shared")
	var count: int = GameState.inventory.size()
	_check(not controller.interact_nearby(), "collected item removed")
	_check(GameState.inventory.size() == count, "no duplicate pickup")
	_check(controller.enter_room("storage", Vector2i(2, 5)), "return door setup")
	_check(controller.interact_nearby() and controller.room_id == "receiving", "return door")
	story.free()
	var redeployed := StoryScene.instantiate()
	add_child(redeployed)
	_check(redeployed.exploration.enter_room("storage", Vector2i(12, 4)), "redeploy setup")
	_check(not redeployed.exploration.interact_nearby(), "no duplicate unique reward on redeployment")
	_check(GameState.inventory.size() == count, "inventory unchanged")
	redeployed.free()
	print("Top-down smoke: %d failure(s)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)

func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + description)
	else:
		print("PASS: " + description)
