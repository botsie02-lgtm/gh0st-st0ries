extends SceneTree
## Run with --script and the mandatory --persistence-test user argument.

const Store = preload("res://core/save_store.gd")
const PATH := Store.TEST_PATH
var state
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--persistence-test"):
		push_error("Refusing to test without --persistence-test.")
		quit(2)
		return
	state = root.get_node_or_null("GameState")
	if state == null:
		push_error("GameState autoload unavailable.")
		quit(2)
		return

	if args.has("seed"):
		_seed()
	elif args.has("check"):
		_check_relaunch()
	elif args.has("suite"):
		_suite()
	else:
		push_error("Specify seed, check or suite.")
		quit(2)
		return
	print("Persistence test: %s failure(s)" % failures)
	quit(0 if failures == 0 else 1)

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + description)

func _seed() -> void:
	_expect(state.reset_local_profile() == OK, "reset test profile")
	state.set_employer("Persistence Test Company")
	state.update_employee({"clearance": 3, "money": 125, "career_note": "first shift"})
	state.add_item("TEST-KEY", "Test Key", {"source_story": "TEST-STORY", "nested": {"found": true}})
	state.discover_rule("TEST-STORY", "RULE-1", "Keep the lights on.")
	state.record_event("test_shift_complete", {"outcome": "escaped"})
	var count: int = state.history.size()
	state.add_item("TEST-KEY", "Duplicate Key")
	state.discover_rule("TEST-STORY", "RULE-1", "Keep the lights on.")
	_expect(state.inventory.size() == 1, "unique reward is idempotent")
	_expect(state.history.size() == count, "duplicate changes add no history")
	state.add_item("TEST-TOKEN", "Token", {"unique": false})
	state.add_item("TEST-TOKEN", "Token", {"unique": false})
	_expect(state.last_save_error == OK, "automatic save succeeded")
	# No explicit save or reload: the check phase runs in another process.

func _check_relaunch() -> void:
	_expect(state.employee.employer == "Persistence Test Company", "employer survived process restart")
	_expect(state.employee.clearance == 3 and state.employee.money == 125, "career numbers survived")
	_expect(state.employee.get("career_note") == "first shift", "extra employee field survived")
	_expect(state.has_item("TEST-KEY"), "unique item survived restart")
	_expect(state.inventory.size() == 3, "unique and repeatable inventory counts survived")
	_expect(state.has_rule("TEST-STORY", "RULE-1"), "rule survived restart")
	if state.has_rule("TEST-STORY", "RULE-1"):
		_expect(state.discoveries["TEST-STORY"]["RULE-1"].text == "Keep the lights on.", "rule text survived")
	if not state.inventory.is_empty():
		_expect(state.inventory[0].metadata.get("nested", {}).get("found", false), "nested metadata survived")
	var found_event := false
	for event in state.history:
		if event.type == "test_shift_complete":
			found_event = event.payload.get("outcome") == "escaped" and event.unix_time > 0
	_expect(found_event, "standalone event and timestamp survived")
	var snapshot := Store.read(PATH)
	_expect(snapshot.status == "ok" and snapshot.get("data", {}).get("schema_version") == Store.VERSION, "versioned JSON written")

func _suite() -> void:
	# Missing and corrupt saves with no backup.
	_expect(Store.clear(PATH) == OK, "clear fixtures")
	_expect(not state.load_game(), "missing save initializes defaults")
	_expect(state.employee.id == "TEST-0001" and state.inventory.is_empty(), "default employee and inventory")
	_expect(state.history.size() == 1, "one initialization event")
	_expect(Store.clear(PATH) == OK, "clear missing-save fixture")
	_write_raw("{broken json")
	_expect(not state.load_game(), "corrupt save initializes defaults")
	_expect(state.discoveries.is_empty() and state.history.size() == 1, "corrupt save has safe defaults")

	# Legacy and incomplete snapshot, including malformed entries.
	_expect(Store.clear(PATH) == OK, "clear corrupt fixture")
	_write_raw(JSON.stringify({
		"employee": {"name": "Legacy", "money": 42, "clearance": "invalid"},
		"inventory": [null, {"id": "OLD"}, {"id": "OLD"}, {"id": 123}],
		"discoveries": {"OLD-STORY": {"OLD-RULE": {"text": "Remember."}, "bad": 4}, "broken": []},
		"history": [{"type": "old_event"}, {"payload": {}}]
	}))
	_expect(state.load_game(), "unversioned snapshot loaded")
	_expect(state.employee.name == "Legacy" and state.employee.id == "TEST-0001", "missing employee fields default")
	_expect(state.employee.money == 42 and state.employee.clearance == 0, "numeric normalization")
	_expect(state.inventory.size() == 1 and state.has_item("OLD"), "invalid and duplicate items removed")
	_expect(state.has_rule("OLD-STORY", "OLD-RULE") and not state.has_rule("OLD-STORY", "bad"), "valid rules retained")
	_expect(state.history.size() == 1, "malformed history skipped")
	state.record_event("legacy_migrated")
	_expect(Store.read(PATH).get("data", {}).get("schema_version") == Store.VERSION, "legacy rewritten on mutation")

	# Corruption recovery must keep the last readable backup, not rotate bad bytes.
	_expect(state.reset_local_profile() == OK, "reset before backup scenario")
	state.add_item("BACKUP-KEY", "Backup Key")
	state.record_event("next_generation")
	_write_raw("[]")
	_expect(state.load_game(), "recover valid backup")
	_expect(state.has_item("BACKUP-KEY"), "backup inventory recovered")
	state.record_event("recovered")
	_expect(Store.read(PATH).status == "ok" and Store.read(PATH + ".bak").status == "ok", "primary repaired, backup retained")
	_expect(Store.remove_if_exists(PATH) == OK, "simulate interrupted rotation")
	_expect(state.load_game() and state.has_item("BACKUP-KEY"), "missing primary recovers backup")

	# Future saves must never be overwritten by an older client.
	_expect(Store.clear(PATH) == OK, "clear backup scenario")
	var future := JSON.stringify({"schema_version": Store.VERSION + 1, "employee": {"name": "Future"}})
	_write_raw(future)
	_expect(not state.load_game(), "unsupported schema uses safe in-memory defaults")
	state.record_event("must_not_overwrite")
	_expect(state.last_save_error != OK, "unsupported profile blocks autosave")
	_expect(FileAccess.get_file_as_string(PATH) == future, "future file preserved byte-for-byte")

	_expect(state.reset_local_profile() == OK, "explicit reset unblocks future profile")
	_expect(state.inventory.is_empty() and state.discoveries.is_empty(), "reset clears progression")
	_expect(not FileAccess.file_exists(PATH + ".bak"), "reset clears previous backup")
	_expect(state.load_game() and state.history.size() == 1, "reset persists clean initialization")
	_expect(Store.clear(PATH) == OK, "remove test artifacts")

func _write_raw(raw: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		_expect(false, "open fixture for writing")
		return
	file.store_string(raw)
	file.close()
