extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(Resistance.resistance_points(6, 4, false, 0, 0, balance) == 1, "con6 lv4 is R1", failed)
	var safe: Dictionary = Resistance.gap("D1", 1, balance)
	_ok(int(safe["delta"]) == 0 and str(safe["state"]) == "safe", "5A safe", failed)
	_ok(int(safe["strain_per_turn"]) == 0 and bool(safe["decay_applies"]), "safe decay on", failed)
	var pressed: Dictionary = Resistance.gap("D2", 1, balance)
	_ok(int(pressed["delta"]) == 1 and str(pressed["state"]) == "pressured", "5B pressured", failed)
	_ok(int(pressed["strain_per_turn"]) == 8 and not bool(pressed["decay_applies"]), "pressured +8 no decay", failed)
	_ok(Resistance.resistance_points(6, 4, false, 1, 0, balance) == 2, "tonic makes R2", failed)
	_ok(str(Resistance.gap("D2", 2, balance)["state"]) == "safe", "tonic makes 5B safe", failed)
	_ok(Resistance.resistance_points(6, 4, false, 0, 1, balance) == 2, "adapt makes R2", failed)
	_ok(Resistance.resistance_points(3, 4, false, 0, 0, balance) == 0, "glass cannon R0", failed)
	var glass_a: Dictionary = Resistance.gap("D1", 0, balance)
	var glass_b: Dictionary = Resistance.gap("D2", 0, balance)
	_ok(str(glass_a["state"]) == "pressured" and int(glass_a["strain_per_turn"]) == 8, "glass 5A", failed)
	_ok(str(glass_b["state"]) == "harsh" and int(glass_b["strain_per_turn"]) == 20, "glass 5B", failed)
	_ok(_near(float(glass_b["chip_frac"]), 0.01) and not bool(glass_b["rapid_rot"]), "harsh chip", failed)
	var lethal: Dictionary = Resistance.gap("D3", 0, balance)
	_ok(str(lethal["state"]) == "lethal" and int(lethal["strain_per_turn"]) == 35 and bool(lethal["rapid_rot"]), "d3 lethal", failed)
	_ok(_near(float(lethal["chip_frac"]), 0.01), "lethal still chips", failed)
	_ok(str(Resistance.gap("D4", 1, balance)["state"]) == "lethal", "d4 vs R1", failed)
	_ok(Resistance.resistance_points(7, 0, false, 0, 0, balance) == 1, "con 7 floors to 1", failed)
	_ok(Resistance.resistance_points(8, 0, false, 0, 0, balance) == 2, "con 8 floors to 2", failed)
	_ok(Resistance.resistance_points(3, 0, false, 0, 0, balance) == 0, "con 3 floors to 0", failed)
	_ok(Resistance.resistance_points(4, 0, false, 0, 0, balance) == 1, "con 4 floors to 1", failed)
	_ok(Resistance.resistance_points(0, 9, false, 0, 0, balance) == 0, "ml 9 floors to 0", failed)
	_ok(Resistance.resistance_points(0, 10, false, 0, 0, balance) == 1, "ml 10 floors to 1", failed)
	_ok(Resistance.resistance_points(0, 19, false, 0, 0, balance) == 1, "ml 19 floors to 1", failed)
	_ok(Resistance.resistance_points(6, 4, true, 2, 1, balance) == 5, "match pill adapt", failed)
	_ok(Resistance.resistance_points(6, 4, true, 3, 1, balance) == 5, "pill clamps at 2", failed)
	var road: Dictionary = Resistance.gap("D0", 5, balance)
	_ok(int(road["delta"]) == -5 and str(road["state"]) == "safe" and int(road["strain_per_turn"]) == 0, "negative delta is safe", failed)
	_ok(bool(road["decay_applies"]) and not bool(road["rapid_rot"]), "road decay", failed)
	_ok(Resistance.density_rank("D0", balance) == 0, "D0", failed)
	_ok(Resistance.density_rank("D1", balance) == 1, "D1", failed)
	_ok(Resistance.density_rank("D2", balance) == 2, "D2", failed)
	_ok(Resistance.density_rank("D3", balance) == 3, "D3", failed)
	_ok(Resistance.density_rank("D4", balance) == 4, "D4", failed)
	_ok(str(balance["cluster"]["earth_cosign"]) == "signed_2026-12-12", "earth cosign signed", failed)
	_ok(bool(balance["cluster"]["decay_while_pressured_or_worse"]) == false, "decay flag", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)


static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.000001
