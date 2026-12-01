extends SceneTree
## Run with --headless --path . --script res://gameplay/visual_novel/tests/test_vn_runtime.gd

const Runtime = preload("res://gameplay/visual_novel/vn_runtime.gd")
const State = preload("res://core/game_state.gd")
const STORY_PATH := "res://gameplay/visual_novel/stories/unanswered_call.json"
const STORY := "GS-TEST-002"
const KEY := "ITEM-TEST-KEY"
const PAGE := "ITEM-TEST-CALL-REGISTER"

var _failures := 0


func _initialize() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
	if not data is Dictionary:
		_check(false, "Story JSON loads")
		quit(1)
		return
	var state := State.new()
	var run := Runtime.new()

	_check(run.start(data, state), "start")
	_check(run.advance(), "arrive at first choice")
	_check(not run.advance(), "cannot skip a choice")
	_check(not run.choose(-1) and not run.choose(99), "invalid choices rejected")
	_check(run.choose(1), "investigate")
	_check(run.flags().get("investigated", false), "flag set")
	_check(run.available_choices().size() == 1, "no key: trace only")
	_check(run.choose(0), "trace")
	_check(run.advance(), "trace ending")
	_check(run.advance() and run.is_finished(), "file trace report")
	_check(state.has_rule(STORY, "RULE-03"), "trace discovery persisted")
	_check(_last_outcome(state) == "line_traced", "trace outcome")

	state.add_item(KEY, "Unregistered Brass Key")
	_check(run.start(data, state) and run.advance() and run.choose(1), "replay with key")
	_check(run.available_choices().size() == 2, "key unlocks alternate")
	_check(run.choose(0), "use key")
	_check(run.flags().get("used_key", false), "key flag")
	_check(run.advance(), "key ending")
	_check(not state.has_item(PAGE), "reward not granted before report")
	_check(run.advance(), "file key report")
	_check(state.has_item(KEY), "key not consumed")
	_check(state.has_item(PAGE) and state.has_rule(STORY, "RULE-02"), "key rewards")
	_check(_last_outcome(state) == "cabinet_opened", "key outcome")
	var event_count: int = state.history.size()
	_check(not run.advance() and not run.choose(0), "finished run locked")
	run.abandon()
	_check(state.history.size() == event_count, "no duplicate completion or abandonment")

	_check(run.start(data, state) and run.advance() and run.choose(1) and run.choose(0), "replay key route")
	_check(run.advance() and run.advance(), "complete replay")
	_check(state.inventory.size() == 2, "evidence not duplicated")
	_check(_count_events(state, "rule_discovered", "RULE-02") == 1, "rule not duplicated")

	_check(run.start(data, state) and run.advance() and run.choose(0), "answer route")
	_check(run.advance(), "answer ending")
	run.abandon()
	run.abandon()
	_check(not run.advance() and not state.has_rule(STORY, "RULE-01"), "abort grants nothing")
	_check(_count_events(state, "story_abandoned") == 1, "single abort")

	_check(run.start(data, state) and run.advance() and run.choose(0), "answer again")
	_check(run.advance() and run.advance(), "file answer report")
	_check(state.has_rule(STORY, "RULE-01") and _last_outcome(state) == "answered", "answer result")

	event_count = state.inventory.size()
	_check(run.start(data, state) and run.advance() and run.choose(2), "ignore route")
	_check(run.advance() and run.advance(), "file ignore report")
	_check(_last_outcome(state) == "unanswered" and state.inventory.size() == event_count, "ignore outcome no item")

	var broken: Dictionary = data.duplicate(true)
	broken["nodes"]["arrival"]["next"] = "missing"
	_check(not Runtime.new().start(broken, state), "reject dangling target")
	state.free()
	print("VN runtime checks finished: %d failures" % _failures)
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)


func _last_outcome(state: State) -> String:
	for index in range(state.history.size() - 1, -1, -1):
		var event: Dictionary = state.history[index]
		if event["type"] == "story_completed":
			return str(event["payload"].get("outcome", ""))
	return ""


func _count_events(state: State, kind: String, rule: String = "") -> int:
	var count := 0
	for event in state.history:
		if event["type"] == kind and (rule.is_empty() or event["payload"].get("rule_id") == rule):
			count += 1
	return count
