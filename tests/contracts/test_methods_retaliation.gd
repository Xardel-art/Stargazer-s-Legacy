extends RefCounted

## Known Method passives, Main Method switching, and the Retaliation state machine.


static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_methods(failed)
	_retaliation(balance, failed)
	return failed


static func _methods(failed: Array) -> void:
	var pc := {
		"known_methods": ["method_basic_sword", "method_twin_fang", "method_long_spear"],
		"main_method_id": "method_basic_sword",
		"methods": {"equipped_id": "method_basic_sword", "learned": []},
		"stats": {"str": 6, "con": 6, "dex": 6, "int": 5, "luk": 5},
	}
	var bonus := M7Methods.bonuses(pc)
	# Passives: sword +1 atk, fang +1% crit, spear +1 def. Main sword adds +3 atk.
	_ok(is_equal_approx(float(bonus["atk"]), 4.0), "passive plus main atk", failed)
	_ok(is_equal_approx(float(bonus["def"]), 1.0), "spear passive def while inactive", failed)
	_ok(is_equal_approx(float(bonus["crit"]), 0.01), "fang passive crit while inactive", failed)
	_ok(M7Methods.set_main(pc, "method_twin_fang"), "switch main", failed)
	var switched := M7Methods.bonuses(pc)
	_ok(is_equal_approx(float(switched["atk"]), 1.0), "sword passive remains after switch", failed)
	_ok(is_equal_approx(float(switched["crit"]), 0.04), "fang main crit stacks", failed)
	_ok(int(M7Data.method("method_twin_fang").get("hits", 0)) == 2, "fang keeps active hits", failed)
	_ok(M7Methods.main_id(pc) == "method_twin_fang", "main id updated", failed)


static func _retaliation(balance: Dictionary, failed: Array) -> void:
	var fight := AtbFight.new()
	fight.setup_encounter("enc_situla_wolf", _pc(), balance)
	var player: Dictionary = fight.units[0]
	_ok(int(player["retaliation"]) == 0 and not bool(player["retaliation_5_locked"]), "starts empty", failed)
	for _i in 5:
		fight._gain_retaliation(player)
	_ok(int(player["retaliation"]) == 5, "caps at 5", failed)
	fight._gain_retaliation(player)
	_ok(int(player["retaliation"]) == 5, "stays at 5", failed)
	player["attacked_turn"] = false
	fight._decay_retaliation(player)
	_ok(int(player["retaliation"]) == 4 and bool(player["retaliation_5_locked"]), "decay locks 5", failed)
	fight._gain_retaliation(player)
	_ok(int(player["retaliation"]) == 4, "locked stays at 4", failed)
	_ok(is_equal_approx(fight._spend_retaliation(player), 1.5), "attack at 4 is 1.5x", failed)
	_ok(int(player["retaliation"]) == 0 and not bool(player["retaliation_5_locked"]), "spend clears lock", failed)
	for _j in 5:
		fight._gain_retaliation(player)
	_ok(int(player["retaliation"]) == 5, "5 reachable after spend", failed)
	_ok(is_equal_approx(fight._spend_retaliation(player), 3.0), "attack at 5 is 3.0x", failed)
	_ok(int(player["retaliation"]) == 0, "spend at 5 resets", failed)
	player["retaliation"] = 4
	_ok(is_equal_approx(M7Formulas.retaliation_mult(4), 1.5), "formula 4", failed)
	_ok(is_equal_approx(M7Formulas.retaliation_mult(5), 3.0), "formula 5", failed)


static func _pc() -> Dictionary:
	return {
		"stats": {"str": 6, "con": 6, "dex": 6, "int": 5, "luk": 5},
		"hp": 120,
		"mana": {"level": 4, "circle": 0},
		"cores": M7Cores.fresh(4),
	}


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
