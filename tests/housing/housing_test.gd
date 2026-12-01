extends SceneTree
const State = preload("res://core/game_state.gd")
const Services = preload("res://systems/services/employee_services.gd")
const Housing = preload("res://systems/housing/housing_service.gd")
const Layout = preload("res://content/housing/starter_layout.gd")
const Dorm = preload("res://scenes/dorm/starter_dorm.tscn")
const Store = preload("res://core/save_store.gd")
const PATH := "user://housing_test_profile.json"
var failures := 0
var signals := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	if value:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := State.new()
	if not args.has("--test-memory"):
		_check(false, "isolation required")
	elif args.has("check"):
		state._save_path = PATH
		_check(state.load_game(), "reload profile")
		var housing := Housing.new(state)
		var placed := housing.list_placements()
		_check(housing.can_enter() and placed.size() == 1, "entitlement and placement persisted")
		if placed.size() == 1:
			_check(placed[0].cell == Vector2i(4, 3) and placed[0].definition_id == Housing.RADIO, "stable coordinates and definition")
			var before := state.get_transaction_snapshot()
			_check(housing.inspect(placed[0].instance_id, "day-7").get("address") == Housing.ADDRESS, "clue survives reload")
			_check(before == state.get_transaction_snapshot(), "repeat inspection no commit")
		_check(state.employee.money == 105 and state.inventory.size() == 1, "balance and inventory unchanged")
	else:
		if args.has("seed"):
			state._save_path = PATH
			_check(Store.clear(PATH) == OK, "clear isolated profile")
		_exercise(state, args.has("seed"))
	state.free()
	print("Housing: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)

func _exercise(state: State, disk: bool) -> void:
	var housing := Housing.new(state)
	var services := Services.create(state)
	_check(not housing.can_enter() and housing.place("missing", Vector2i(3,3)).error == "access_denied", "unemployed denied")
	var denied = Dorm.instantiate()
	denied.state = state
	root.add_child(denied)
	_check(denied.exploration == null, "denied scene does not expose movement")
	denied.free()
	_check(services.company.join_company().ok, "join company")
	var bought: Dictionary = services.economy.purchase(Housing.RADIO, "company", "housing-radio")
	_check(bought.ok, "buy radio")
	if not bought.ok:
		return
	var id: String = bought.instance_id
	state.state_changed.connect(func(): signals += 1)
	var before := state.get_transaction_snapshot()
	var history := state.history.duplicate(true)
	_check(housing.place("missing", Vector2i(3,3)).error == "not_owned", "unowned denied")
	for bad in [Vector2i(-1,2), Vector2i(0,2), Vector2i(1,1), Vector2i(6,6), Layout.SPAWN]:
		_check(not housing.place(id, bad).ok, "bad cell rejected " + str(bad))
	_check(not housing.place(id, Vector2i(3,3), Vector2i(3,3)).ok, "player collision")
	_check(housing.place(id, Vector2i(3,3), Layout.SPAWN, before.revision - 1).error == "stale_revision", "stale revision denied")
	_check(state.get_transaction_snapshot() == before and state.history == history and signals == 0, "invalid operations no publication")
	_check(housing.place(id, Vector2i(3,3)).ok and signals == 1, "placement one signal")
	_check(housing.place(id, Vector2i(4,3)).error == "already_placed", "no duplicate placement")
	_check(housing.move(id, Vector2i(4,3)).ok, "move")
	var radio := housing.inspect(id, "day-7")
	_check(radio.ok and radio.get("address") == Housing.ADDRESS, "radio discovers fictional address")
	var replay := state.get_transaction_snapshot()
	_check(housing.inspect(id, "day-7").get("text") == radio.get("text") and replay == state.get_transaction_snapshot(), "deterministic and idempotent")
	_check(state.inventory == before.inventory and state.employee == before.employee, "ownership and funds unchanged")
	var dorm = Dorm.instantiate()
	dorm.state = state
	root.add_child(dorm)
	_check(dorm.exploration != null and dorm.exploration.enter_room(Layout.ROOM, Vector2i(3,3)), "real dorm scene loads")
	_check(not dorm.exploration.try_step(Vector2i.RIGHT), "placed radio blocks movement")
	_check(dorm.exploration.interact_nearby(), "radio interaction through exploration")
	dorm.free()
	_check(housing.remove(id).ok and housing.list_placements().is_empty() and state.inventory == before.inventory, "remove leaves ownership")
	_check(housing.place(id, Vector2i(4,3)).ok, "replace existing instance")
	if disk:
		var stable := state.get_transaction_snapshot()
		var events := state.history.duplicate(true)
		var count := signals
		_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(PATH + ".tmp")) == OK, "block staging")
		_check(housing.move(id, Vector2i(5,3)).error == "save_failed", "disk failure surfaced")
		_check(stable == state.get_transaction_snapshot() and events == state.history and signals == count, "disk rollback")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH + ".tmp"))
	else:
		state.update_employee({"status": "INACTIVE"})
		_check(not housing.can_enter() and housing.list_placements().is_empty() and housing.remove(id).error == "access_denied", "revoked access denied")
