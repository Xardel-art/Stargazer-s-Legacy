extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var zeroth: Dictionary = CombatRules.enter_stance(0, 0, balance)
	_ok(bool(zeroth["ok"]) and int(zeroth["eml"]) == 0 and bool(zeroth["powers_off"]) and not bool(zeroth["overdrive"]), "zeroth", failed)
	_ok(not bool(CombatRules.enter_stance(49, 1, balance)["ok"]), "stance 1 gate", failed)
	_ok(not bool(CombatRules.enter_stance(59, 2, balance)["ok"]), "stance 2 gate", failed)
	_ok(not bool(CombatRules.enter_stance(69, 3, balance)["ok"]), "stance 3 gate", failed)
	_ok(not bool(CombatRules.enter_stance(79, 4, balance)["ok"]), "stance 4 rejected", failed)
	for row in [["pc_stream_50", 50, 1, 6], ["pc_stream_60", 60, 2, 12], ["pc_stream_70", 70, 3, 18]]:
		var doc = JSON.parse_string(FileAccess.get_file_as_string("res://tools/debug_fixtures/%s.json" % row[0]))
		var opened: Dictionary = CombatRules.enter_stance(int(doc["stream_pct"]), int(doc["stance"]), balance)
		_ok(bool(opened["ok"]) and int(opened["eml"]) == int(row[3]), str(row[0]), failed)
	_ok(is_equal_approx(CombatRules.attr_mult("fire", ["fire"], balance), 1.25), "weakness", failed)
	_ok(is_equal_approx(CombatRules.attr_mult("fire", ["wood"], balance), 1.0), "no weakness", failed)
	_ok(CombatRules.move_tiles("speed", "novice", true, balance) == CombatRules.move_tiles("speed", "novice", false, balance), "stance move", failed)
	var combo: Dictionary = CombatRules.combo_eml(18, 9, balance)
	_ok(bool(combo["ok"]) and int(combo["total"]) <= 27, "ceiling", failed)
	_ok(not bool(balance["combat"]["weapon_swap_in_combat_enabled"]), "no weapon swap", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
