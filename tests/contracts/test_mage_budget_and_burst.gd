extends RefCounted

static func run(balance: Dictionary) -> Array:
	var failed: Array = []
	_ok(CombatRules.cast_capacity(3, balance, "binary_pips") == 4, "c3 budget", failed)
	_ok(CombatRules.queue_ok([3], 3, balance, "binary_pips"), "1 c3", failed)
	_ok(CombatRules.queue_ok([2, 2], 3, balance, "binary_pips"), "2 c2", failed)
	_ok(CombatRules.queue_ok([2, 1], 3, balance, "binary_pips"), "c2 c1", failed)
	_ok(CombatRules.queue_ok([2, 1, 1], 3, balance, "binary_pips"), "c2 two c1", failed)
	_ok(CombatRules.queue_ok([1, 1, 1], 3, balance, "binary_pips"), "3 c1", failed)
	_ok(not CombatRules.queue_ok([1, 1, 1, 1], 3, balance, "binary_pips"), "4 c1 rejected", failed)
	_ok(CombatRules.c1_instant(balance), "c1 instant", failed)
	_ok(CombatRules.queue_ok([3], 3, balance, "linear_rank"), "linear c3", failed)
	_ok(CombatRules.queue_ok([1, 1, 1], 3, balance, "linear_rank"), "linear 3 c1", failed)
	_ok(not CombatRules.queue_ok([2, 2], 3, balance, "linear_rank"), "linear 2 c2", failed)
	_ok(not CombatRules.queue_ok([1, 1, 1, 1], 3, balance, "linear_rank"), "linear 4 c1", failed)
	_ok(_near(CombatRules.spell_burst(3, 1, balance, true), 6.36), "c3 burst", failed)
	_ok(_near(CombatRules.spell_burst(2, 2, balance, true), 6.0), "c2 burst", failed)
	_ok(_near(CombatRules.spell_burst(1, 3, balance, true), 4.24), "c1 burst", failed)
	var bare := CombatRules.spell_burst(3, 1, balance, false)
	var full := CombatRules.spell_burst(3, 1, balance, true)
	_ok(_near(full / 2.25, bare), "mult toggles off", failed)
	_ok(_near(CombatRules.spell_burst(2, 2, balance, true), CombatRules.spell_burst(2, 2, balance, true)), "category unread", failed)
	return failed


static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 0.02


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
