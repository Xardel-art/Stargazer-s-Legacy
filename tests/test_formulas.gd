extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_derived(balance, failed)
	_delta(balance, failed)
	_damage(balance, failed)
	_atb(balance, failed)
	_rps(balance, failed)
	_eml(balance, failed)
	_move(balance, failed)
	_creation(balance, failed)
	_aura(balance, failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.000001


static func _derived(balance: Dictionary, failed: Array) -> void:
	var stats := {"str": 4, "con": 6, "dex": 4, "int": 3, "luk": 3}
	_ok(_near(Formulas.base_atk(stats, balance), 20.0), "base atk", failed)
	_ok(_near(Formulas.base_def(stats, balance), 18.0), "base def", failed)
	_ok(Formulas.max_hp(stats, 4, balance) == 142, "max hp", failed)
	_ok(_near(Formulas.base_spd(stats, balance), 108.0), "base spd", failed)
	_ok(_near(Formulas.base_spell_atk(stats, balance), 17.5), "base spell", failed)
	_ok(Formulas.round_half_away(0.5) == 1, "round 0.5", failed)
	_ok(Formulas.round_half_away(1.5) == 2, "round 1.5", failed)
	_ok(Formulas.round_half_away(2.5) == 3, "round 2.5", failed)
	_ok(Formulas.round_half_away(-0.5) == -1, "round -0.5", failed)
	_ok(Formulas.round_half_away(0.4) == 0, "round 0.4", failed)


static func _delta(balance: Dictionary, failed: Array) -> void:
	_ok(_near(Formulas.delta_multiplier(0.0, balance, false), 1.0), "delta 0", failed)
	_ok(_near(Formulas.delta_multiplier(6.0, balance, false), 2.0), "+6 eml is 2x", failed)
	_ok(_near(Formulas.delta_multiplier(3.0, balance, false), sqrt(2.0)), "+3 eml", failed)
	_ok(_near(Formulas.delta_multiplier(12.0, balance, false), 4.0), "+12 clamp edge", failed)
	_ok(_near(Formulas.delta_multiplier(13.0, balance, false), 4.0), "+13 mortal clamp", failed)
	_ok(_near(Formulas.delta_multiplier(-6.0, balance, false), 0.5), "-6", failed)
	_ok(_near(Formulas.delta_multiplier(-12.0, balance, false), 0.25), "-12 clamp edge", failed)
	_ok(_near(Formulas.delta_multiplier(-13.0, balance, false), 0.25), "-13 mortal clamp", failed)
	_ok(_near(Formulas.delta_multiplier(18.0, balance, false), 4.0), "+18 mortal stays 4", failed)
	_ok(_near(Formulas.delta_multiplier(18.0, balance, true), 8.0), "+18 dragon uncapped", failed)
	_ok(_near(Formulas.delta_multiplier(-18.0, balance, true), 0.125), "-18 dragon uncapped", failed)
	_ok(Formulas.delta_multiplier(13.0, balance, true) > 4.0, "dragon above mortal cap", failed)


static func _damage(balance: Dictionary, failed: Array) -> void:
	var raw := Formulas.raw_damage(20.0, 18.0, balance)
	_ok(_near(raw, 1000.0 / 68.0), "ratio raw", failed)
	_ok(Formulas.final_damage(raw, 1.0, 1.0, 1.0) == 15, "final x1", failed)
	_ok(Formulas.final_damage(raw, 2.0, 1.0, 1.0) == 29, "final x2", failed)
	_ok(Formulas.final_damage(raw, 4.0, 1.0, 1.0) == 59, "final x4", failed)
	_ok(Formulas.final_damage(raw, 0.25, 1.0, 1.0) == 4, "final x0.25", failed)
	_ok(Formulas.final_damage(raw, 8.0, 1.0, 1.0) == 118, "final dragon x8", failed)
	var tiny := Formulas.raw_damage(10.0, 1000.0, balance)
	_ok(Formulas.final_damage(tiny, 0.25, 1.0, 1.0) == 1, "minimum 1", failed)
	var resolved: Dictionary = Formulas.resolve_exchange(0.0, 0.0, 6, raw, balance)
	_ok(_near(float(resolved["delta_eff"]), 6.0), "shift applied once", failed)
	_ok(_near(float(resolved["delta_mult"]), 2.0), "once is 2x not 4x", failed)
	_ok(int(resolved["damage"]) == 29, "once damage", failed)


static func _atb(balance: Dictionary, failed: Array) -> void:
	_ok(_near(Formulas.atb_fill_rate(100.0, 0.0, balance), 100.0), "atb even", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 9.0, balance), 172.0), "atb inside high", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 9.375, balance), 175.0), "atb high edge", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 10.0, balance), 175.0), "atb high clamp", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, -4.375, balance), 65.0), "atb low edge", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, -100.0, balance), 65.0), "atb low clamp", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 0.0, balance, 3.0), 200.0), "atb hard cap", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 0.0, balance, 2.0), 200.0), "atb cap edge", failed)
	_ok(_near(Formulas.atb_fill_rate(100.0, 20.0, balance, 2.0), 200.0), "atb buff and clamp", failed)


static func _rps(balance: Dictionary, failed: Array) -> void:
	var win: Dictionary = Formulas.rps_result("strength", "defence", true, false, balance)
	_ok(int(win["shift"]) == 6 and str(win["rider"]) == "guard_break" and str(win["winner"]) == "attacker", "str beats def", failed)
	var lose: Dictionary = Formulas.rps_result("defence", "strength", true, false, balance)
	_ok(int(lose["shift"]) == -6 and str(lose["rider"]) == "guard_break" and str(lose["winner"]) == "defender", "def loses to str once", failed)
	var weight: Dictionary = Formulas.rps_result("defence", "speed", true, false, balance)
	_ok(int(weight["shift"]) == 6 and str(weight["rider"]) == "virtual_weight_counter", "def beats spd", failed)
	var side: Dictionary = Formulas.rps_result("speed", "strength", true, false, balance)
	_ok(int(side["shift"]) == 6 and str(side["rider"]) == "interrupt_sidestep", "spd beats str", failed)
	var tied: Dictionary = Formulas.rps_result("strength", "strength", true, false, balance)
	_ok(int(tied["shift"]) == 0 and str(tied["rider"]) == "", "mirror is zero", failed)
	var beast: Dictionary = Formulas.rps_result("strength", "defence", false, false, balance)
	_ok(int(beast["shift"]) == 0, "beast ignores rps", failed)
	var art: Dictionary = Formulas.rps_result("strength", "defence", true, true, balance)
	_ok(int(art["shift"]) == 0, "weapon art ignores rps", failed)
	_ok(absi(int(win["shift"])) == int(balance["combat"]["rps_shift"]), "shift matches data", failed)
	_ok(absi(int(win["shift"])) != 12, "not a double swing", failed)


static func _eml(balance: Dictionary, failed: Array) -> void:
	_ok(_near(Formulas.martialist_eml(4, 17.0, 3.0), 3.68), "martialist eml", failed)
	_ok(Formulas.spell_eml(9, 3, balance) == 18, "spell eml", failed)
	_ok(Formulas.mage_level(9, 3) == 12, "mage level display", failed)
	_ok(Formulas.spell_eml(9, 3, balance) != Formulas.mage_level(9, 3), "do not mix mage level into spell eml", failed)
	_ok(Formulas.mage_def_eml(9, 0, balance) == 0, "unwarded def eml", failed)
	_ok(Formulas.mage_def_eml(9, 2, balance) == 15, "warded def eml", failed)
	_ok(Formulas.beast_eml(9) == 9, "beast eml", failed)
	_ok(Formulas.dragon_eml(40) == 40, "dragon eml identity", failed)
	var novice: Dictionary = Formulas.power_tier_bonus("novice", balance)
	var adept: Dictionary = Formulas.power_tier_bonus("adept", balance)
	var advanced: Dictionary = Formulas.power_tier_bonus("advanced", balance)
	var expert: Dictionary = Formulas.power_tier_bonus("expert", balance)
	_ok(bool(novice["ok"]) and int(novice["bonus"]) == 3, "novice", failed)
	_ok(bool(adept["ok"]) and int(adept["bonus"]) == 6, "adept", failed)
	_ok(bool(advanced["ok"]) and int(advanced["bonus"]) == 9, "advanced", failed)
	_ok(not bool(expert["ok"]) and int(expert["bonus"]) == 0, "no expert", failed)
	var spell_hit: Dictionary = Formulas.resolve_exchange(18.0, 12.0, 0, 20.0, balance)
	var mixed: Dictionary = Formulas.resolve_exchange(12.0, 12.0, 0, 20.0, balance)
	_ok(_near(float(spell_hit["delta_eff"]), 6.0), "spell delta uses 18", failed)
	_ok(_near(float(mixed["delta_eff"]), 0.0), "display mage level is a different delta", failed)
	_ok(float(spell_hit["delta_mult"]) > float(mixed["delta_mult"]), "spell eml is the combat value", failed)


static func _move(balance: Dictionary, failed: Array) -> void:
	_ok(int(balance["combat"]["weapon_art_move_bonus"]) == 0, "data move bonus is zero", failed)
	_ok(Formulas.combat_move_tiles("strength", "novice", false, balance) == 3, "base move", failed)
	_ok(Formulas.combat_move_tiles("speed", "novice", false, balance) == 4, "speed novice", failed)
	_ok(Formulas.combat_move_tiles("speed", "adept", false, balance) == 5, "speed adept", failed)
	_ok(Formulas.combat_move_tiles("speed", "advanced", false, balance) == 6, "speed advanced", failed)
	_ok(Formulas.combat_move_tiles("speed", "novice", true, balance) == 4, "weapon art adds zero", failed)
	_ok(Formulas.combat_move_tiles("defence", "adept", true, balance) == 3, "art does not move on defence", failed)
	var edited: Dictionary = balance.duplicate(true)
	edited["combat"]["weapon_art_move_bonus"] = 5
	_ok(Formulas.combat_move_tiles("strength", "novice", true, edited) == 8, "move bonus is data", failed)
	_ok(_near(Formulas.exploration_tiles_per_second(balance), 3.0), "exploration speed", failed)
	_ok(Formulas.clamp_over_tier_spike(0, balance) == 0, "spike zero", failed)
	_ok(Formulas.clamp_over_tier_spike(20, balance) == 20, "spike 20", failed)
	_ok(Formulas.clamp_over_tier_spike(35, balance) == 35, "spike 35", failed)
	_ok(Formulas.clamp_over_tier_spike(10, balance) == 20, "spike floor", failed)
	_ok(Formulas.clamp_over_tier_spike(50, balance) == 35, "spike cap", failed)


static func _creation(balance: Dictionary, failed: Array) -> void:
	_ok(Formulas.creation_valid({"str": 4, "con": 6, "dex": 4, "int": 3, "luk": 3}, balance), "starter legal", failed)
	_ok(Formulas.creation_valid({"str": 10, "con": 6, "dex": 2, "int": 1, "luk": 1}, balance), "max stat legal", failed)
	_ok(not Formulas.creation_valid({"str": 0, "con": 6, "dex": 5, "int": 5, "luk": 4}, balance), "below min", failed)
	_ok(not Formulas.creation_valid({"str": 11, "con": 3, "dex": 2, "int": 2, "luk": 2}, balance), "above create max", failed)
	_ok(not Formulas.creation_valid({"str": 4, "con": 6, "dex": 4, "int": 3, "luk": 2}, balance), "unspent point", failed)


static func _aura(balance: Dictionary, failed: Array) -> void:
	_ok(Formulas.aura_state(0, balance) == "none", "aura 0", failed)
	_ok(Formulas.aura_state(1, balance) == "none", "aura 1", failed)
	_ok(Formulas.aura_state(49, balance) == "none", "aura 49", failed)
	_ok(Formulas.aura_state(50, balance) == "gas", "aura 50", failed)
	_ok(Formulas.aura_state(59, balance) == "gas", "aura 59", failed)
	_ok(Formulas.aura_state(60, balance) == "liquid", "aura 60", failed)
	_ok(Formulas.aura_state(69, balance) == "liquid", "aura 69", failed)
	_ok(Formulas.aura_state(70, balance) == "aura_sword", "aura 70", failed)
	_ok(Formulas.aura_state(79, balance) == "aura_sword", "aura 79", failed)
	_ok(Formulas.aura_state(80, balance) == "aura_sword", "phase1 clamps 80", failed)
	_ok(Formulas.aura_state(100, balance) != "mana_sword", "no phase2 aura name", failed)
