extends SceneTree

const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const PATH := Store.TRANSACTION_TEST_PATH
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--transaction-test"):
		var state := root.get_node("GameState") as State
		if args.has("seed"):
			_seed(state)
		elif args.has("check"):
			_check_disk(state)
		else:
			_check(false, "missing disk phase")
	elif args.has("--test-memory"):
		var state := State.new()
		_memory(state)
		state.free()
	else:
		_check(false, "explicit isolation argument required")
	print("Transactions (%s): %d failure(s)" % ["seed" if args.has("seed") else ("check" if args.has("check") else "memory"), failures])
	quit(0 if failures == 0 else 1)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func _signal() -> void:
	signals += 1

func _memory(state: State) -> void:
	state.state_changed.connect(_signal)
	var initial: Dictionary = state.get_transaction_snapshot()
	initial.employee.money = 150
	initial.extensions = {"company": {"joined": true}, "unknown": {"nested": [1]}}
	var result: Dictionary = state.commit_transaction(initial.revision, {"employee": initial.employee, "extensions": initial.extensions}, "fixture_joined")
	_check(result.ok and result.revision == initial.revision + 1, "multi-section commit")
	_check(state.employee.money == 150 and state.extensions.company.joined, "publish candidate")
	_check(state.history.size() == 1 and signals == 1, "one event and one signal")
	initial.employee.money = 0
	initial.extensions.unknown.nested.append(2)
	_check(state.employee.money == 150 and state.extensions.unknown.nested == [1], "patch alias isolated")
	var snap: Dictionary = state.get_transaction_snapshot()
	snap.extensions.unknown.nested.append(3)
	_check(state.extensions.unknown.nested == [1], "snapshot alias isolated")
	snap.employee.money = 125
	var id: String = state.new_item_instance_id()
	snap.inventory.append({"id": "FIXTURE", "name": "Fixture", "metadata": {}, "instance_id": id})
	result = state.commit_transaction(snap.revision, {"employee": snap.employee, "inventory": snap.inventory, "extensions": {"economy": {"receipt": id}}}, "fixture_purchase")
	_check(result.ok and state.has_item("FIXTURE") and state.extensions.has("company"), "purchase and preserve namespaces")
	_check(state.history.size() == 2 and signals == 2, "one purchase event and signal")
	var before: Dictionary = state.get_transaction_snapshot()
	var old_history: Array = state.history.duplicate(true)
	result = state.commit_transaction(snap.revision, {}, "stale")
	_check(not result.ok and result.error == "stale_revision", "stale revision rejected")
	for bad_money in [-1, 1.5, 1.0, "50", true]:
		var bad: Dictionary = before.employee.duplicate(true)
		bad.money = bad_money
		_check(not state.commit_transaction(before.revision, {"employee": bad}, "bad_money").ok, "invalid money")
	var duplicate: Array = before.inventory.duplicate(true)
	duplicate.append({"id": "OTHER", "name": "Other", "metadata": {}, "instance_id": id})
	_check(not state.commit_transaction(before.revision, {"inventory": duplicate}, "duplicate").ok, "duplicate instance ID")
	_check(not state.commit_transaction(before.revision, {"extensions": {"bad": []}}, "bad_namespace").ok, "namespace type")
	_check(not state.commit_transaction(before.revision, {"extensions": {"bad": {"vector": Vector2.ONE}}}, "bad_json").ok, "non-JSON")
	_check(not state.commit_transaction(before.revision, {"history": []}, "bad_key").ok, "reserved patch key")
	_check(not state.commit_transaction(before.revision, {}, "").ok, "empty event")
	_check(state.get_transaction_snapshot() == before and state.history == old_history and signals == 2, "all rejected changes leave state unchanged")
	state.add_item("REPEAT", "Repeat", {"unique": false})
	state.add_item("REPEAT", "Repeat", {"unique": false})
	_check(state.inventory[1].instance_id != state.inventory[2].instance_id, "repeatable instances distinct")
	var latest: int = state.revision
	state.discover_rule("STORY", "RULE", "Text")
	state.record_event("legacy_event")
	state.set_employer("Employer")
	state.update_employee({"money": 100})
	_check(state.revision == latest + 4, "legacy methods advance revision")
	latest = state.revision
	state.add_item("FIXTURE", "Duplicate")
	state.discover_rule("STORY", "RULE", "Text")
	_check(state.revision == latest, "legacy duplicate no-op")

func _seed(state: State) -> void:
	_check(Store.clear(PATH) == OK, "clear isolated profile")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		_check(false, "open legacy fixture")
		return
	file.store_string(JSON.stringify({"schema_version": 1, "employee": {"money": 100, "name": "Migrated"}, "inventory": [{"id": "OLD", "name": "Old", "metadata": {}}, {"id": "TOKEN", "name": "Token", "metadata": {"unique": false}}, {"id": "TOKEN", "name": "Token", "metadata": {"unique": false}}], "discoveries": {"STORY": {"RULE": {"text": "Old rule", "verified": true}}}, "history": [{"type": "old_event", "payload": {}, "unix_time": 1}], "extensions": {"future_module": {"marker": "keep"}}}))
	file.close()
	_check(state.load_game(), "schema 1 migration")
	_check(state.inventory.size() == 3 and state.history.size() == 1 and state.has_rule("STORY", "RULE"), "legacy data retained")
	var snapshot: Dictionary = state.get_transaction_snapshot()
	var ids: Array = []
	for item in snapshot.inventory:
		ids.append(item.instance_id)
	_check(ids.size() == 3 and ids[1] != ids[2], "migration IDs unique")
	snapshot.employee.money = 75
	# Also verify a newly acquired instance survives, not just migrated IDs.
	var new_id := state.new_item_instance_id()
	snapshot.inventory.append({"id": "NEW", "name": "New item", "metadata": {}, "instance_id": new_id})
	ids.append(new_id)
	state.state_changed.connect(_signal)
	var result: Dictionary = state.commit_transaction(snapshot.revision, {"employee": snapshot.employee, "inventory": snapshot.inventory, "extensions": {"economy": {"ids": ids}}}, "fixture_committed")
	_check(result.ok and state.history.size() == 2 and signals == 1 and result.revision == snapshot.revision + 1, "disk transaction emits exactly one event and signal")
	_check(state.inventory.size() == 4 and state.has_item("NEW"), "new instance committed")
	_check(Store.read(PATH).get("data", {}).get("schema_version") == 2, "schema 2 on disk")

func _check_disk(state: State) -> void:
	_check(state.employee.name == "Migrated" and state.employee.money == 75, "disk balance retained")
	_check(state.extensions.get("future_module", {}).get("marker") == "keep", "unknown namespace retained")
	var ids: Array = []
	for item in state.inventory:
		ids.append(item.instance_id)
	_check(ids.size() == 4 and ids == state.extensions.get("economy", {}).get("ids", []), "migrated and new IDs stable after restart")
	_check(state.history.size() == 2 and state.has_rule("STORY", "RULE"), "history and discoveries retained")
	var before: Dictionary = state.get_transaction_snapshot()
	var old_history: Array = state.history.duplicate(true)
	var old_bytes := FileAccess.get_file_as_string(PATH)
	# A directory at the staging pathname prevents FileAccess.open(WRITE).
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "inject staging failure")
	state.state_changed.connect(_signal)
	var next_employee: Dictionary = before.employee.duplicate(true)
	next_employee.money = 5
	var next_inventory: Array = before.inventory.duplicate(true)
	next_inventory.append({"id": "ROLLBACK", "name": "Rollback item", "metadata": {}, "instance_id": state.new_item_instance_id()})
	var patch := {"employee": next_employee, "inventory": next_inventory, "extensions": {"economy": {"changed": true}, "company": {"joined": true}}, "discoveries": {"OTHER": {"RULE": {"text": "Rollback", "verified": true}}}}
	var result: Dictionary = state.commit_transaction(before.revision, patch, "must_fail")
	_check(not result.ok and result.error == "save_failed", "disk write failure surfaced")
	_check(state.get_transaction_snapshot() == before and state.history == old_history and signals == 0, "failed disk commit rolls back")
	_check(FileAccess.get_file_as_string(PATH) == old_bytes, "prior primary unchanged")
	_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "remove failure fixture")
	_check(state.commit_transaction(before.revision, patch, "retry").ok, "retry succeeds")
	_check(state.employee.money == 5 and state.has_item("ROLLBACK") and state.extensions.company.joined and state.has_rule("OTHER", "RULE"), "retry publishes all sections")
	_check(state.extensions.future_module.marker == "keep" and state.history.size() == old_history.size() + 1 and signals == 1, "retry preserves namespace and emits one event/signal")
	_check(state.load_game(), "reload successful transaction")
	_check(not state.commit_transaction(before.revision + 1, {}, "stale_after_reload").ok, "in-process reload invalidates prior revision")
	_check(state.reset_local_profile() == OK and state.extensions.is_empty(), "reset extensions")
	_check(Store.clear(PATH) == OK, "cleanup isolated files")
