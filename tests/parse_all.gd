extends SceneTree
## Load and compile every GDScript with project autoloads registered.
var failures := 0
var checked := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for directory in ["core", "systems", "gameplay", "scenes", "ui", "tests"]:
		_scan("res://" + directory)
	print("GDScript parsing: %d checked, %d failures" % [checked, failures])
	quit(0 if failures == 0 and checked > 0 else 1)

func _scan(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		failures += 1
		push_error("Cannot scan " + path)
		return
	for directory in dir.get_directories():
		_scan(path.path_join(directory))
	for file in dir.get_files():
		if file.get_extension() != "gd":
			continue
		var script_path := path.path_join(file)
		var script := ResourceLoader.load(script_path, "GDScript") as GDScript
		checked += 1
		if script == null or not script.can_instantiate():
			failures += 1
			push_error("Cannot compile " + script_path)
		else:
			print("PARSED: " + script_path)
