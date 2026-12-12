extends SceneTree

## Headless Milestone 1 suite.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tests/run_tests.gd


func _initialize() -> void:
	var balance := _load_json("res://data/balance.json")
	var failures: Array = []
	_run("formulas", preload("res://tests/test_formulas.gd"), balance, failures)
	_run("resistance", preload("res://tests/test_resistance.gd"), balance, failures)
	_run("strain_void_walls", preload("res://tests/test_strain_void_walls.gd"), balance, failures)
	_run("presentation", preload("res://tests/test_presentation.gd"), balance, failures)
	_run("shell", preload("res://tests/test_shell.gd"), balance, failures)
	_run("milestone2", preload("res://tests/test_milestone2.gd"), balance, failures)
	_run("milestone3", preload("res://tests/test_milestone3.gd"), balance, failures)
	if failures.is_empty():
		print("tests passed")
		quit(0)
	else:
		print("tests failed: %d" % failures.size())
		for item in failures:
			print(" - ", item)
		quit(1)


func _run(name: String, script: GDScript, balance: Dictionary, failures: Array) -> void:
	var ready := false
	for method in script.get_script_method_list():
		if str(method["name"]) == "run":
			ready = true
	if not ready:
		failures.append("%s: script has no run()" % name)
		return
	var found: Array = script.run(balance)
	for item in found:
		failures.append("%s: %s" % [name, item])


func _load_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
