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
	for contract in [
		"test_schema_and_refs",
		"test_no_mp_steam",
		"test_lore_denylist",
		"test_phase1_whitelist",
		"test_walk_cap_and_tick",
		"test_mage_budget_and_burst",
		"test_mana_reversal",
		"test_zeroth_and_stances",
		"test_active_effects_and_pills",
		"test_attribute_match",
		"test_breakthrough_flow",
		"test_stream_shrine_machine",
		"test_economy_defeat_extract",
		"test_save_roundtrip_migration",
		"test_world_hud_stealth",
		"test_creation_cameo",
		"test_runtime_scene",
		"test_status_window",
		"test_combat_reach",
		"test_plants",
		"test_m7_combat",
		"test_m7_turns",
		"test_m7_playthrough",
		"test_aquarius",
		"test_npc_schedules",
		"test_mastery",
		"test_methods_retaliation",
		"test_immersion_skills",
		"test_prologue",
		"test_quest_log",
		"test_morrowind_dialogue",
		"test_ui_portraits_typewriter",
		"test_prologue_playthrough",
		"test_qa_pass2",
		"test_qa_pass3",
		"test_qa_pass4",
		"test_playtest_overhaul",
		"test_playtest_ux",
		"test_cast_chibi",
	]:
		_run(contract, load("res://tests/contracts/%s.gd" % contract), balance, failures)
	if failures.is_empty():
		print("M1 tests passed")
		print("M4 tests passed")
		print("M5 tests passed")
		print("M6 tests passed")
		print("M7 tests passed")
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
