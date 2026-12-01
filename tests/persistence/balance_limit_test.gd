extends SceneTree
const State = preload("res://core/game_state.gd")
const Store = preload("res://core/save_store.gd")
const Company = preload("res://systems/companies/company_service.gd")
const PATH := "user://balance_limit_test_profile.json"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var state := State.new()
	state._save_path = PATH
	if not args.has("--test-memory"):
		_check(false, "explicit isolation required")
	elif args.has("seed"):
		_check(Store.clear(PATH) == OK, "clear isolated balance profile")
		state.update_employee({"money": State.MAX_SAFE_INT})
		_check(state.employee.money == State.MAX_SAFE_INT and state.employee.money is int, "exact maximum published")
		_check(FileAccess.file_exists(PATH), "maximum saved")
	elif args.has("check"):
		_check(state.load_game(), "maximum loaded in separate process")
		_check(state.employee.money is int and state.employee.money == State.MAX_SAFE_INT, "maximum integer balance disk round-trip")
		var before := state.get_transaction_snapshot()
		var history := state.history.duplicate(true)
		var bytes := FileAccess.get_file_as_string(PATH)
		var company := Company.new(state)
		_check(company.join_company().get("error") == "balance_limit", "overflow denied after restart")
		_check(state.get_transaction_snapshot() == before and state.history == history and FileAccess.get_file_as_string(PATH) == bytes, "overflow denial unchanged")
		_check(Store.clear(PATH) == OK, "clear fixture")
	else:
		_check(false, "explicit phase required")
	state.free()
	print("Balance limit (%s): %d failure(s)" % ["seed" if args.has("seed") else "check", failures])
	quit(0 if failures == 0 else 1)
