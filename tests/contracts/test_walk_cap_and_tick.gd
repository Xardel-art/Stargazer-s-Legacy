extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(int(balance["cluster"]["exploration_tick_seconds"]) == 6, "tick 6", failed)
	for density in ["D1", "D2", "D3"]:
		var resist := 0 if density != "D1" else 0
		var gap: Dictionary = Resistance.gap(density, resist, balance)
		var stepped: Dictionary = EffectRules.explore_tick(70, gap, 20, 100, balance)
		_ok(int(stepped["strain"]) <= 75, "cap %s" % density, failed)
	var lethal: Dictionary = Resistance.gap("D3", 0, balance)
	var cursor := 0
	for _i in 8:
		cursor = int(EffectRules.explore_tick(cursor, lethal, 10, 100, balance)["strain"])
	_ok(cursor == 75, "lethal stacks to 75", failed)
	_ok(EffectRules.combat_strain(70, 30, balance) == 100, "combat reaches 100", failed)
	var chipped: Dictionary = EffectRules.explore_tick(0, lethal, 1, 80, balance)
	_ok(int(chipped["hp"]) == 1, "chip floor", failed)
	for trait_id in ["trait_far_sight", "trait_forged_body", "trait_mana_reader", "trait_wanderer"]:
		var con := EffectRules.trait_con(6, trait_id)
		_ok(con == 6, "con untouched", failed)
		_ok(Resistance.resistance_points(con, 4, false, 0, 0, balance) == 1, "R1 %s" % trait_id, failed)
	_ok(not bool(balance["heritage_traits"]["forged_body"]["touches_raw_con"]), "forged flag", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
