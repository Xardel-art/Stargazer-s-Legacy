extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	var state := CombatRules.fresh_reversal()
	var c1: Dictionary = CombatRules.mana_reversal(state, 1, "ward_break", "w1", 40, 100, 0, balance)
	_ok(not bool(c1["triggered"]) and int(c1["hp"]) == 40, "c1 immune", failed)
	var dot: Dictionary = CombatRules.mana_reversal(state, 3, CombatRules.classify_hit(30, 100, "dot"), "d1", 40, 100, 0, balance)
	_ok(not bool(dot["triggered"]), "dot ignored", failed)
	var small: Dictionary = CombatRules.mana_reversal(state, 3, CombatRules.classify_hit(10, 100, "hit"), "s1", 40, 100, 0, balance)
	_ok(not bool(small["triggered"]), "small hit ignored", failed)
	var big: Dictionary = CombatRules.mana_reversal(state, 2, CombatRules.classify_hit(15, 100, "hit"), "b1", 40, 100, 0, balance)
	_ok(bool(big["triggered"]) and int(big["hp"]) == 35 and int(big["strain"]) == 15, "c2 5 percent", failed)
	var again: Dictionary = CombatRules.mana_reversal(state, 2, "ward_break", "b1", 35, 100, 15, balance)
	_ok(not bool(again["triggered"]) and int(again["hp"]) == 35, "once per windup", failed)
	var ward: Dictionary = CombatRules.mana_reversal(state, 3, "ward_break", "w2", 50, 100, 0, balance)
	_ok(bool(ward["triggered"]) and int(ward["hp"]) == 40 and int(ward["strain"]) == 25, "c3 ward", failed)
	var floor: Dictionary = CombatRules.mana_reversal(CombatRules.fresh_reversal(), 2, "knockback", "k1", 3, 100, 0, balance)
	_ok(int(floor["hp"]) == 1, "hp floor", failed)
	var clamped: Dictionary = CombatRules.mana_reversal(CombatRules.fresh_reversal(), 3, "stagger", "st1", 20, 100, 90, balance)
	_ok(int(clamped["strain"]) == 100 and not bool(clamped["rot"]), "strain clamp", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
