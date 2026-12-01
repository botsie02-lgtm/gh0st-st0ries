extends Node
## Run with --test-memory; --integration-test seed/check exercises disk relaunch.

const BOOT := "res://scenes/boot/boot.tscn"
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VN := "res://gameplay/visual_novel/vn_story.tscn"

var _failures := 0
var _integration := false
var _terminal_mode: Window.ContentScaleMode

func _ready() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)


func _button(node: Node, caption: String) -> Button:
	if node is Button:
		var button := node as Button
		if button.text == caption:
			return button
	for child in node.get_children():
		var found := _button(child, caption)
		if found != null:
			return found
	return null


func _contains(node: Node, fragment: String) -> bool:
	if node is Label:
		var label := node as Label
		if label.text.contains(fragment):
			return true
	for child in node.get_children():
		if _contains(child, fragment):
			return true
	return false


func _press(node: Node, caption: String) -> bool:
	var button := _button(node, caption)
	var enabled := is_instance_valid(button) and not button.disabled
	_check(enabled, "Action available: " + caption)
	if enabled:
		button.pressed.emit()
	return enabled


func _finish() -> void:
	print("Terminal smoke failures: %d" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _run() -> void:
	var tree := get_tree()
	# The runner survives scene transitions; the current test scene does not.
	reparent(tree.root)
	var watchdog := tree.create_timer(45.0)
	watchdog.timeout.connect(func() -> void:
		_check(false, "Smoke test timed out")
		_finish()
	)
	var args := OS.get_cmdline_user_args()
	_integration = args.has("--integration-test")
	if _integration and not args.has("seed") and not args.has("check"):
		_check(false, "Specify integration seed or check")
		_finish()
		return
	if _integration and args.has("seed"):
		_check(GameState.reset_local_profile() == OK, "Reset integration-only profile")
	var initial_mode := tree.root.content_scale_mode
	var initial_aspect := tree.root.content_scale_aspect
	var initial_size := tree.root.content_scale_size
	var initial_factor := tree.root.content_scale_factor
	var error := tree.change_scene_to_file(BOOT)
	_check(error == OK, "Boot scene loads")
	if error != OK:
		_finish()
		return
	await tree.scene_changed
	await tree.process_frame
	var terminal := tree.current_scene
	_terminal_mode = tree.root.content_scale_mode
	if _integration and args.has("check"):
		_verify_progression(1)
		_press(terminal, "Inventory")
		_check(_contains(terminal, "Unregistered Brass Key") and _contains(terminal, "Unanswered Call Register Page"), "Restarted terminal shows both items")
		_press(terminal, "Archive")
		_check(_contains(terminal, "RULE-01") and _contains(terminal, "RULE-02"), "Restarted terminal shows both rules")
		await _replay(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		_verify_progression(2)
		_finish()
		return
	_check(_contains(terminal, str(GameState.employee.name)), "Dashboard reflects employee name")
	_check(_contains(terminal, str(GameState.employee.id)), "Dashboard reflects employee ID")
	_press(terminal, "Messages")
	_check(_contains(terminal, "Hazard allowance pending"), "Messages contain corporate notices")
	_press(terminal, "Personnel")
	_check(_contains(terminal, "Employee file"), "Personnel profile opens")

	# History-only changes have no signal in foundation.
	GameState.record_event("ui_smoke_marker", {"note": "Live history refresh marker"})
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	_check(_contains(terminal, "Live history refresh marker"), "Open page refreshes history-only events")
	_press(terminal, "Archive")
	_check(_contains(terminal, "Story activity"), "Archive opens")
	_press(terminal, "Inventory")
	_check(_contains(terminal, "registered item(s)"), "Inventory opens")
	_press(terminal, "Assignments")
	if not ResourceLoader.exists(VN, "PackedScene"):
		var unavailable := _button(terminal, "Not installed")
		_check(is_instance_valid(unavailable) and unavailable.disabled, "Absent VN is visibly disabled")
	else:
		var vn_button := terminal.find_child("DeployVisualNovel", true, false) as Button
		_check(is_instance_valid(vn_button) and not vn_button.disabled, "Installed VN assignment enabled")

	var prior_items := GameState.inventory.size()
	if not _press(terminal, "Deploy to Story"):
		_finish()
		return
	# A successful change immediately clears current_scene; a failure leaves it intact.
	if tree.current_scene == terminal:
		_check(false, "Top-down deployment accepted")
		_finish()
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check(story.scene_file_path == TOP_DOWN, "Top-down assignment routes to existing scene")
	_check(tree.root.content_scale_mode == initial_mode and tree.root.content_scale_aspect == initial_aspect
		and tree.root.content_scale_size == initial_size and is_equal_approx(tree.root.content_scale_factor, initial_factor),
		"Gameplay receives original window scaling")
	if not _explore(story, true):
		_finish()
		return
	_check(GameState.inventory.size() == prior_items + 1, "Story adds persistent inventory entry")
	_check(GameState.has_rule("GS-TEST-001", "RULE-01"), "Story records field rule")
	if not _press(story, "RETURN / ABORT"):
		_finish()
		return
	if tree.current_scene == story:
		_check(false, "Return accepted")
		_finish()
		return
	await tree.scene_changed
	terminal = tree.current_scene
	_check(terminal.scene_file_path == BOOT, "Returns to original boot path")
	_press(terminal, "Inventory")
	_check(_contains(terminal, "Unregistered Brass Key"), "Recovered item is visible")
	_press(terminal, "Inspect record")
	_check(_contains(terminal, "REGISTERED METADATA"), "Item detail opens")
	if not _integration:
		GameState.add_item("UI-SMOKE", "Live refresh test item", {"prototype": true})
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		_check(_contains(terminal, "Live refresh test item"), "Open inventory refreshes on state_changed")
	_press(terminal, "Archive")
	_check(_contains(terminal, "RULE-01"), "Discovered rule is visible")
	_check(_contains(terminal, "Story Completed"), "Story completion is visible")
	_press(terminal, "Personnel")
	_check(_contains(terminal, "Item Acquired"), "Career history reflects acquisition")
	_check(tree.root.content_scale_mode == _terminal_mode, "Terminal scaling restored on return")
	if _integration:
		await _play_vn(tree, initial_mode, initial_aspect, initial_size, initial_factor)
		_verify_progression(1)
	_finish()

func _walk(controller: Node, direction: Vector2i, steps: int) -> bool:
	for i in range(steps):
		if not controller.try_step(direction):
			_check(false, "Walk blocked at step %d" % i)
			return false
	return true


func _explore(story: Node, expect_key: bool) -> bool:
	var controller = story.get("exploration")
	if not is_instance_valid(controller):
		_check(false, "Exploration controller exists")
		return false
	# Follow a walkable path from receiving to bay 03; no reward method calls.
	var reached: bool = _walk(controller, Vector2i.RIGHT, 11) and _walk(controller, Vector2i.UP, 3) and controller.interact_nearby()
	_check(reached and controller.room_id == "storage", "Walk through storage door")
	if not reached:
		return false
	reached = _walk(controller, Vector2i.UP, 1) and _walk(controller, Vector2i.RIGHT, 10)
	_check(reached, "Walk to key")
	if not reached:
		return false
	_check(controller.interact_nearby() == expect_key, "Unique key pickup availability")
	_check(GameState.has_item("ITEM-TEST-KEY") and GameState.has_rule("GS-TEST-001", "RULE-01"), "Shared storage rewards")
	return true


func _deploy_named(terminal: Node, button_name: String) -> bool:
	_press(terminal, "Assignments")
	var button := terminal.find_child(button_name, true, false) as Button
	var enabled := is_instance_valid(button) and not button.disabled
	_check(enabled, "Deploy " + button_name)
	if enabled:
		button.pressed.emit()
	return enabled


func _check_scale(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	_check(tree.root.content_scale_mode == mode and tree.root.content_scale_aspect == aspect
		and tree.root.content_scale_size == size and is_equal_approx(tree.root.content_scale_factor, factor),
		"Story receives gameplay scaling")


func _play_vn(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	var terminal := tree.current_scene
	if not _deploy_named(terminal, "DeployVisualNovel") or tree.current_scene == terminal:
		_check(false, "VN transition accepted")
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check(story.scene_file_path == VN, "VN scene deployed")
	_check_scale(tree, mode, aspect, size, factor)
	if not _press(story, "CONTINUE  >") or not _press(story, "Investigate the line."):
		return
	if not _press(story, "Open the cabinet with the unregistered brass key."):
		return
	if not _press(story, "CONTINUE  >") or not _press(story, "FILE REPORT"):
		return
	_check(_contains(story, "CABINET_OPENED"), "Alternate ending report filed")
	if not _press(story, "RETURN TO EMPLOYEE TERMINAL") or tree.current_scene == story:
		_check(false, "VN return accepted")
		return
	await tree.scene_changed
	_check(tree.current_scene.scene_file_path == BOOT, "VN returns to terminal")
	_check(tree.root.content_scale_mode == _terminal_mode, "Terminal scale restored after VN")
	_press(tree.current_scene, "Inventory")
	_check(_contains(tree.current_scene, "Unanswered Call Register Page"), "VN reward visible in terminal")
	_press(tree.current_scene, "Archive")
	_check(_contains(tree.current_scene, "RULE-02"), "VN discovery visible in terminal")


func _replay(tree: SceneTree, mode: int, aspect: int, size: Vector2i, factor: float) -> void:
	var terminal := tree.current_scene
	if not _deploy_named(terminal, "DeployTopDown") or tree.current_scene == terminal:
		_check(false, "Replay storage deployment accepted")
		return
	await tree.scene_changed
	var story := tree.current_scene
	_check_scale(tree, mode, aspect, size, factor)
	if not _explore(story, false):
		return
	if not _press(story, "RETURN / ABORT") or tree.current_scene == story:
		_check(false, "Replay return accepted")
		return
	await tree.scene_changed
	await _play_vn(tree, mode, aspect, size, factor)


func _verify_progression(expected_runs: int) -> void:
	for item_id in ["ITEM-TEST-KEY", "ITEM-TEST-CALL-REGISTER"]:
		var count := 0
		for item in GameState.inventory:
			if item.id == item_id:
				count += 1
		_check(count == 1, "Exactly one " + item_id)
	_check(GameState.has_rule("GS-TEST-001", "RULE-01"), "Storage rule retained")
	_check(GameState.has_rule("GS-TEST-002", "RULE-02"), "VN rule retained")
	for story_id in ["GS-TEST-001", "GS-TEST-002"]:
		var deployed := 0
		var completed := 0
		var discoveries := 0
		for event in GameState.history:
			if event.payload.get("story_id") != story_id:
				continue
			match event.type:
				"story_deployed":
					deployed += 1
				"story_completed":
					if event.payload.get("outcome") == ("recovered" if story_id == "GS-TEST-001" else "cabinet_opened"):
						completed += 1
				"rule_discovered":
					discoveries += 1
		_check(deployed == expected_runs and completed == expected_runs, "Deployment and outcome history: " + story_id)
		_check(discoveries == 1, "One discovery event: " + story_id)
	_check(GameState.last_save_error == OK, "Progression autosave succeeded")
