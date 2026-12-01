extends Node
## Run in an isolated foundation session. This intentionally collects a test item.

const BOOT := "res://scenes/boot/boot.tscn"
const TOP_DOWN := "res://gameplay/top_down/test_story.tscn"
const VN := "res://gameplay/visual_novel/vn_story.tscn"

var _failures := 0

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
	var watchdog := tree.create_timer(20.0)
	watchdog.timeout.connect(func() -> void:
		_check(false, "Smoke test timed out")
		_finish()
	)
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
	if not story.has_method("_collect_artifact"):
		_check(false, "Foundation objective available")
		_finish()
		return
	story.call("_collect_artifact")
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
	_finish()
