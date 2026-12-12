extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(CombatRules.attribute_match("wood", ["wood"], [], false, true), "imbued always", failed)
	_ok(CombatRules.attribute_match("wood", [], [{"attribute_id": "wood"}], true, false), "learned while active", failed)
	_ok(not CombatRules.attribute_match("wood", [], [{"attribute_id": "wood"}], false, false), "learned inactive", failed)
	_ok(not CombatRules.attribute_match("wood", [], [{"attribute_id": "wood"}], true, true), "explore ignores learned", failed)
	var off := Resistance.resistance_points(6, 4, false, 0, 0, balance)
	var on := Resistance.resistance_points(6, 4, CombatRules.attribute_match("wood", [], [{"attribute_id": "fire"}], true, true), 0, 0, balance)
	_ok(off == on and str(Resistance.gap("D2", off, balance)["state"]) == "pressured", "zeroth does not flip explore", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
