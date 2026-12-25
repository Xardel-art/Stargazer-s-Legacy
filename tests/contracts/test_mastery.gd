extends RefCounted

## Derived stats, Mastery curve, armour sign, ATB caps, and status tooltips.


static func run(_balance: Dictionary) -> Array:
	var failed: Array = []
	var rules := M7Data.rules()
	var stats := {"str": 7, "con": 6, "dex": 6, "int": 5, "luk": 5}
	var cores := M7Cores.fresh(4)
	_ok(is_equal_approx(M7Mastery.factor(0.0, rules), 0.0), "mastery zero", failed)
	_ok(is_equal_approx(M7Mastery.factor(100.0, rules), 0.5), "mastery half at 100", failed)
	_ok(M7Mastery.rank(0.0, rules) == 0 and M7Mastery.rank(25.0, rules) == 1, "mastery rank", failed)
	_ok(M7Formulas.hp_max(stats, cores, rules, {}, 0.0) == 134, "hp mastery zero", failed)
	_ok(M7Formulas.hp_max(stats, cores, rules, {}, 100.0) > 134, "hp mastery raises", failed)
	_ok(is_equal_approx(M7Formulas.off_stat(stats, "dagger", rules), maxf(7.0, 0.7 * 6.0 + 0.3 * 7.0)), "finesse off stat", failed)
	_ok(is_equal_approx(M7Formulas.armour_pen(7, rules), 0.03), "armour pen", failed)
	_ok(is_equal_approx(M7Formulas.guard_break(7, rules), 0.005), "guard break", failed)
	_ok(is_equal_approx(M7Formulas.status_res(6, rules), 0.12), "status res", failed)
	_ok(is_equal_approx(M7Formulas.mdef_base(stats, rules), 6.0 + 1.5 * 5.0 + 0.5 * 6.0), "mdef", failed)
	var taken := M7Formulas.armour_taken({"taken": 0.82}, 100.0, rules)
	_ok(taken < 0.82 and taken >= 0.70, "armour delta stays reduction", failed)
	_ok(M7Formulas.armour_taken({"taken": 1.0}, 100.0, rules) == 1.0, "no armour stays 1", failed)
	var rate := M7Formulas.atb_rate(stats, 0.0, -0.12, rules)
	_ok(rate >= 65.0 and rate <= 175.0, "atb clamp", failed)
	_ok(M7Formulas.atb_rate(stats, 0.0, 0.0, rules, true) <= 260.0, "wait atb cap", failed)
	_ok(M7Mastery.combat_gain(4, 1, rules) == 0.0, "no farm weak foe", failed)
	_ok(is_equal_approx(M7Mastery.combat_gain(4, 3, rules), 0.5), "near foe half", failed)
	_ok(is_equal_approx(M7Mastery.combat_gain(4, 4, rules), 1.0), "even foe", failed)
	_ok(is_equal_approx(M7Mastery.combat_gain(4, 7, rules), 2.0), "elite foe", failed)
	var pc := {"mastery": 0.0, "mastery_combat": 0.0, "learned_skill_ids": [], "cores": cores}
	_ok(is_equal_approx(M7Mastery.learn_skill(pc, "method_basic_sword", "common", rules), 2.0), "skill once", failed)
	_ok(is_equal_approx(M7Mastery.learn_skill(pc, "method_basic_sword", "common", rules), 0.0), "skill no repeat", failed)
	_ok(is_equal_approx(M7Mastery.grant_combat(pc, 4, rules, true), 0.0), "yard grants none", failed)
	pc["mastery_combat"] = 60.0
	_ok(is_equal_approx(M7Mastery.grant_combat(pc, 4, rules, false), 0.0), "combat soft cap", failed)
	var session := {"party": [pc]}
	pc["stats"] = stats
	pc["knowledge"] = 3
	pc["hp"] = 100
	pc["mana_reserve"] = 10
	var tip := StatusSheet.tooltip(session, "mastery")
	_ok(str(tip.get("title", "")) == "MASTERY" and str(tip.get("detail", "")).find("Rank") >= 0, "mastery tooltip", failed)
	_ok(not StatusSheet.tooltip(session, "atk").is_empty(), "atk tooltip", failed)
	return failed


static func _ok(cond: bool, message: String, failed: Array) -> void:
	if not cond:
		failed.append(message)
